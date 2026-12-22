import SwiftUI

/// FILL : on le tient à la souris ou avec la touche V, le motif s'emballe.
struct FillButton: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live

    var body: some View {
        let own = store.current.hasFillSteps
        Text("FILL")
            .font(Theme.mono(11, .bold))
            .foregroundStyle(live.fill ? Theme.bg : Theme.accent)
            .frame(width: 46, height: 28)
            .background(RoundedRectangle(cornerRadius: 4).fill(live.fill ? Theme.accent : Theme.accent.opacity(0.12)))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.accent, lineWidth: 1))
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in Focus.clear(); store.setFill(true) }
                .onEnded { _ in store.setFill(false) })
            .accessibilityElement()
            .accessibilityLabel("Fill")
            .help(own ? "Tenir (ou touche V) : les pas FILL du motif se mettent à jouer"
                      : "Tenir (ou touche V) : rafales et sauts d'octave, puis le motif reprend sa place")
    }
}

/// Étiquette d'une bande, avec sa longueur : « = » suit le motif, un nombre
/// orange la fait tourner de son côté.
struct LaneLabel: View {
    @ObservedObject var store: Store
    let lane: LaneKind
    let title: String
    @Local private var open = false

    var body: some View {
        let l = store.current.lanes[lane]
        Button(action: { open.toggle() }) {
            HStack(spacing: 5) {
                Text(Theme.spaced(title)).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                    .lineLimit(1).fixedSize()
                Text(l == 0 ? "=" : "\(l)")
                    .font(Theme.mono(9, .bold))
                    .foregroundStyle(l == 0 ? Theme.muted : Theme.bg)
                    .frame(width: 20, height: 16)
                    .background(RoundedRectangle(cornerRadius: 3).fill(l == 0 ? Theme.panel : Theme.accent))
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(l == 0 ? Theme.line : Theme.accent, lineWidth: 1))
            }
            .padding(.trailing, 6)
            .frame(width: SequenceGrid.labelW, alignment: .trailing)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(l == 0 ? "Longueur de la bande : comme le motif. Clic pour lui donner la sienne"
                     : "Cette bande tourne sur \(l) pas, le motif sur \(store.current.length)")
        .popover(isPresented: $open, arrowEdge: .trailing) { panel }
    }

    private var panel: some View {
        let n = store.current.length, l = store.current.lanes[lane]
        return VStack(alignment: .leading, spacing: 12) {
            Text(Theme.spaced("longueur " + title)).font(Theme.mono(10, .bold)).foregroundStyle(Theme.accent)
            HStack {
                DragNumber(value: Binding(get: { Double(l == 0 ? n : l) },
                                          set: { store.setLane(lane, Int($0)) }),
                           range: 1...Double(Pattern.maxSteps), size: 14)
                Text("pas").font(Theme.mono(10)).foregroundStyle(Theme.muted)
                Spacer()
                Button("= motif") { store.setLane(lane, 0) }
                    .buttonStyle(ArpButtonStyle(active: l == 0, compact: true))
                    .help("La bande suit de nouveau le motif, pas à pas")
            }
            Text(l == 0 ? "La bande suit les \(n) pas du motif. Essaie 3, 5 ou 7 : elle glissera sous les notes."
                        : "\(l) contre \(n) : tout retombe en place après \(Cycle.lcm(l, n)) pas.")
                .font(Theme.mono(9)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(width: 270)
        .background(Theme.bg)
    }
}

/// Bande des tours : quand chaque pas joue (1:2, 3:4, FILL…). Un clic ouvre le choix.
struct CondLane: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live
    @Local private var picked: Int? = nil

    var body: some View {
        GeometryReader { g in
            let p = store.current
            let x0 = SequenceGrid.labelW
            let colW = (g.size.width - x0) / CGFloat(p.length)
            let here = live.playing && live.pattern == store.settings.current
            Canvas { ctx, size in
                // En lecture, le numéro du tour en cours, à la place du titre.
                ctx.draw(Text(here ? "TOUR \(live.loop + 1)" : Theme.spaced("tour"))
                            .font(Theme.mono(here ? 9 : 8, .bold)).foregroundColor(here ? Theme.ink : Theme.muted),
                         at: CGPoint(x: x0 - 6, y: size.height / 2), anchor: .trailing)
                ctx.fill(Path(CGRect(x: x0, y: 0, width: size.width - x0, height: size.height)),
                         with: .color(Color(hex: 0x101010)))
                for c in 0..<p.length {
                    let s = p.steps[c]
                    let cell = CGRect(x: x0 + CGFloat(c) * colW + 3, y: 3, width: max(2, colW - 6), height: size.height - 6)
                    if store.settings.stepLevel(c) > 0 {
                        ctx.fill(Path(CGRect(x: x0 + CGFloat(c) * colW, y: 0, width: 1, height: size.height)),
                                 with: .color(Theme.line))
                    }
                    guard s.cond != .always else {
                        ctx.fill(Path(ellipseIn: CGRect(x: cell.midX - 1.5, y: cell.midY - 1.5, width: 3, height: 3)),
                                 with: .color(Theme.line))
                        continue
                    }
                    let lit = s.on && here && s.cond.allows(loop: live.loop, fill: live.fill)
                    ctx.fill(Path(roundedRect: cell, cornerRadius: 3),
                             with: .color(lit ? Theme.accent : (s.on ? Theme.accent.opacity(0.22) : Theme.dim.opacity(0.3))))
                    ctx.draw(Text(s.cond.rawValue)
                                .font(Theme.mono(colW > 32 ? 9 : 7, .bold))
                                .foregroundColor(lit ? Theme.bg : (s.on ? Theme.accent : Theme.muted)),
                             at: CGPoint(x: cell.midX, y: cell.midY))
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onEnded { v in
                Focus.clear()
                guard v.location.x >= x0 else { return }
                let col = Int((v.location.x - x0) / colW)
                if col < p.length { picked = col }
            })
            .popover(isPresented: Binding(get: { picked != nil }, set: { if !$0 { picked = nil } }),
                     attachmentAnchor: .rect(.rect(CGRect(x: x0 + CGFloat(picked ?? 0) * colW, y: 0,
                                                          width: colW, height: g.size.height))),
                     arrowEdge: .top) {
                CondPicker(store: store, step: picked ?? 0) { picked = nil }
            }
        }
        .help("Quand le pas joue : à chaque tour, un tour sur deux, le 3e sur 4, seulement pendant le Fill…")
    }
}

private struct CondPicker: View {
    @ObservedObject var store: Store
    let step: Int
    let done: () -> Void

    private let rows: [[Cond]] = [[.always], [.c12, .c22], [.c13, .c23, .c33],
                                  [.c14, .c24, .c34, .c44], [.c18, .c88], [.fill, .noFill]]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Theme.spaced("pas \(step + 1) joue")).font(Theme.mono(10, .bold)).foregroundStyle(Theme.accent)
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(row, id: \.self) { c in
                        Button(label(c)) {
                            store.setStep(step) { $0.cond = c }
                            done()
                        }
                        .buttonStyle(ArpButtonStyle(active: store.current.steps[step].cond == c, compact: true))
                        .help(c.help)
                    }
                }
            }
            Text("2:4 = au 2e tour sur 4").font(Theme.mono(9)).foregroundStyle(Theme.muted)
        }
        .padding(14)
        .background(Theme.bg)
    }

    private func label(_ c: Cond) -> String {
        switch c {
        case .always: return "Toujours"
        case .fill: return "Pendant le Fill"
        case .noFill: return "Sauf Fill"
        default: return c.rawValue
        }
    }
}
