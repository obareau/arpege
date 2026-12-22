import Foundation

/// Ce qui fait qu'un motif ne se répète pas à l'identique : bandes de longueurs
/// différentes (polymétrie), pas conditionnels et Fill. Règles communes à la
/// lecture (Sequencer) et à l'export (ClipExport).

// MARK: - Polymétrie

/// Les bandes de réglage qui peuvent tourner sur leur propre longueur.
enum LaneKind: String, CaseIterable {
    case vel, gate, prob, ratchet

    func copy(from a: Step, to b: inout Step) {
        switch self {
        case .vel: b.vel = a.vel
        case .gate: b.gate = a.gate
        case .prob: b.prob = a.prob
        case .ratchet: b.ratchet = a.ratchet
        }
    }
}

/// Longueur de chaque bande ; 0 = comme le motif.
struct LaneLengths: Codable, Equatable {
    var vel = 0, gate = 0, prob = 0, ratchet = 0

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v(_ k: CodingKeys) -> Int {
            min(Pattern.maxSteps, max(0, (try? c.decodeIfPresent(Int.self, forKey: k)) ?? 0))
        }
        vel = v(.vel); gate = v(.gate); prob = v(.prob); ratchet = v(.ratchet)
    }

    subscript(_ k: LaneKind) -> Int {
        get {
            switch k {
            case .vel: return vel
            case .gate: return gate
            case .prob: return prob
            case .ratchet: return ratchet
            }
        }
        set {
            switch k {
            case .vel: vel = newValue
            case .gate: gate = newValue
            case .prob: prob = newValue
            case .ratchet: ratchet = newValue
            }
        }
    }

    var active: [Int] { [vel, gate, prob, ratchet].filter { $0 > 0 } }
}

extension Pattern {
    /// Le pas tel qu'il joue : la note vient du pas `i`, et chaque bande qui a sa
    /// propre longueur est lue à sa place à elle. `k` = pas joués depuis le départ.
    func resolved(_ i: Int, at k: Int) -> Step {
        var s = steps[i]
        for lane in LaneKind.allCases {
            let l = lanes[lane]
            if l > 0 { lane.copy(from: steps[k % l], to: &s) }
        }
        return s
    }

    /// Le motif a-t-il des pas réservés au Fill ? Sinon le Fill est automatique.
    var hasFillSteps: Bool { steps.prefix(length).contains { $0.on && $0.cond == .fill } }
}

// MARK: - Pas conditionnels

/// Quand un pas joue. « 2:4 » = au 2e tour sur 4.
enum Cond: String, Codable, CaseIterable {
    case always = ""
    case c12 = "1:2", c22 = "2:2"
    case c13 = "1:3", c23 = "2:3", c33 = "3:3"
    case c14 = "1:4", c24 = "2:4", c34 = "3:4", c44 = "4:4"
    case c18 = "1:8", c88 = "8:8"
    case fill = "FILL", noFill = "SAUF"

    /// Le tour (à partir de 1) et la période, pour les conditions qui comptent.
    var cycle: (nth: Int, every: Int)? {
        let p = rawValue.split(separator: ":").compactMap { Int($0) }
        return p.count == 2 ? (p[0], p[1]) : nil
    }

    /// `loop` = tours complets du motif déjà joués (0 au premier).
    func allows(loop: Int, fill: Bool) -> Bool {
        switch self {
        case .always: return true
        case .fill: return fill
        case .noFill: return !fill
        default:
            guard let c = cycle else { return true }
            return loop % c.every == c.nth - 1
        }
    }

    var help: String {
        switch self {
        case .always: return "Joue à chaque tour"
        case .fill: return "Joue seulement pendant le Fill"
        case .noFill: return "Joue sauf pendant le Fill"
        default:
            guard let c = cycle else { return "" }
            return "Joue au \(c.nth == 1 ? "1er" : "\(c.nth)e") tour sur \(c.every)"
        }
    }
}

// MARK: - Fill

enum Fill {
    /// Fill automatique : le pas s'emballe. Un pas sur deux se dédouble, le dernier
    /// de chaque groupe de quatre part en rafale, le troisième saute à l'octave.
    /// Les pas liés gardent leur liaison. `dur` = durée du pas en secondes.
    static func apply(_ s: Step, at k: Int, dur: Double) -> (step: Step, octave: Int) {
        var s = s
        s.prob = 1
        s.vel = min(127, s.vel + 10)
        if s.link == .none {
            var r = max(s.ratchet, [1, 2, 1, 4][k % 4])
            // Sous 25 ms par frappe, l'oreille n'entend plus des notes mais un bourdon.
            while r > max(1, s.ratchet) && dur / Double(r) < 0.025 { r -= 1 }
            s.ratchet = min(Step.maxRatchet, r)
        }
        return (s, k % 4 == 2 ? 1 : 0)
    }
}

// MARK: - Compteurs

/// Pas joués et tours complets, motif par motif : dans une chaîne A B A B,
/// chaque motif garde son propre compte.
struct GrooveCounters {
    private var played: [Int: Int] = [:]
    private var loops: [Int: Int] = [:]

    func played(_ p: Int) -> Int { played[p] ?? 0 }
    func loop(_ p: Int) -> Int { loops[p] ?? 0 }

    mutating func step(_ p: Int, looped: Bool) {
        played[p, default: 0] += 1
        if looped { loops[p, default: 0] += 1 }
    }
    mutating func reset() { played = [:]; loops = [:] }
    mutating func reset(_ p: Int) { played[p] = nil; loops[p] = nil }
}

enum Cycle {
    static func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }
    static func lcm(_ a: Int, _ b: Int) -> Int { a / gcd(a, b) * b }

    /// Combien de fois répéter un passage pour que les bandes et les conditions
    /// du motif retombent sur leur point de départ. `played` et `loops` = pas et
    /// tours de ce motif dans un passage.
    static func passes(_ p: Pattern, played: Int, loops: Int) -> Int {
        var r = 1
        for l in p.lanes.active where played > 0 { r = lcm(r, l / gcd(l, played)) }
        for s in p.steps.prefix(p.length) where s.on && loops > 0 {
            if let c = s.cond.cycle { r = lcm(r, c.every / gcd(c.every, loops)) }
        }
        return r
    }
}
