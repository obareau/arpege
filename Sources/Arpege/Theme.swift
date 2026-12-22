import AppKit
import SwiftUI

/// Charte Robōtariis : fond #0A0A0A, blanc #F2F2F2, un seul accent orange
/// #F97316, gris de structure #2E2E2E / #484848, Menlo partout.
/// Rend le clavier aux notes : plus aucun champ texte n'a le focus.
enum Focus {
    static func clear() {
        if NSApp.keyWindow?.firstResponder is NSText { NSApp.keyWindow?.makeFirstResponder(nil) }
    }
}

enum Theme {
    static let bg = Color(hex: 0x0A0A0A)
    static let ink = Color(hex: 0xF2F2F2)
    static let accent = Color(hex: 0xF97316)
    static let line = Color(hex: 0x2E2E2E)
    static let dim = Color(hex: 0x484848)
    static let panel = Color(hex: 0x111111)
    static let muted = Color(hex: 0xF2F2F2).opacity(0.5)

    static func mono(_ size: CGFloat = 11, _ weight: Font.Weight = .regular) -> Font {
        .custom("Menlo", size: size).weight(weight)
    }

    /// Sur-titre interlettré : une espace entre chaque caractère.
    static func spaced(_ s: String) -> String {
        s.uppercased().map(String.init).joined(separator: " ")
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// Bouton plat bordé, accent orange quand actif.
struct ArpButtonStyle: ButtonStyle {
    var active = false
    var prominent = false
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.mono(compact ? 10 : 11, prominent ? .bold : .regular))
            .padding(.horizontal, compact ? 7 : 10)
            .padding(.vertical, compact ? 3 : 6)
            .frame(minHeight: compact ? 22 : 28)
            .foregroundStyle(prominent ? Theme.bg : (active ? Theme.accent : Theme.ink))
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(prominent ? Theme.accent : (active ? Theme.accent.opacity(0.14) : Theme.panel))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(prominent ? Theme.accent : (active ? Theme.accent : Theme.line), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(Rectangle())
    }
}

struct SectionHeader: View {
    let title: String
    var body: some View {
        HStack(spacing: 8) {
            Text(Theme.spaced(title))
                .font(Theme.mono(9, .bold))
                .foregroundStyle(Theme.accent)
                .fixedSize()
            Rectangle().fill(Theme.line).frame(height: 1)
        }
        .padding(.top, 8)
    }
}

/// Bouton à icône : prend moins de place qu'un mot, l'aide dit ce qu'il fait.
struct IconButton: View {
    let symbol: String
    let help: String
    let action: () -> Void
    init(symbol: String, help: String, action: @escaping () -> Void) {
        self.symbol = symbol; self.help = help; self.action = action
    }
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold)).frame(width: 14)
        }
        .help(help)
        .accessibilityLabel(help)
    }
}

/// Petit libellé gris à gauche d'un réglage.
struct Label2: View {
    let text: String
    var width: CGFloat = 70
    var body: some View {
        Text(text)
            .font(Theme.mono(10))
            .foregroundStyle(Theme.muted)
            .frame(width: width, alignment: .leading)
    }
}

/// Sélecteur segmenté maison.
struct Seg<T: Hashable>: View {
    let options: [T]
    @Binding var value: T
    let label: (T) -> String
    var help: ((T) -> String)? = nil

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { i, o in
                let on = o == value
                Text(label(o))
                    .font(Theme.mono(10, on ? .bold : .regular))
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .foregroundStyle(on ? Theme.bg : Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 22)
                    .padding(.horizontal, 4)
                    .background(on ? Theme.accent : Theme.panel)
                    .overlay(alignment: .leading) {
                        if i > 0 { Rectangle().fill(Theme.line).frame(width: 1) }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { value = o }
                    .help(help?(o) ?? "")
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.line, lineWidth: 1))
    }
}

/// Curseur dessiné : piste grise, remplissage orange, valeur à droite.
struct ArpSlider: View {
    let label: String
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...1
    var display: (Double) -> String = { String(format: "%.0f%%", $0 * 100) }

    var body: some View {
        HStack(spacing: 8) {
            Label2(text: label)
            GeometryReader { g in
                let f = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.line).frame(height: 4)
                    Capsule().fill(Theme.accent).frame(width: max(4, g.size.width * f), height: 4)
                    Circle().fill(Theme.ink)
                        .frame(width: 12, height: 12)
                        .offset(x: (g.size.width - 12) * f)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                    let x = min(max(0, v.location.x / g.size.width), 1)
                    value = range.lowerBound + x * (range.upperBound - range.lowerBound)
                })
            }
            .frame(height: 18)
            Text(display(value))
                .font(Theme.mono(10))
                .foregroundStyle(Theme.ink)
                .frame(width: 40, alignment: .trailing)
        }
    }
}

/// Nombre qu'on règle en glissant verticalement, ou avec − / +.
struct DragNumber: View {
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 1
    var format = "%.0f"
    var size: CGFloat = 22
    @Local private var start: Double? = nil

    var body: some View {
        HStack(spacing: 4) {
            Button("−") { value = max(range.lowerBound, value - step) }
                .buttonStyle(ArpButtonStyle(compact: true))
            Text(String(format: format, value))
                .font(Theme.mono(size, .bold))
                .foregroundStyle(Theme.ink)
                .frame(minWidth: size * 2.2)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 1).onChanged { v in
                    if start == nil { start = value }
                    let d = (-v.translation.height / 3).rounded() * step
                    value = min(range.upperBound, max(range.lowerBound, (start ?? value) + d))
                }.onEnded { _ in start = nil })
                .help("Glisser vers le haut ou le bas")
            Button("+") { value = min(range.upperBound, value + step) }
                .buttonStyle(ArpButtonStyle(compact: true))
        }
    }
}

/// Menu déroulant au style de l'app.
/// Liste déroulante : un bouton qui ouvre une bulle avec les choix.
/// (Ni `Menu` ni `Picker` : leur libellé natif se fait rogner sur macOS 13,
/// et un menu invisible posé par-dessus ne reçoit pas les clics.)
struct ArpMenu: View {
    let title: String
    let items: [(String, () -> Void)]
    var selected: String? = nil
    @Local private var open = false

    var body: some View {
        let current = selected ?? title
        Button(action: { open.toggle() }) {
            HStack {
                Text(title).font(Theme.mono(10)).foregroundStyle(Theme.ink).lineLimit(1)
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
        .popover(isPresented: $open, arrowEdge: .leading) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(items.enumerated()), id: \.offset) { i, it in
                            let on = it.0 == current
                            Button(action: { it.1(); open = false }) {
                                HStack(spacing: 8) {
                                    Text(on ? "●" : " ").font(Theme.mono(9)).foregroundStyle(Theme.accent)
                                    Text(it.0).font(Theme.mono(11, on ? .bold : .regular))
                                        .foregroundStyle(on ? Theme.accent : Theme.ink)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 10)
                                .frame(height: 24)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(MenuRowStyle())
                            .id(i)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .frame(width: 220, height: min(CGFloat(items.count) * 24 + 12, 360))
                .background(Theme.panel)
                .onAppear {
                    if let i = items.firstIndex(where: { $0.0 == current }) { proxy.scrollTo(i, anchor: .center) }
                }
            }
        }
    }
}

private struct MenuRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Theme.accent.opacity(0.25) : Color.clear)
    }
}
