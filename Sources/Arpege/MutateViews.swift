import SwiftUI

/// « Muter » fait varier le motif ; ↶ revient à la variante d'avant.
struct MutateControls: View {
    @ObservedObject var store: Store

    private var depth: Int {
        guard store.canUndoMutation else { return 0 }
        // Les mutations enchaînées sur ce motif, sans retouche entre elles.
        var n = 0, expected = store.current
        for t in store.mutHistory.reversed() where t.slot == store.settings.current {
            guard t.after == expected else { break }
            n += 1; expected = t.before
        }
        return n
    }

    var body: some View {
        HStack(spacing: 4) {
            // Largeur fixe, à gauche du bouton : rien ne bouge sous la souris entre deux clics.
            Text(depth > 0 ? (store.lastMutation ?? "") : "")
                .font(Theme.mono(9))
                .foregroundStyle(Theme.accent)
                .lineLimit(1)
                .truncationMode(.head)
                .frame(minWidth: 0, idealWidth: 120, maxWidth: 120, alignment: .trailing)
                .help("Ce que la dernière mutation a changé")
            Button(action: { store.mutate() }) {
                HStack(spacing: 4) {
                    Image(systemName: "dice.fill").font(.system(size: 9, weight: .bold))
                    Text("MUTER").font(Theme.mono(10, .bold))
                }
            }
            .buttonStyle(ArpButtonStyle(prominent: true, compact: true))
            .fixedSize()
            .help("Fait varier un à trois pas : une note, un accent, un silence, une rafale…  Chaque clic part de la variante en cours.")

            Button(depth > 1 ? "↶ \(depth)" : "↶") { store.undoMutation() }
                .buttonStyle(ArpButtonStyle(compact: true))
                .fixedSize()
                .disabled(depth == 0)
                .help(depth == 0 ? "Rien à défaire : le motif n'a pas été muté (ou a été retouché depuis)"
                                 : "Revenir à la variante d'avant (\(depth) en réserve)")

        }
    }
}

/// Générateur euclidien : n coups répartis sur m pas, avec rotation.
/// Les réglages s'appliquent en direct ; « Annuler » rend le motif d'avant.
struct EuclidButton: View {
    @ObservedObject var store: Store
    @Local private var open = false
    @Local private var base: Pattern? = nil
    @Local private var hits = 5.0
    @Local private var steps = 16.0
    @Local private var rotation = 0.0
    @Local private var notes = PatternTools.EuclidNotes.keep

    var body: some View {
        Button(action: {
            if !open { prepare() }
            open.toggle()
        }) {
            HStack(spacing: 4) {
                Image(systemName: "circle.dotted").font(.system(size: 9, weight: .bold))
                Text("Euclide").font(Theme.mono(10))
            }
        }
        .buttonStyle(ArpButtonStyle(active: open, compact: true))
        .help("Générateur euclidien : des coups répartis le plus régulièrement possible")
        .popover(isPresented: $open, arrowEdge: .bottom) { panel }
        .onChange(of: open) { o in if !o { base = nil } }
    }

    /// Avant d'ouvrir : on part du motif tel qu'il est, sans rien changer encore.
    private func prepare() {
        let p = store.current
        base = p
        steps = Double(p.length)
        hits = Double(max(1, (0..<p.length).filter { p.steps[$0].on }.count))
        if hits >= steps { hits = max(1, (steps * 5 / 16).rounded()) }
        rotation = 0
    }

    private var mask: [Bool] {
        PatternTools.euclid(hits: Int(hits), steps: Int(steps), rotation: Int(rotation))
    }

    private func apply() {
        guard let b = base else { return }
        if hits > steps { hits = steps }
        if rotation >= steps { rotation = 0 }
        store.current = PatternTools.applyEuclid(b, hits: Int(hits), steps: Int(steps),
                                                 rotation: Int(rotation), notes: notes)
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(Theme.spaced("euclide")).font(Theme.mono(10, .bold)).foregroundStyle(Theme.accent)
                Spacer()
                Text("E(\(Int(hits)),\(Int(steps)))").font(Theme.mono(11, .bold)).foregroundStyle(Theme.ink)
            }

            Wheel(mask: mask)
                .frame(width: 150, height: 150)
                .frame(maxWidth: .infinity)

            HStack(spacing: 2) {
                ForEach(Array(mask.enumerated()), id: \.offset) { _, on in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(on ? Theme.accent : Theme.panel)
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.line, lineWidth: 1))
                        .frame(height: 12)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                row("coups", $hits, 0...steps)
                row("pas", $steps, 1...Double(Pattern.maxSteps))
                row("rotation", $rotation, 0...max(0, steps - 1))
            }

            VStack(alignment: .leading, spacing: 5) {
                Label2(text: "notes")
                Seg(options: PatternTools.EuclidNotes.allCases, value: $notes,
                    label: { $0.rawValue }, help: { $0.help })
            }

            HStack {
                Button("Annuler") {
                    if let b = base { store.current = b }
                    open = false
                }
                .buttonStyle(ArpButtonStyle(compact: true))
                .help("Rendre le motif tel qu'il était avant d'ouvrir Euclide")
                Spacer()
                Button("Garder") { open = false }
                    .buttonStyle(ArpButtonStyle(prominent: true, compact: true))
            }
            Text("Les réglages s'entendent en direct pendant la lecture.")
                .font(Theme.mono(9)).foregroundStyle(Theme.muted)
        }
        .padding(16)
        .frame(width: 300)
        .background(Theme.bg)
        .onChange(of: hits) { _ in apply() }
        .onChange(of: steps) { _ in apply() }
        .onChange(of: rotation) { _ in apply() }
        .onChange(of: notes) { _ in apply() }
    }

    private func row(_ label: String, _ v: Binding<Double>, _ r: ClosedRange<Double>) -> some View {
        HStack {
            Label2(text: label, width: 70)
            Spacer()
            DragNumber(value: v, range: r, size: 14)
        }
    }
}

/// Le rythme en cercle : un point par pas, les coups en orange, reliés en polygone.
private struct Wheel: View {
    let mask: [Bool]

    var body: some View {
        GeometryReader { g in
            let n = mask.count
            let c = CGPoint(x: g.size.width / 2, y: g.size.height / 2)
            let r = min(g.size.width, g.size.height) / 2 - 8
            let pt = { (i: Int) -> CGPoint in
                let a = Double(i) / Double(max(1, n)) * 2 * .pi - .pi / 2
                return CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
            }
            let hitIdx = mask.indices.filter { mask[$0] }
            ZStack {
                Circle().stroke(Theme.line, lineWidth: 1)
                    .frame(width: 2 * r, height: 2 * r)
                    .position(c)
                if hitIdx.count > 1 {
                    Path { p in
                        p.move(to: pt(hitIdx[0]))
                        for i in hitIdx.dropFirst() { p.addLine(to: pt(i)) }
                        p.closeSubpath()
                    }
                    .fill(Theme.accent.opacity(0.12))
                    Path { p in
                        p.move(to: pt(hitIdx[0]))
                        for i in hitIdx.dropFirst() { p.addLine(to: pt(i)) }
                        p.closeSubpath()
                    }
                    .stroke(Theme.accent, lineWidth: 1.5)
                }
                ForEach(0..<n, id: \.self) { i in
                    Circle()
                        .fill(mask[i] ? Theme.accent : Theme.panel)
                        .overlay(Circle().stroke(mask[i] ? Theme.accent : Theme.line, lineWidth: 1))
                        .frame(width: mask[i] ? 11 : 7, height: mask[i] ? 11 : 7)
                        .position(pt(i))
                }
            }
        }
    }
}
