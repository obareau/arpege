import SwiftUI

/// Choix de la gamme : bulle avec recherche, classée par familles.
struct ScalePicker: View {
    @ObservedObject var store: Store
    @Local private var open = false
    @Local private var query = ""
    @FocusState private var searchFocused: Bool

    private var currentName: String { Scales.scale(store.settings.scale).name }

    var body: some View {
        Button(action: { query = ""; open.toggle() }) {
            HStack {
                Text(shortName(currentName))
                    .font(Theme.mono(10, store.scaleOn ? .bold : .regular))
                    .foregroundStyle(store.scaleOn ? Theme.accent : Theme.ink)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text("▾").font(Theme.mono(10)).foregroundStyle(Theme.accent)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 24)
            .background(RoundedRectangle(cornerRadius: 4).fill(open ? Theme.accent.opacity(0.14) : Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(open ? Theme.accent : Theme.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(currentName)
        .popover(isPresented: $open, arrowEdge: .leading) { list }
    }

    private var list: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 11)).foregroundStyle(Theme.muted)
                TextField("Chercher (dorien, hirajōshi, raga…)", text: $query)
                    .textFieldStyle(.plain)
                    .font(Theme.mono(11))
                    .foregroundStyle(Theme.ink)
                    .focused($searchFocused)
            }
            .padding(8)
            .background(Color(hex: 0x0D0D0D))
            Rectangle().fill(Theme.line).frame(height: 1)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(filtered, id: \.0) { fam in
                            Text(Theme.spaced(fam.0))
                                .font(Theme.mono(8, .bold))
                                .foregroundStyle(Theme.accent)
                                .padding(.horizontal, 10)
                                .padding(.top, 10)
                                .padding(.bottom, 4)
                            ForEach(fam.1) { sc in row(sc) }
                        }
                        if filtered.isEmpty {
                            Text("Aucune gamme ne correspond.")
                                .font(Theme.mono(10)).foregroundStyle(Theme.muted).padding(12)
                        }
                    }
                    .padding(.bottom, 8)
                }
                .onAppear {
                    DispatchQueue.main.async { proxy.scrollTo(store.settings.scale, anchor: .center) }
                }
            }
        }
        .frame(width: 360, height: 480)
        .background(Theme.panel)
    }

    private func row(_ sc: Scale) -> some View {
        let on = sc.id == store.settings.scale
        return Button(action: {
            store.settings.scale = sc.id
            open = false
        }) {
            HStack(spacing: 8) {
                Text(on ? "●" : " ").font(Theme.mono(9)).foregroundStyle(Theme.accent)
                Text(sc.name)
                    .font(Theme.mono(10, on ? .bold : .regular))
                    .foregroundStyle(on ? Theme.accent : Theme.ink)
                    .lineLimit(1)
                Spacer(minLength: 6)
                Dots(mask: sc.mask)
            }
            .padding(.horizontal, 10)
            .frame(height: 22)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .id(sc.id)
    }

    private var filtered: [(String, [Scale])] {
        let q = fold(query.trimmingCharacters(in: .whitespaces))
        let groups = Dictionary(grouping: Scales.all, by: \.family)
        return Scales.families.compactMap { fam in
            let items = (groups[fam.0] ?? []).filter {
                q.isEmpty || fold($0.name).contains(q) || fold($0.family).contains(q)
            }
            return items.isEmpty ? nil : (fam.0, items)
        }
    }

    private func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }

    private func shortName(_ s: String) -> String {
        s.components(separatedBy: " · ").first ?? s
    }
}

/// Les 12 demi-tons en pastilles : orange = dans la gamme.
struct Dots: View {
    let mask: [Bool]
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<12, id: \.self) { i in
                Circle()
                    .fill(mask[i] ? (i == 0 ? Theme.ink : Theme.accent) : Theme.line)
                    .frame(width: 4, height: 4)
            }
        }
    }
}
