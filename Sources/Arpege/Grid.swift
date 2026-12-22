import SwiftUI

/// La feuille claire de la grille : papier, encre, et rien qui ne serve à lire.
enum Sheet {
    static let paper = Color(hex: 0xF4F0E8), shade = Color(hex: 0xD3CCBF), root = Color(hex: 0xFFD9B8)
    static let hair = Color(hex: 0xC9C2B5), beat = Color(hex: 0x9C958A), bar = Color(hex: 0x3A3632), ink = Color(hex: 0x1A1816)
}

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
            ZStack {
                // Le fond ne change que si la touche, la gamme ou la longueur changent.
                GridBack(store: store, length: p.length, root: live.root, chord: live.chord, settings: store.settings).equatable()
                Canvas { ctx, size in draw(ctx, size, p, colW: colW, rowH: rowH) }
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
        let here = live.playing && live.pattern == store.settings.current   // ce motif joue-t-il ?
        if here && live.step >= 0 && live.step < p.length {
            let r = CGRect(x: x0 + CGFloat(live.step) * colW, y: 0, width: colW, height: size.height)
            ctx.fill(Path(r), with: .color(Theme.accent.opacity(0.20)))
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
                           with: .color(Sheet.ink.opacity(0.7)), lineWidth: 1)
                let sy = CGFloat(Pattern.range.upperBound - shown) * rowH + rowH / 2
                var line = Path(); line.move(to: CGPoint(x: cx, y: cy)); line.addLine(to: CGPoint(x: cx, y: sy))
                ctx.stroke(line, with: .color(Sheet.ink.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            }
            let r = Pattern.range.upperBound - (s.on ? shown : s.note)
            let cell = CGRect(x: x0 + CGFloat(c) * colW + 2, y: CGFloat(r) * rowH + 0.5,
                              width: max(2, (colW - 4) * (s.on && s.link == .none ? max(0.25, s.gate) : 1)),
                              height: max(3, rowH - 1.5))
            let path = Path(roundedRect: cell, cornerRadius: min(4, rowH / 3))
            if s.on {
                // Teinte = vélocité × probabilité ; un pas incertain a un contour pointillé.
                // Le pas qui joue passe à l'encre : il se voit sans halo.
                let now = c == live.step && here && !waiting
                let a = (0.55 + 0.45 * Double(s.vel) / 127) * (0.45 + 0.55 * s.prob) * (waiting ? 0.3 : 1)
                let fill = now ? Sheet.ink : Theme.accent.opacity(a)
                let rt = max(1, min(Step.maxRatchet, s.ratchet))
                if rt == 1 {
                    ctx.fill(path, with: .color(fill))
                } else {
                    // Ratchet : la cellule est découpée en autant de frappes.
                    let pw = (colW - 4) / CGFloat(rt)
                    for i in 0..<rt {
                        let piece = CGRect(x: x0 + CGFloat(c) * colW + 2 + CGFloat(i) * pw, y: cell.minY,
                                           width: max(2, pw - 2), height: cell.height)
                        ctx.fill(Path(roundedRect: piece, cornerRadius: min(3, rowH / 3)), with: .color(fill))
                    }
                }
                if s.prob < 1 || s.cond != .always {
                    ctx.stroke(path, with: .color(Sheet.ink.opacity(waiting ? 0.35 : 0.8)),
                               style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                }
                // Le nom de la note : dedans s'il tient, sinon juste à droite, dans son pas.
                if rt == 1 && rowH >= 11 && store.settings.playMode != .chord {
                    let name = NoteName.short(root + shown), pt = min(10, rowH * 0.66)
                    let need = CGFloat(name.count) * pt * 0.61 + 4
                    let inside = cell.width >= need
                    if inside || colW - 4 - cell.width >= need {
                        ctx.draw(Text(name).font(Theme.mono(pt, .bold))
                                    .foregroundColor(now && inside ? Sheet.paper : Sheet.ink.opacity(waiting ? 0.4 : 1)),
                                 at: CGPoint(x: (inside ? cell.minX : cell.maxX) + 3, y: cell.midY), anchor: .leading)
                    }
                }
            } else {
                ctx.stroke(path, with: .color(Sheet.beat), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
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
                path.addQuadCurve(to: CGPoint(x: x2 + 1, y: y2),
                                  control: CGPoint(x: (x1 + x2) / 2, y: min(y1, y2) - rowH * 0.9))
                ctx.stroke(path, with: .color(Sheet.ink.opacity(0.8)), lineWidth: 1.5)
            } else {
                let start = CGPoint(x: x0 + CGFloat(c) * colW + colW * 0.25, y: y1)
                path.move(to: start)
                path.addLine(to: CGPoint(x: x2, y: y2))
                ctx.stroke(path, with: .color(Sheet.ink.opacity(0.8)),
                           style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
            }
        }
    }
}

/// La feuille, les touches de piano, les noms de notes et les temps : dessinés une fois, pas à chaque pas joué.
private struct GridBack: View, Equatable {
    let store: Store
    let length: Int
    let root: Int
    let chord: [Int]
    let settings: Settings
    private let rows = Pattern.range.count

    static func == (a: GridBack, b: GridBack) -> Bool {
        a.length == b.length && a.root == b.root && a.chord == b.chord && a.settings == b.settings
    }

    var body: some View {
        Canvas { ctx, size in
            let x0 = SequenceGrid.labelW
            draw(ctx, size, x0: x0, colW: (size.width - x0) / CGFloat(length), rowH: size.height / CGFloat(rows))
        }
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, x0: CGFloat, colW: CGFloat, rowH: CGFloat) {
        let chordMode = settings.playMode == .chord
        let scaled = (0..<12).contains { !store.inScale(root + $0, root: root) }
        ctx.fill(Path(CGRect(x: x0, y: 0, width: size.width - x0, height: size.height)), with: .color(Sheet.paper))
        var plates: [(CGRect, Bool)] = []
        var names: [(Text, CGPoint)] = []        // écrits après toutes les touches
        // Lignes unies : grisées si la note est hors de la gamme (ou, sans gamme,
        // si c'est une touche noire) ; la ligne 0, la touche jouée, est orangée.
        for r in 0..<rows {
            let off = Pattern.range.upperBound - r
            let y = CGFloat(r) * rowH
            let rect = CGRect(x: x0, y: y, width: size.width - x0, height: rowH)
            let note = root + off
            let ok = chordMode ? true : store.inScale(note, root: root)
            let grey = !chordMode && (scaled ? !ok : NoteName.isBlack(note))
            if off == 0 || grey { ctx.fill(Path(rect), with: .color(off == 0 ? Sheet.root : Sheet.shade)) }
            ctx.fill(Path(CGRect(x: x0, y: y + rowH - 0.5, width: size.width - x0, height: off % 12 == 0 ? 1 : 0.5)),
                     with: .color(off % 12 == 0 ? Sheet.beat : Sheet.hair))
            // Une touche de piano par ligne.
            let black = !chordMode && NoteName.isBlack(note)
            let key = CGRect(x: 0, y: y + 0.5, width: x0 - 3, height: rowH - 1)
            ctx.fill(Path(roundedRect: key, cornerRadius: min(2, rowH / 4)),
                     with: .color(off == 0 ? Theme.accent : black ? Color(hex: 0x1D1B19) : Sheet.paper.opacity(ok ? 1 : 0.55)))
            // Lignes très fines : seulement quelques noms, mais lisibles.
            guard rowH >= 10.5 || [0, 5, 7, 12].contains(abs(off)) else { continue }
            // Étiquette : décalage + nom de la note réellement jouée
            var label = off == 0 ? "● \(NoteName.short(note))"
                : String(format: "%+d %@", off, NoteName.short(note))
            if chordMode {
                switch settings.chordGrid {
                case .degrees:
                    // Ligne k = k-ième note de l'accord, puis l'octave au-dessus / au-dessous.
                    let c = chord.isEmpty ? [root] : chord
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
            if rowH < 10.5 {   // une étiquette claire à cheval sur les touches voisines
                plates.append((CGRect(x: 30, y: min(size.height - 10, max(0, y + rowH / 2 - 5)), width: x0 - 33, height: 10), off == 0))
            }
            let tint = off == 0 ? Sheet.ink : black && rowH >= 10.5 ? Color(hex: ok ? 0xF2F2F2 : 0x77716A) : Sheet.ink.opacity(ok ? 1 : 0.5)
            names.append((Text(label)
                        .font(Theme.mono(rowH >= 10.5 ? min(10.5, rowH * 0.72) : 8, off % 12 == 0 ? .bold : .regular))
                        .foregroundColor(tint), CGPoint(x: x0 - 9, y: min(size.height - 5, max(5, y + rowH / 2)))))
        }
        for (rect, root) in plates { ctx.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(root ? Theme.accent : Sheet.paper)) }
        for (text, at) in names { ctx.draw(text, at: at, anchor: .trailing) }
        // Un temps sur deux, légèrement ombré : on compte les pas d'un coup d'œil.
        var beat = -1, dark = Path()
        for c in 0..<length {
            if settings.stepLevel(c) > 0 || c == 0 { beat += 1 }
            if beat % 2 == 1 { dark.addRect(CGRect(x: x0 + CGFloat(c) * colW, y: 0, width: colW, height: size.height)) }
        }
        ctx.fill(dark, with: .color(.black.opacity(0.06)))
        // Colonnes : trait fin par pas, moyen par temps, épais par mesure.
        for c in 0...length {
            let x = x0 + CGFloat(c) * colW
            let level = c == length ? 2 : settings.stepLevel(c)
            ctx.fill(Path(CGRect(x: x, y: 0, width: level == 2 ? 2 : level == 1 ? 1 : 0.5, height: size.height)),
                     with: .color(level == 2 ? Sheet.bar : level == 1 ? Sheet.beat : Sheet.hair))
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
                    let mid = x0 + (CGFloat(c) + 0.5) * colW
                    var top = size.height
                    if let seg = segments {
                        // Une colonne de diodes : autant d'allumées que de frappes.
                        let n = Int((v * Double(seg - 1)).rounded()) + 1
                        let pitch = (size.height - 6) / CGFloat(seg), w = min(18, colW - 6)
                        for i in 0..<seg {
                            let r = CGRect(x: mid - w / 2, y: size.height - 3 - CGFloat(i + 1) * pitch + 1, width: w, height: pitch - 2)
                            ctx.fill(Path(roundedRect: r, cornerRadius: 1.5), with: .color(i < n ? color : Theme.line.opacity(0.7)))
                        }
                    } else {
                        // Un petit fader : la fente, ce qui est sous le bouton, le bouton.
                        let y = min(size.height - 5, max(5, 2 + (size.height - 4) * (1 - v)))
                        top = y
                        ctx.fill(Path(roundedRect: CGRect(x: mid - 2, y: 2, width: 4, height: size.height - 4), cornerRadius: 2), with: .color(.black))
                        ctx.fill(Path(roundedRect: CGRect(x: mid - 2, y: y, width: 4, height: size.height - 2 - y), cornerRadius: 2), with: .color(color))
                        let w = max(4, min(30, colW - 6)), now = c == head && here, lit = s.on || own > 0
                        let cap = CGRect(x: mid - w / 2, y: y - 4, width: w, height: 8)
                        ctx.fill(Path(roundedRect: cap.offsetBy(dx: 0, dy: 2), cornerRadius: 2), with: .color(.black.opacity(0.6)))
                        ctx.fill(Path(roundedRect: cap, cornerRadius: 2), with: .color(now ? Theme.accent : lit ? Mat.paper : Color(hex: 0x55504B)))
                        ctx.fill(Path(CGRect(x: cap.minX + 2, y: y - 0.5, width: w - 4, height: 1)), with: .color(Theme.bg.opacity(0.7)))
                    }
                    if let t = caption?(s), colW > 26 {
                        // À côté du bouton s'il y a la place, sinon là où il n'est pas.
                        let beside = colW > 66
                        ctx.draw(Text(t).font(Theme.mono(8, .bold)).foregroundColor(Theme.ink),
                                 at: beside ? CGPoint(x: mid + 18, y: segments == nil ? min(size.height - 6, max(6, top)) : size.height / 2)
                                            : CGPoint(x: segments == nil ? mid : mid + 10, y: top < size.height / 2 ? size.height - 6 : 6),
                                 anchor: beside ? .leading : .center)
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
        func tonic(_ n: Int, _ ok: Bool) -> Bool { store.scaleOn && ok && ((n - store.tonic(for: live.root)) % 12 + 12) % 12 == 0 }
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
        for (i, n) in whites.enumerated() {
            // Une touche tenue ou qui sonne s'enfonce : on ne voit plus sa tranche.
            let sounds = n == live.sounding, down = held.contains(n) || sounds
            let r = CGRect(x: CGFloat(i) * ww + 0.75, y: 0, width: ww - 1.5, height: size.height - 1)
            let ok = store.inScale(n, root: live.root)
            let face = held.contains(n) ? Theme.accent : n == live.root ? Color(hex: 0xF3B58A) : ok ? Color(hex: 0xECE8E1) : Color(hex: 0x8E8A84)
            ctx.fill(Path(roundedRect: r, cornerRadius: 3), with: .color(Color(hex: 0x6F6A63)))
            let top = Path(roundedRect: CGRect(x: r.minX, y: 0, width: r.width, height: r.height - (down ? 1 : 5)), cornerRadius: 3)
            ctx.fill(top, with: .color(face))
            ctx.fill(top, with: .linearGradient(Gradient(colors: [.black.opacity(down ? 0.38 : 0.22), .clear]),
                                                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * (down ? 0.5 : 0.22))))
            if tonic(n, ok) {
                ctx.fill(Path(CGRect(x: r.minX + 3, y: size.height * 0.64, width: r.width - 6, height: 3)), with: .color(Theme.accent))
            }
            if sounds { ctx.stroke(top, with: .color(Theme.accent), lineWidth: 3) }
            if n >= kb0 && n < kb0 + 17 {
                ctx.fill(Path(CGRect(x: r.minX + 3, y: size.height - 10, width: r.width - 6, height: 2)), with: .color(.black.opacity(0.35)))
            }
            if n % 12 == 0 {
                ctx.draw(Text(NoteName.name(n)).font(Theme.mono(8, .bold)).foregroundColor(Color(hex: 0x4A4640)),
                         at: CGPoint(x: r.midX, y: size.height - 17))
            }
            if n == store.settings.refNote {
                ctx.fill(Path(ellipseIn: CGRect(x: r.midX - 3, y: size.height - 31, width: 6, height: 6)), with: .color(Color(hex: 0xC2500A)))
            }
        }
        for n in lo...hi where NoteName.isBlack(n) {
            let r = blackRect(n, whites: whites, ww: ww, h: size.height)
            let sounds = n == live.sounding, down = held.contains(n) || sounds
            let ok = store.inScale(n, root: live.root)
            ctx.fill(Path(roundedRect: r.insetBy(dx: -1, dy: 0).offsetBy(dx: 1, dy: down ? 0 : 2), cornerRadius: 2), with: .color(.black.opacity(0.45)))
            ctx.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(Color(hex: 0x0A0A0A)))
            let top = Path(roundedRect: CGRect(x: r.minX + 2, y: 0, width: r.width - 4, height: r.height - (down ? 2 : 7)), cornerRadius: 2)
            ctx.fill(top, with: .color(held.contains(n) ? Theme.accent : n == live.root ? Color(hex: 0x9A4A12)
                                       : ok ? Color(hex: store.scaleOn ? 0x45413D : 0x2A2725) : Color(hex: 0x131212)))
            ctx.fill(Path(CGRect(x: r.minX + 3, y: r.height - (down ? 4 : 9), width: max(0, r.width - 6), height: 1)), with: .color(.white.opacity(0.22)))
            if tonic(n, ok) {
                ctx.fill(Path(CGRect(x: r.minX + 4, y: r.height * 0.62, width: r.width - 8, height: 3)), with: .color(Theme.accent))
            }
            if sounds { ctx.stroke(top, with: .color(Theme.accent), lineWidth: 2.5) }
        }
        // Le feutre rouge-brun d'où sortent les touches.
        ctx.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: 2)), with: .color(Color(hex: 0x7A380B)))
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
