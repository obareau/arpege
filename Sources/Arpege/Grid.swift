import SwiftUI

/// La grille : une colonne par pas, une ligne par demi-ton (−12 … +12) autour
/// de la touche jouée. Cliquer pose la note, recliquer dessus éteint le pas,
/// glisser peint plusieurs pas d'un geste.
struct SequenceGrid: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live
    @Local private var paint: Bool? = nil      // true = poser, false = effacer
    @Local private var lastCell: Int = -1

    static let labelW: CGFloat = 84
    private let rows = Pattern.range.count     // 25

    var body: some View {
        GeometryReader { g in
            let p = store.current
            let gridW = g.size.width - Self.labelW
            let colW = gridW / CGFloat(p.length)
            let rowH = g.size.height / CGFloat(rows)
            Canvas { ctx, size in
                draw(ctx, size, p, colW: colW, rowH: rowH)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { v in
                    Focus.clear()
                    let col = Int((v.location.x - Self.labelW) / colW)
                    let row = Int(v.location.y / rowH)
                    guard col >= 0, col < p.length, row >= 0, row < rows else { return }
                    let off = Pattern.range.upperBound - row
                    let cell = col * 100 + row
                    if cell == lastCell { return }
                    lastCell = cell
                    let s = store.current.steps[col]
                    if paint == nil { paint = !(s.on && s.note == off) }
                    if paint == true {
                        store.setStep(col) { $0.on = true; $0.note = off }
                        store.seq.preview(offset: off, velocity: s.vel)
                    } else {
                        store.setStep(col) { $0.on = false }
                    }
                }
                .onEnded { _ in paint = nil; lastCell = -1 })
        }
    }

    /// Pas joués au début du tour en cours : dit où en sont les bandes.
    private func loopStart(_ p: Pattern) -> Int {
        guard live.step >= 0, live.step < p.length else { return 0 }
        let done = store.settings.direction == .backward ? p.length - 1 - live.step : live.step
        return max(0, live.played - done)
    }

    private func place(of c: Int, base: Int, length: Int) -> Int {
        base + (store.settings.direction == .backward ? length - 1 - c : c)
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, _ p: Pattern, colW: CGFloat, rowH: CGFloat) {
        let x0 = Self.labelW
        let root = live.root
        // Lignes : fond selon touche noire / blanche, ligne 0 = la touche jouée.
        for r in 0..<rows {
            let off = Pattern.range.upperBound - r
            let y = CGFloat(r) * rowH
            let rect = CGRect(x: x0, y: y, width: size.width - x0, height: rowH)
            let note = root + off
            let chordMode = store.settings.playMode == .chord
            let ok = chordMode ? true : store.inScale(note, root: root)
            var fill = NoteName.isBlack(note) ? Color(hex: 0x0D0D0D) : Color(hex: 0x151515)
            if store.scaleOn && !chordMode { fill = ok ? Color(hex: 0x181818) : Color(hex: 0x070707) }
            if off == 0 { fill = Theme.accent.opacity(ok ? 0.10 : 0.05) }
            ctx.fill(Path(rect), with: .color(fill))
            if off % 12 == 0 {
                ctx.fill(Path(CGRect(x: x0, y: y + rowH - 1, width: size.width - x0, height: 1)),
                         with: .color(off == 0 ? Theme.accent.opacity(0.35) : Theme.dim.opacity(0.6)))
            }
            // Étiquette : décalage + nom de la note réellement jouée
            var label = off == 0 ? "● \(NoteName.short(note))"
                : String(format: "%+d %@", off, NoteName.short(note))
            if chordMode {
                switch store.settings.chordGrid {
                case .degrees:
                    // Ligne k = k-ième note de l'accord, puis l'octave au-dessus / au-dessous.
                    let c = live.chord.isEmpty ? [root] : live.chord
                    let n = Set(c).count
                    let idx = ((off % n) + n) % n
                    let o = Int(floor(Double(off) / Double(n)))
                    let name = ArpEngine.degree(off, chord: c).map { NoteName.short($0) } ?? ""
                    label = "\(idx + 1)" + (o == 0 ? "" : (o > 0 ? "↑\(o)" : "↓\(-o)")) + " " + name
                case .interval:
                    label = off == 0 ? "● accord" : String(format: "%+d", off)
                case .rhythm:
                    label = off == 0 ? "● rythme" : ""
                }
            }
            ctx.draw(Text(label)
                        .font(Theme.mono(min(10, rowH * 0.75), off == 0 ? .bold : .regular))
                        .foregroundColor(!ok ? Theme.dim
                                         : (off == 0 ? Theme.accent : (off % 12 == 0 ? Theme.ink : Theme.muted))),
                     at: CGPoint(x: x0 - 6, y: y + rowH / 2), anchor: .trailing)
        }
        // Colonnes : séparations, temps forts tous les 4 pas, tête de lecture.
        for c in 0...p.length {
            let x = x0 + CGFloat(c) * colW
            let level = c == p.length ? 2 : store.settings.stepLevel(c)
            ctx.fill(Path(CGRect(x: x, y: 0, width: level == 2 ? 2 : 1, height: size.height)),
                     with: .color(level == 2 ? Theme.muted.opacity(0.8) : (level == 1 ? Theme.dim : Theme.line.opacity(0.7))))
        }
        let here = live.playing && live.pattern == store.settings.current   // ce motif joue-t-il ?
        if here && live.step >= 0 && live.step < p.length {
            let r = CGRect(x: x0 + CGFloat(live.step) * colW, y: 0, width: colW, height: size.height)
            ctx.fill(Path(r), with: .color(Theme.ink.opacity(0.06)))
        }
        // Les pas, avec les valeurs que chaque bande leur donne à ce tour-ci
        let base = here ? loopStart(p) : 0
        for c in 0..<p.length {
            let s = p.resolved(c, at: place(of: c, base: base, length: p.length))
            // En lecture, un pas dont ce n'est pas le tour s'efface.
            let waiting = here && !s.cond.allows(loop: live.loop, fill: live.fill)
            // La note est dessinée là où elle sonne (ramenée dans la gamme) ;
            // un petit repère reste sur la ligne où elle est écrite.
            let played = store.settings.playMode == .chord ? s.note
                : store.quantized(root + s.note, root: root) - root
            let shown = min(Pattern.range.upperBound, max(Pattern.range.lowerBound, played))
            if s.on && shown != s.note {
                let wr = Pattern.range.upperBound - s.note
                let cx = x0 + CGFloat(c) * colW + colW / 2, cy = CGFloat(wr) * rowH + rowH / 2
                ctx.stroke(Path(ellipseIn: CGRect(x: cx - 3, y: cy - 3, width: 6, height: 6)),
                           with: .color(Theme.accent.opacity(0.6)), lineWidth: 1)
                let sy = CGFloat(Pattern.range.upperBound - shown) * rowH + rowH / 2
                var line = Path(); line.move(to: CGPoint(x: cx, y: cy)); line.addLine(to: CGPoint(x: cx, y: sy))
                ctx.stroke(line, with: .color(Theme.accent.opacity(0.35)), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            }
            let r = Pattern.range.upperBound - (s.on ? shown : s.note)
            let cell = CGRect(x: x0 + CGFloat(c) * colW + 2, y: CGFloat(r) * rowH + 1.5,
                              width: max(2, (colW - 4) * (s.on && s.link == .none ? max(0.25, s.gate) : 1)),
                              height: max(2, rowH - 3))
            let path = Path(roundedRect: cell, cornerRadius: min(4, rowH / 3))
            if s.on {
                // Opacité = vélocité × probabilité ; un pas incertain a un contour pointillé.
                let a = (0.4 + 0.6 * Double(s.vel) / 127) * (0.3 + 0.7 * s.prob) * (waiting ? 0.25 : 1)
                let rt = max(1, min(Step.maxRatchet, s.ratchet))
                if rt == 1 {
                    ctx.fill(path, with: .color(Theme.accent.opacity(a)))
                } else {
                    // Ratchet : la cellule est découpée en autant de frappes.
                    let pw = (colW - 4) / CGFloat(rt)
                    for i in 0..<rt {
                        let piece = CGRect(x: x0 + CGFloat(c) * colW + 2 + CGFloat(i) * pw, y: cell.minY,
                                           width: max(2, pw - 2), height: cell.height)
                        ctx.fill(Path(roundedRect: piece, cornerRadius: min(3, rowH / 3)),
                                 with: .color(Theme.accent.opacity(a)))
                    }
                }
                if s.prob < 1 || s.cond != .always {
                    ctx.stroke(path, with: .color(Theme.accent.opacity(0.8)),
                               style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                }
                if c == live.step && here {
                    ctx.stroke(path, with: .color(Theme.ink), lineWidth: 1.5)
                    var glow = ctx
                    glow.addFilter(.blur(radius: 6))
                    glow.fill(path, with: .color(Theme.accent.opacity(0.8)))
                }
            } else {
                ctx.stroke(path, with: .color(Theme.dim), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            }
        }
        // Liens : trait plein = lié, pointillé en pente = glissando vers le pas suivant.
        func rowY(_ st: Step) -> CGFloat {
            let played = store.settings.playMode == .chord ? st.note
                : store.quantized(root + st.note, root: root) - root
            let r = Pattern.range.upperBound - min(Pattern.range.upperBound, max(Pattern.range.lowerBound, played))
            return CGFloat(r) * rowH + rowH / 2
        }
        for c in 0..<p.length where p.steps[c].on && p.steps[c].link != .none {
            let s = p.steps[c]
            let nextC = (c + 1) % p.length
            let x1 = x0 + CGFloat(c + 1) * colW - 2
            let x2 = nextC == 0 ? min(x1 + colW * 0.35, size.width - 2) : x0 + CGFloat(nextC) * colW + 2
            let y1 = rowY(s), y2 = rowY(p.steps[nextC])
            var path = Path()
            if s.link == .tie {
                path.move(to: CGPoint(x: x1 - 4, y: y1))
                path.addQuadCurve(to: CGPoint(x: x2 + 4, y: y2),
                                  control: CGPoint(x: (x1 + x2) / 2, y: min(y1, y2) - rowH * 0.9))
                ctx.stroke(path, with: .color(Theme.ink.opacity(0.85)), lineWidth: 1.5)
            } else {
                let start = CGPoint(x: x0 + CGFloat(c) * colW + colW * 0.25, y: y1)
                path.move(to: start)
                path.addLine(to: CGPoint(x: x2, y: y2))
                ctx.stroke(path, with: .color(Theme.ink.opacity(0.85)),
                           style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
            }
        }
    }
}

/// Bande de réglage par pas (vélocité ou durée), alignée sur la grille.
struct StepLane: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live
    let title: String
    let lane: LaneKind
    let value: (Step) -> Double                  // 0 … 1
    let set: (inout Step, Double) -> Void
    /// Valeur discrète (ratchet) : dessinée en petits blocs côte à côte.
    var segments: Int? = nil
    /// Texte affiché dans la colonne quand la valeur n'est pas celle par défaut.
    var caption: ((Step) -> String?)? = nil

    var body: some View {
        GeometryReader { g in
            let p = store.current
            let x0 = SequenceGrid.labelW
            // Bande de longueur propre : ses pas gardent la largeur de la grille,
            // ou se serrent si elle est plus longue que le motif.
            let own = p.lanes[lane]
            let count = own > 0 ? own : p.length
            let colW = (g.size.width - x0) / CGFloat(max(p.length, count))
            Canvas { ctx, size in
                ctx.fill(Path(CGRect(x: x0, y: 0, width: size.width - x0, height: size.height)),
                         with: .color(Color(hex: 0x101010)))
                let here = live.playing && live.pattern == store.settings.current
                let head = own > 0 ? live.played % own : live.step
                for c in 0..<count {
                    let s = p.steps[c]
                    let v = value(s)
                    let color = s.on || own > 0 ? (c == head && here ? Theme.ink : Theme.accent.opacity(0.75))
                                     : Theme.dim.opacity(0.6)
                    if let seg = segments {
                        let n = Int((v * Double(seg - 1)).rounded()) + 1
                        let w = min(10, (colW - 6) / CGFloat(seg) - 2)
                        let total = CGFloat(n) * (w + 2) - 2
                        let left = x0 + CGFloat(c) * colW + (colW - total) / 2
                        let h = (size.height - 8) * (0.35 + 0.65 * CGFloat(n - 1) / CGFloat(max(1, seg - 1)))
                        for i in 0..<n {
                            let r = CGRect(x: left + CGFloat(i) * (w + 2), y: size.height - 4 - h, width: w, height: h)
                            ctx.fill(Path(roundedRect: r, cornerRadius: 1.5), with: .color(color))
                        }
                    } else {
                        let h = max(2, (size.height - 4) * v)
                        let r = CGRect(x: x0 + CGFloat(c) * colW + 3, y: size.height - 2 - h,
                                       width: max(2, colW - 6), height: h)
                        ctx.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(color))
                    }
                    if let t = caption?(s), colW > 26 {
                        ctx.draw(Text(t).font(Theme.mono(8, .bold)).foregroundColor(Theme.ink),
                                 at: CGPoint(x: x0 + CGFloat(c) * colW + colW / 2, y: 7))
                    }
                    if own == 0 && store.settings.stepLevel(c) > 0 {
                        ctx.fill(Path(CGRect(x: x0 + CGFloat(c) * colW, y: 0, width: 1, height: size.height)),
                                 with: .color(Theme.line))
                    }
                }
                if own > 0 {   // la barre où la bande reboucle
                    ctx.fill(Path(CGRect(x: x0 + CGFloat(count) * colW - 2, y: 0, width: 2, height: size.height)),
                             with: .color(Theme.accent))
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                Focus.clear()
                guard v.location.x >= x0 else { return }
                let col = Int((v.location.x - x0) / colW)
                guard col < count else { return }
                var f = min(1, max(0, 1 - (v.location.y - 2) / (g.size.height - 4)))
                if let seg = segments { f = (f * Double(seg - 1)).rounded() / Double(seg - 1) }
                store.setStep(col) { set(&$0, f) }
            })
            .overlay(alignment: .topLeading) { LaneLabel(store: store, lane: lane, title: title) }
        }
    }
}

/// Le clavier : on peut y jouer à la souris. Orange = touche tenue,
/// contour blanc = note qui sonne, point = touche neutre (aucune transposition).
struct PianoView: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live
    @Local private var mouseNote: Int? = nil

    let lo = 36, hi = 96   // Do 1 … Do 6

    var body: some View {
        GeometryReader { g in
            let whites = (lo...hi).filter { !NoteName.isBlack($0) }
            let ww = g.size.width / CGFloat(whites.count)
            Canvas { ctx, size in draw(ctx, size, whites: whites, ww: ww) }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        Focus.clear()
                        guard let n = note(at: v.location, size: g.size, whites: whites, ww: ww) else { return }
                        // Mode accord + maintien : chaque touche cliquée (ou survolée en glissant)
                        // entre dans l'accord ou en sort.
                        if store.settings.playMode == .chord && store.settings.mode == .latch {
                            if n != mouseNote { mouseNote = n; store.seq.toggleChordNote(n) }
                            return
                        }
                        if n != mouseNote {
                            if let m = mouseNote { store.seq.keyUp(m) }
                            mouseNote = n
                            store.seq.keyDown(n)
                        }
                    }
                    .onEnded { _ in
                        if let m = mouseNote, !(store.settings.playMode == .chord && store.settings.mode == .latch) {
                            store.seq.keyUp(m)
                        }
                        mouseNote = nil
                    })
        }
    }

    private func blackRect(_ n: Int, whites: [Int], ww: CGFloat, h: CGFloat) -> CGRect {
        let idx = whites.firstIndex(of: n - 1) ?? 0
        return CGRect(x: CGFloat(idx + 1) * ww - ww * 0.32, y: 0, width: ww * 0.64, height: h * 0.6)
    }

    private func note(at p: CGPoint, size: CGSize, whites: [Int], ww: CGFloat) -> Int? {
        for n in lo...hi where NoteName.isBlack(n) {
            if blackRect(n, whites: whites, ww: ww, h: size.height).contains(p) { return n }
        }
        let i = Int(p.x / ww)
        return i >= 0 && i < whites.count ? whites[i] : nil
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, whites: [Int], ww: CGFloat) {
        let held = Set(live.held).union(live.chord)
        let kb0 = 12 * (store.kbOctave + 2)
        for (i, n) in whites.enumerated() {
            let r = CGRect(x: CGFloat(i) * ww + 1, y: 0, width: ww - 2, height: size.height)
            let path = Path(roundedRect: r, cornerRadius: 3)
            let ok = store.inScale(n, root: live.root)
            ctx.fill(path, with: .color(held.contains(n) ? Theme.accent
                                        : (n == live.root ? Theme.accent.opacity(0.35)
                                           : (ok ? Color(hex: 0xE6E6E6) : Color(hex: 0x8A8A8A)))))
            if store.scaleOn && ok && ((n - store.tonic(for: live.root)) % 12 + 12) % 12 == 0 {
                ctx.fill(Path(CGRect(x: r.minX + 3, y: 3, width: r.width - 6, height: 3)), with: .color(Theme.accent))
            }
            if n == live.sounding { ctx.stroke(path, with: .color(Theme.ink), lineWidth: 3) }
            if n >= kb0 && n < kb0 + 17 {
                ctx.fill(Path(CGRect(x: r.minX + 2, y: size.height - 3, width: r.width - 4, height: 3)),
                         with: .color(Theme.dim))
            }
            if n % 12 == 0 {
                ctx.draw(Text(NoteName.name(n)).font(Theme.mono(8, .bold)).foregroundColor(Color(hex: 0x555555)),
                         at: CGPoint(x: r.midX, y: size.height - 12))
            }
            if n == store.settings.refNote {
                ctx.fill(Path(ellipseIn: CGRect(x: r.midX - 3, y: size.height - 26, width: 6, height: 6)),
                         with: .color(Theme.accent))
            }
        }
        for n in lo...hi where NoteName.isBlack(n) {
            let r = blackRect(n, whites: whites, ww: ww, h: size.height)
            let path = Path(roundedRect: r, cornerRadius: 2)
            let ok = store.inScale(n, root: live.root)
            ctx.fill(path, with: .color(held.contains(n) ? Theme.accent
                                        : (n == live.root ? Theme.accent.opacity(0.6)
                                           : (ok ? Color(hex: store.scaleOn ? 0x3A3A3A : 0x1A1A1A) : Color(hex: 0x050505)))))
            if store.scaleOn && ok && ((n - store.tonic(for: live.root)) % 12 + 12) % 12 == 0 {
                ctx.fill(Path(CGRect(x: r.minX + 2, y: 3, width: r.width - 4, height: 3)), with: .color(Theme.accent))
            }
            if n == live.sounding { ctx.stroke(path, with: .color(Theme.ink), lineWidth: 2) }
        }
    }
}

/// Bande des liens : un clic fait tourner aucun → lié ⌒ → glissando ⟋.
struct LinkLane: View {
    @ObservedObject var store: Store

    var body: some View {
        GeometryReader { g in
            let p = store.current
            let x0 = SequenceGrid.labelW
            let colW = (g.size.width - x0) / CGFloat(p.length)
            Canvas { ctx, size in
                ctx.draw(Text(Theme.spaced("lien")).font(Theme.mono(8, .bold)).foregroundColor(Theme.muted),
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
                    guard s.link != .none else {
                        ctx.fill(Path(ellipseIn: CGRect(x: cell.midX - 1.5, y: cell.midY - 1.5, width: 3, height: 3)),
                                 with: .color(Theme.line))
                        continue
                    }
                    ctx.fill(Path(roundedRect: cell, cornerRadius: 3),
                             with: .color(s.on ? Theme.accent.opacity(0.22) : Theme.dim.opacity(0.3)))
                    ctx.draw(Text(s.link == .tie ? "⌒ lié" : "⟋ gliss.")
                                .font(Theme.mono(colW > 60 ? 9 : 8, .bold))
                                .foregroundColor(s.on ? Theme.accent : Theme.muted),
                             at: CGPoint(x: cell.midX, y: cell.midY))
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onEnded { v in
                Focus.clear()
                let col = Int((v.location.x - x0) / colW)
                guard col >= 0, col < p.length else { return }
                store.setStep(col) { $0.link = $0.link.next }
            })
        }
        .help("Clic : aucun lien → lié au pas suivant → glissando vers le pas suivant")
    }
}

/// Numéros de pas au-dessus de la grille ; le pas joué s'allume.
struct StepNumbers: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live

    var body: some View {
        Canvas { ctx, size in
            let p = store.current
            let x0 = SequenceGrid.labelW
            let colW = (size.width - x0) / CGFloat(p.length)
            let here = live.playing && live.pattern == store.settings.current
            ctx.draw(Text(Theme.spaced("pas")).font(Theme.mono(8, .bold)).foregroundColor(Theme.muted),
                     at: CGPoint(x: x0 - 6, y: size.height / 2), anchor: .trailing)
            for c in 0..<p.length {
                let rect = CGRect(x: x0 + CGFloat(c) * colW + 1, y: 0, width: colW - 2, height: size.height)
                let now = here && c == live.step
                if now {
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(Theme.accent))
                }
                let level = store.settings.stepLevel(c)
                if level == 2 && !now {
                    ctx.fill(Path(CGRect(x: rect.minX - 1, y: 2, width: 2, height: size.height - 4)),
                             with: .color(Theme.accent.opacity(0.8)))
                }
                let color: Color = now ? Theme.bg : (level == 2 ? Theme.accent : (level == 1 ? Theme.ink : Theme.muted))
                ctx.draw(Text("\(c + 1)").font(Theme.mono(colW < 22 ? 8 : 10, level > 0 ? .bold : .regular))
                            .foregroundColor(color),
                         at: CGPoint(x: rect.midX, y: rect.midY))
            }
        }
    }
}
