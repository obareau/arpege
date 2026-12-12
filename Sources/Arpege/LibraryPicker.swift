import SwiftUI

/// Fenêtre de la bibliothèque : les styles à gauche, leurs motifs à droite.
/// Un clic charge le motif dans le motif affiché ; on peut écouter en lecture
/// et passer d'un motif à l'autre sans fermer.
struct LibraryPicker: View {
    @ObservedObject var store: Store
    @Local private var open = false
    @Local private var style = "Disco de Munich"

    var body: some View {
        Button(action: { open.toggle() }) {
            HStack(spacing: 6) {
                Image(systemName: "square.grid.3x3.fill").font(.system(size: 10, weight: .bold))
                Text("BIBLIOTHÈQUE").font(Theme.mono(10, .bold))
                Text("\(Library.everything.count)").font(Theme.mono(9)).opacity(0.7)
            }
            .foregroundStyle(open ? Theme.bg : Theme.accent)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(RoundedRectangle(cornerRadius: 4).fill(open ? Theme.accent : Theme.accent.opacity(0.12)))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.accent, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Bibliothèque : \(Library.everything.count) motifs par styles, à charger dans le motif affiché")
        .popover(isPresented: $open, arrowEdge: .bottom) { panel }
    }

    private var panel: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(Theme.spaced("bibliothèque")).font(Theme.mono(10, .bold)).foregroundStyle(Theme.accent)
                Text("charge dans le motif \(String(UnicodeScalar(65 + store.settings.current)!))")
                    .font(Theme.mono(10)).foregroundStyle(Theme.muted)
                Spacer()
                Text("avec tempo, division, timbre").font(Theme.mono(9)).foregroundStyle(Theme.muted)
                Seg(options: [true, false], value: $store.settings.libStyle,
                    label: { $0 ? "Oui" : "Non" },
                    help: { $0 ? "Le style règle aussi tempo, division, sens, octaves, swing et timbre"
                               : "Ne charge que les notes" })
                    .frame(width: 84)
                Button("Annuler") { store.undoLoad() }
                    .buttonStyle(ArpButtonStyle(compact: true))
                    .disabled(store.libUndo == nil)
                    .help("Revenir au motif et aux réglages d'avant le chargement")
            }
            .padding(12)
            Rectangle().fill(Theme.line).frame(height: 1)
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Library.styles, id: \.name) { st in
                        let on = st.name == style
                        Button(action: { style = st.name }) {
                            HStack {
                                Text(st.name).font(Theme.mono(11, on ? .bold : .regular))
                                Spacer()
                                Text("\(Library.everything.filter { $0.style == st.name }.count)")
                                    .font(Theme.mono(9)).opacity(0.6)
                            }
                            .foregroundStyle(on ? Theme.bg : Theme.ink)
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(RoundedRectangle(cornerRadius: 4).fill(on ? Theme.accent : Color.clear))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding(8)
                .frame(width: 210)
                Rectangle().fill(Theme.line).frame(width: 1)
                VStack(alignment: .leading, spacing: 0) {
                    Text(Library.styles.first { $0.name == style }?.about ?? "")
                        .font(Theme.mono(10)).foregroundStyle(Theme.muted)
                        .padding(.horizontal, 12).padding(.top, 10).padding(.bottom, 6)
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(Library.everything.filter { $0.style == style }) { p in
                                PresetRow(preset: p, loaded: store.libLoaded == p.id) { store.load(p) }
                            }
                        }
                        .padding(.horizontal, 8).padding(.bottom, 8)
                    }
                }
            }
        }
        .frame(width: 760, height: 520)
        .background(Theme.bg)
    }
}

struct PresetRow: View {
    let preset: LibraryPreset
    let loaded: Bool
    let action: () -> Void
    @Local private var hover = false

    private var details: String {
        guard preset.style != "Classiques" else { return "\(Library.pattern(preset).length) pas" }
        let prog = Presets.programs.first { $0.0 == preset.program }?.1 ?? ""
        var d = "\(preset.pattern.length) pas · \(preset.rate.rawValue) · \(Int(preset.bpm)) bpm · \(prog)"
        if preset.octaves > 1 { d += " · \(preset.octaves) oct." }
        if preset.direction != .forward { d += " · \(preset.direction.rawValue)" }
        return d
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                MiniPattern(pattern: Library.pattern(preset), lit: loaded)
                    .frame(width: 150, height: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text(preset.name).font(Theme.mono(12, .bold))
                        .foregroundStyle(loaded ? Theme.accent : Theme.ink)
                    Text(preset.about).font(Theme.mono(10)).foregroundStyle(Theme.ink.opacity(0.8))
                        .lineLimit(1)
                    Text(details).font(Theme.mono(9)).foregroundStyle(Theme.muted).lineLimit(1)
                }
                Spacer()
                if loaded { Text("chargé").font(Theme.mono(9, .bold)).foregroundStyle(Theme.accent) }
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 5)
                .fill(loaded ? Theme.accent.opacity(0.12) : (hover ? Theme.panel : Color(hex: 0x111111))))
            .overlay(RoundedRectangle(cornerRadius: 5)
                .stroke(loaded ? Theme.accent : (hover ? Theme.dim : Theme.line), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help("Charger « \(preset.name) » dans le motif affiché")
    }
}

/// Aperçu miniature d'un motif : une barre par pas, à la hauteur de la note.
struct MiniPattern: View {
    let pattern: Pattern
    var lit = false

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 3),
                     with: .color(Color(hex: 0x0A0A0A)))
            let n = max(1, pattern.length)
            let w = size.width / CGFloat(n)
            let range = CGFloat(Pattern.range.count - 1)
            for i in 0..<n {
                let s = pattern.steps[i]
                guard s.on else { continue }
                let y = (CGFloat(Pattern.range.upperBound - s.note) / range) * (size.height - 6) + 1
                let width = s.link == .none ? max(2, (w - 1) * max(0.35, s.gate)) : w
                let r = CGRect(x: CGFloat(i) * w + 0.5, y: y, width: width, height: 4)
                let alpha = (0.45 + 0.55 * Double(s.vel) / 127) * (s.prob < 1 ? 0.55 : 1)
                ctx.fill(Path(roundedRect: r, cornerRadius: 1),
                         with: .color((lit ? Theme.accent : Theme.accent.opacity(0.85)).opacity(alpha)))
            }
        }
    }
}
