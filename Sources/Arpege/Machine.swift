import SwiftUI

/// Les pièces de la machine : touches, vumètres, potards, écran.
enum Mat {
    static let paper = Color(hex: 0xE8E4DC), plate = Color(hex: 0x161412), cap = Color(hex: 0x2A2725), under = Color(hex: 0x3A3735)
    static let metal = LinearGradient(colors: [Color(white: 0.62), Color(white: 0.30)], startPoint: .top, endPoint: .bottom)
}

/// Touche épaisse, qui s'enfonce sous le doigt et reste enfoncée si elle est active.
struct KeyCapStyle: ButtonStyle {
    var lit = false          // allumée, orange
    var down = false         // enfoncée sans être allumée
    func makeBody(configuration: Configuration) -> some View {
        KeyCap(lit: lit, down: down || lit || configuration.isPressed) { configuration.label }
    }
}

struct KeyCap<Content: View>: View {
    let lit: Bool
    let down: Bool
    @ViewBuilder let content: () -> Content
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        content()
            .foregroundStyle(lit ? Theme.bg : Theme.ink)
            .background(lit ? Theme.accent : Mat.cap)
            .overlay(alignment: .top) { Rectangle().fill(Color.white.opacity(down ? 0 : 0.16)).frame(height: 1) }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .offset(y: down ? 3 : 0)
            .background { RoundedRectangle(cornerRadius: 4).fill(lit ? Color(hex: 0x7A380B) : Mat.under).offset(y: 4) }
            .opacity(enabled ? 1 : 0.5)
            .padding(.bottom, 4)
            .contentShape(Rectangle())
    }
}

/// Le dessin d'un motif en tout petit : ses vraies notes.
struct MiniRoll: View, Equatable {
    let pattern: Pattern
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            let n = CGFloat(pattern.length), w = size.width / n
            var p = Path()
            for c in 0..<pattern.length where pattern.steps[c].on {
                let y = CGFloat(12 - pattern.steps[c].note) / 24 * (size.height - 2)
                p.addRect(CGRect(x: CGFloat(c) * w, y: y, width: max(1.2, w * 0.8), height: 2))
            }
            ctx.fill(p, with: .color(color))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Vumètres

/// Deux cadrans : ce que joue le synthé interne, et les notes envoyées en MIDI.
struct Meters: View {
    @ObservedObject var store: Store
    var body: some View {
        HStack(spacing: 8) {
            Dial(meter: store.synth.meter, name: store.settings.synthOn ? "son" : "son muet",
                 marks: [-60, -20, -12, -6, 0].map { (Meter.dbPlace($0), "\(Int(-$0))") }, hot: Meter.dbPlace(-6),
                 place: Meter.dbPlace, text: { $0 <= -60 ? "-∞" : "\(Int($0.rounded())) dB" })
                .help("Le son du synthé interne, en crête, avant le réglage de volume")
            Dial(meter: store.seq.meter, name: "midi",
                 marks: [0, 32, 64, 96, 127].map { (Meter.velPlace($0), "\(Int($0))") }, hot: Meter.velPlace(110),
                 place: Meter.velPlace, text: { $0 <= 0 ? "–" : "\(Int($0.rounded()))" })
                .help("Vélocité des notes envoyées en MIDI, à chaque frappe")
        }
    }
}

private struct Dial: View {
    @ObservedObject var meter: Meter
    let name: String
    let marks: [(Double, String)]
    let hot: Double
    let place: (Double) -> Double
    let text: (Double) -> String
    fileprivate static let half = 0.66

    var body: some View {
        ZStack {
            Face(marks: marks.map(\.0), names: marks.map(\.1), hot: hot).equatable()
            Needle(meter: meter, awake: meter.awake, name: name.uppercased(), hot: hot, place: place, text: text)
        }
        .background(Mat.paper)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color(white: 0.30), lineWidth: 1.5))
        .accessibilityElement().accessibilityLabel("Niveau \(name)")
    }

    /// L'aiguille et sa valeur, en AppKit : trente images par seconde sans réveiller toute l'interface.
    private struct Needle: NSViewRepresentable {
        let meter: Meter
        let awake: Bool
        let name: String
        let hot: Double
        let place: (Double) -> Double
        let text: (Double) -> String

        func makeNSView(context: Context) -> Drawing { Drawing() }
        func updateNSView(_ v: Drawing, context: Context) { v.dial = self; v.run(awake) }
        static func dismantleNSView(_ v: Drawing, coordinator: ()) { v.run(false) }

        final class Drawing: NSView {
            var dial: Needle? { didSet { needsDisplay = true } }
            private var timer: Timer?
            override var isFlipped: Bool { true }
            override func hitTest(_ point: NSPoint) -> NSView? { nil }

            func run(_ on: Bool) {
                if on, timer == nil {
                    let t = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in self?.needsDisplay = true }
                    RunLoop.main.add(t, forMode: .common)      // aussi pendant qu'on glisse un bouton
                    timer = t
                } else if !on { timer?.invalidate(); timer = nil }
            }

            override func draw(_ dirtyRect: NSRect) {
                guard let d = dial else { return }
                let v = d.awake ? d.meter.level() : d.meter.floor, w = bounds.width, h = bounds.height
                let a = (d.place(v) * 2 - 1) * Dial.half, c = NSPoint(x: w / 2, y: h * 1.14), r = h * 0.96
                let black = NSColor(srgbRed: 0.04, green: 0.04, blue: 0.04, alpha: 1)
                let orange = NSColor(srgbRed: 0.976, green: 0.451, blue: 0.086, alpha: 1)
                let p = NSBezierPath()
                p.move(to: c); p.line(to: NSPoint(x: c.x + r * sin(a), y: c.y - r * cos(a)))
                p.lineWidth = 1.5; black.setStroke(); p.stroke()
                black.setFill(); NSRect(x: 0, y: h - 16, width: w, height: 16).fill()
                let font = NSFont(name: "Menlo-Bold", size: 8) ?? .boldSystemFont(ofSize: 8)
                func label(_ s: String, _ color: NSColor) -> NSAttributedString { NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color]) }
                label(d.name, .white).draw(at: NSPoint(x: 6, y: h - 13))
                let t = label(d.text(v), d.place(v) > d.hot ? orange : NSColor(white: 0.6, alpha: 1))
                t.draw(at: NSPoint(x: w - 6 - t.size().width, y: h - 13))
            }
        }
    }

    /// Le cadran, dessiné une fois : seule l'aiguille bouge.
    private struct Face: View, Equatable {
        let marks: [Double]
        let names: [String]
        let hot: Double
        var body: some View {
            Canvas { ctx, size in
                let c = CGPoint(x: size.width / 2, y: size.height * 1.14), R = size.height * 0.90
                func angle(_ x: Double) -> Double { -Double.pi / 2 + (x * 2 - 1) * Dial.half }
                func at(_ x: Double, _ r: Double) -> CGPoint { CGPoint(x: c.x + r * cos(angle(x)), y: c.y + r * sin(angle(x))) }
                func arc(_ a: Double, _ b: Double, _ color: Color, _ w: Double) {
                    var p = Path()
                    p.addArc(center: c, radius: R, startAngle: .radians(angle(a)), endAngle: .radians(angle(b)), clockwise: false)
                    ctx.stroke(p, with: .color(color), lineWidth: w)
                }
                arc(0, hot, Theme.bg, 1.2); arc(hot, 1, Theme.accent, 3)
                for (x, s) in zip(marks, names) {
                    let color = x >= hot ? Color(hex: 0xC2500A) : Theme.bg
                    var p = Path(); p.move(to: at(x, R)); p.addLine(to: at(x, R + 4))
                    ctx.stroke(p, with: .color(color), lineWidth: 1.2)
                    ctx.draw(Text(s).font(Theme.mono(7, .bold)).foregroundColor(color), at: at(x, R + 9))
                }
            }
        }
    }
}

// MARK: - Potards

/// On tourne en glissant vers le haut ou le bas ; double-clic : valeur d'origine.
struct Knob: View {
    let label: String
    @Binding var value: Double
    let normal: Double
    @Local private var start: Double? = nil

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Scale(value: value).equatable()
                Circle().fill(Color.black).frame(width: 36, height: 36).offset(y: 2)
                Circle().fill(LinearGradient(colors: [Color(hex: 0x4A4643), Color(hex: 0x1D1B1A)], startPoint: .top, endPoint: .bottom))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 1)).frame(width: 34, height: 34)
                Capsule().fill(Mat.paper).frame(width: 3, height: 12).offset(y: -9)
                    .rotationEffect(.degrees(-135 + 270 * value))
            }
            .frame(width: 54, height: 50)
            HStack(spacing: 4) {
                Text(label).foregroundStyle(Theme.muted)
                Text("\(Int((value * 100).rounded()))").foregroundStyle(Theme.ink)
            }
            .font(Theme.mono(9, .bold)).lineLimit(1).fixedSize()
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 1)
            .onChanged { v in
                if start == nil { start = value }
                value = min(1, max(0, (start ?? value) + (v.translation.width - v.translation.height) / 140))
            }
            .onEnded { _ in start = nil })
        .simultaneousGesture(TapGesture(count: 2).onEnded { value = normal })
        .help("\(label.capitalized) : glisser vers le haut ou le bas. Double-clic : \(Int(normal * 100)) %")
        .accessibilityElement().accessibilityLabel(label).accessibilityValue("\(Int(value * 100)) %")
        .accessibilityAdjustableAction { value = min(1, max(0, value + ($0 == .increment ? 0.05 : -0.05))) }
    }

    private struct Scale: View, Equatable {
        let value: Double
        var body: some View {
            Canvas { ctx, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                for k in 0...20 {
                    let f = Double(k) / 20, a = (-225 + 270 * f) * Double.pi / 180, big = k % 5 == 0
                    var p = Path()
                    p.move(to: CGPoint(x: c.x + 20.5 * cos(a), y: c.y + 20.5 * sin(a)))
                    p.addLine(to: CGPoint(x: c.x + (big ? 25 : 23.5) * cos(a), y: c.y + (big ? 25 : 23.5) * sin(a)))
                    ctx.stroke(p, with: .color(f <= value + 0.001 && value > 0 ? Theme.accent : Theme.dim), lineWidth: big ? 2 : 1.2)
                }
            }
        }
    }
}

/// Toujours visible en haut à droite : les cadrans et les trois potards.
struct MasterSection: View {
    @ObservedObject var store: Store
    var body: some View {
        VStack(spacing: 10) {
            Meters(store: store).frame(height: 76)
            HStack(spacing: 0) {
                Knob(label: "swing", value: $store.settings.swing, normal: 0)
                Knob(label: "volume", value: $store.settings.volume, normal: 0.8)
                Knob(label: "réverbe", value: $store.settings.reverb, normal: 0.25)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(Mat.plate)
        .overlay { Screws().equatable().allowsHitTesting(false) }
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
    }
}

private struct Screws: View, Equatable {
    var body: some View {
        Canvas { ctx, size in
            for (i, p) in [(7.0, 7.0), (size.width - 7, 7), (7, size.height - 8), (size.width - 7, size.height - 8)].enumerated() {
                ctx.fill(Path(ellipseIn: CGRect(x: p.0 - 3, y: p.1 - 3, width: 6, height: 6)), with: .color(Color(white: 0.42)))
                let a = Double(i) * 0.9 + 0.4
                var s = Path()
                s.move(to: CGPoint(x: p.0 - 2.4 * cos(a), y: p.1 - 2.4 * sin(a)))
                s.addLine(to: CGPoint(x: p.0 + 2.4 * cos(a), y: p.1 + 2.4 * sin(a)))
                ctx.stroke(s, with: .color(.black), lineWidth: 1)
            }
        }
    }
}

/// Un écran encastré, où s'affiche ce que la machine joue.
struct Screen<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        content()
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background {
                Canvas { ctx, size in
                    ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0x1C0F06)))
                    var p = Path(), y = 0.0
                    while y < size.height { p.addRect(CGRect(x: 0, y: y, width: size.width, height: 1)); y += 3 }
                    ctx.fill(p, with: .color(.black.opacity(0.28)))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color(hex: 0x4A3F37), lineWidth: 1.5))
    }
}

// MARK: - Une touche par pas

/// La rangée de touches au-dessus de la grille : claire = le pas joue, sombre =
/// silence. Un clic l'allume ou l'éteint, glisser en peint plusieurs. Le voyant
/// et la touche enfoncée suivent la lecture.
struct StepKeys: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live
    @Local private var paint: Bool? = nil

    var body: some View {
        GeometryReader { g in
            let p = store.current, x0 = SequenceGrid.labelW
            let colW = (g.size.width - x0) / CGFloat(p.length)
            Canvas { ctx, size in draw(ctx, size, p, x0: x0, colW: colW) }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        Focus.clear()
                        guard v.location.x >= x0 else { return }
                        let c = Int((v.location.x - x0) / colW)
                        guard c < p.length else { return }
                        let on = store.current.steps[c].on
                        if paint == nil { paint = !on }
                        if let want = paint, want != on { store.setStep(c) { $0.on = want } }
                    }
                    .onEnded { _ in paint = nil })
        }
        .help("Une touche par pas : clic pour l'allumer ou l'éteindre, glisser pour en changer plusieurs")
        .accessibilityElement().accessibilityLabel("Touches des pas, \(store.current.steps.prefix(store.current.length).filter(\.on).count) allumées sur \(store.current.length)")
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, _ p: Pattern, x0: CGFloat, colW: CGFloat) {
        let here = live.playing && live.pattern == store.settings.current
        ctx.draw(Text(Theme.spaced("pas")).font(Theme.mono(8, .bold)).foregroundColor(Theme.muted),
                 at: CGPoint(x: x0 - 6, y: size.height / 2 + 2), anchor: .trailing)
        for c in 0..<p.length {
            let on = p.steps[c].on, now = here && c == live.step, level = store.settings.stepLevel(c)
            let x = x0 + CGFloat(c) * colW + 1.5, w = colW - 3, mid = x + w / 2
            // Voyant au-dessus de la touche ; les temps forts ont un repère.
            if now {
                ctx.fill(Path(CGRect(x: mid - 11, y: 0, width: 22, height: 14)),
                         with: .radialGradient(Gradient(colors: [Theme.accent.opacity(0.8), .clear]), center: CGPoint(x: mid, y: 3), startRadius: 1, endRadius: 11))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: mid - 2.5, y: 0.5, width: 5, height: 5)),
                     with: .color(now ? Theme.accent : level == 2 ? Theme.accent.opacity(0.45) : level == 1 ? Theme.dim : Theme.line))
            let top = 8.0, h = size.height - top - 3, dy = now ? 2.0 : 0
            ctx.fill(Path(roundedRect: CGRect(x: x, y: top + 3, width: w, height: h), cornerRadius: 3), with: .color(on ? Color(hex: 0x8E887E) : .black))
            let face = CGRect(x: x, y: top + dy, width: w, height: h)
            ctx.fill(Path(roundedRect: face, cornerRadius: 3), with: .color(now && on ? Theme.accent : on ? Mat.paper : Mat.cap))
            ctx.fill(Path(CGRect(x: x + 2, y: face.minY, width: max(0, w - 4), height: 1)), with: .color(.white.opacity(on ? 0.7 : 0.15)))
            ctx.draw(Text("\(c + 1)").font(Theme.mono(colW < 22 ? 7 : 10, level > 0 ? .bold : .regular))
                        .foregroundColor(on ? Theme.bg : now ? Theme.accent : Theme.muted),
                     at: CGPoint(x: face.midX, y: face.midY))
        }
    }
}

/// Une mémoire de motif : sa lettre, son nom et ses vraies notes. Le voyant est
/// allumé quand elle joue, il clignote quand elle attend son tour.
struct MemoryPad: View {
    let live: Live           // non observé : seul le voyant suit la lecture
    let letter: String
    let pattern: Pattern
    let index: Int
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(letter).font(Theme.mono(15, .bold)).foregroundStyle(on ? Theme.accent : Theme.ink)
                VStack(alignment: .leading, spacing: 3) {
                    Text(pattern.name.isEmpty ? "Sans nom" : pattern.name).font(Theme.mono(8)).foregroundStyle(on ? Theme.ink : Theme.muted).lineLimit(1)
                    MiniRoll(pattern: pattern, color: on ? Theme.accent : Mat.paper.opacity(0.55)).equatable().frame(height: 13)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, 7).padding(.trailing, 6)
            .frame(maxWidth: .infinity).frame(height: 34)
            .overlay(alignment: .topTrailing) {
                Lamp(live: live, index: index, on: on).padding(4)
            }
        }
        .buttonStyle(KeyCapStyle(down: on))
        .help("Motif \(letter) — touches 1 à 8 de la rangée des chiffres. En lecture, il prend le relais à la fin du motif en cours (son voyant clignote)")
        .accessibilityLabel("Motif \(letter), \(pattern.name)")
    }

    private struct Lamp: View {
        @ObservedObject var live: Live
        let index: Int
        let on: Bool
        var body: some View {
            let here = live.playing && live.pattern == index, waiting = live.playing && on && !here
            Circle().fill(here || (waiting && live.step % 2 == 0) ? Theme.accent : Color.black.opacity(0.6)).frame(width: 5, height: 5)
        }
    }
}

/// Un halo sans flou à calculer.
struct Glow: View {
    var body: some View {
        RadialGradient(colors: [Theme.accent.opacity(0.7), .clear], center: .center, startRadius: 2, endRadius: 13)
    }
}
