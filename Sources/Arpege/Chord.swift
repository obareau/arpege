import Foundation

/// Mode de jeu : transposer le motif par la touche, ou égrener l'accord tenu.
enum PlayMode: String, Codable, CaseIterable, Identifiable {
    case transpose, chord
    var id: String { rawValue }
    var label: String { self == .transpose ? "Transposer" : "Accord" }
    var help: String {
        self == .transpose
            ? "Le motif est transposé par la dernière touche jouée"
            : "Arpège égrène l'accord tenu ; le motif donne le rythme"
    }
}

/// Ce que la grille apporte en mode accord.
enum ChordGrid: String, Codable, CaseIterable, Identifiable {
    case rhythm, interval, degrees
    var id: String { rawValue }
    var label: String {
        switch self {
        case .rhythm: return "Rythme"
        case .interval: return "Décalé"
        case .degrees: return "Degrés"
        }
    }
    var help: String {
        switch self {
        case .rhythm: return "Chaque pas allumé joue la note suivante de l'accord ; la hauteur écrite est ignorée"
        case .interval: return "Comme Rythme, et la hauteur du pas s'ajoute à la note de l'accord (+12 = une octave au-dessus)"
        case .degrees: return "Chaque pas choisit une note de l'accord : ligne 0 = la plus grave, 1 = la suivante…, au-delà on passe à l'octave"
        }
    }
}

/// De quel côté s'étendent les octaves.
enum OctDir: String, Codable, CaseIterable, Identifiable {
    case up, down, both
    var id: String { rawValue }
    var label: String { self == .up ? "↑" : (self == .down ? "↓" : "↕") }
    var help: String {
        switch self {
        case .up: return "Octaves au-dessus de l'accord"
        case .down: return "Octaves au-dessous de l'accord"
        case .both: return "Octaves des deux côtés"
        }
    }
}

/// L'ordre dans lequel l'accord est égrené.
enum ChordOrder: String, Codable, CaseIterable, Identifiable {
    // Classiques
    case up, down, upDown, upDownInc, downUp, downUpInc, played, chord
    // Façon Live
    case converge, diverge, convDiv, thumbUp, thumbUpDown, pinkyUp, pinkyUpDown
    // Hasards
    case random, randomNoRepeat, randomOnce, randomWalk
    // En plus
    case stairs, skip, octaveJump, inversions, strum

    var id: String { rawValue }

    static let families: [(String, [ChordOrder])] = [
        ("Classiques", [.up, .down, .upDown, .upDownInc, .downUp, .downUpInc, .played, .chord]),
        ("Convergent, pouce, auriculaire", [.converge, .diverge, .convDiv, .thumbUp, .thumbUpDown, .pinkyUp, .pinkyUpDown]),
        ("Hasards", [.random, .randomNoRepeat, .randomOnce, .randomWalk]),
        ("En plus", [.stairs, .skip, .octaveJump, .inversions, .strum]),
    ]

    var label: String {
        switch self {
        case .up: return "Montée"
        case .down: return "Descente"
        case .upDown: return "Montée-descente"
        case .upDownInc: return "Montée-descente, bouts doublés"
        case .downUp: return "Descente-montée"
        case .downUpInc: return "Descente-montée, bouts doublés"
        case .played: return "Ordre joué"
        case .chord: return "Accord plaqué"
        case .converge: return "Convergent"
        case .diverge: return "Divergent"
        case .convDiv: return "Convergent puis divergent"
        case .thumbUp: return "Pouce, montée"
        case .thumbUpDown: return "Pouce, montée-descente"
        case .pinkyUp: return "Auriculaire, montée"
        case .pinkyUpDown: return "Auriculaire, montée-descente"
        case .random: return "Hasard"
        case .randomNoRepeat: return "Hasard sans redite"
        case .randomOnce: return "Hasard figé"
        case .randomWalk: return "Marche au hasard"
        case .stairs: return "Escalier"
        case .skip: return "Une sur deux"
        case .octaveJump: return "Rebond d'octave"
        case .inversions: return "Renversements"
        case .strum: return "Gratté"
        }
    }

    /// Exemple sur Do Mi Sol Si (1 2 3 4), pour le menu.
    var example: String {
        switch self {
        case .up: return "1 2 3 4"
        case .down: return "4 3 2 1"
        case .upDown: return "1 2 3 4 3 2"
        case .upDownInc: return "1 2 3 4 4 3 2 1"
        case .downUp: return "4 3 2 1 2 3"
        case .downUpInc: return "4 3 2 1 1 2 3 4"
        case .played: return "dans l'ordre des touches"
        case .chord: return "1+2+3+4 ensemble"
        case .converge: return "1 4 2 3"
        case .diverge: return "3 2 4 1"
        case .convDiv: return "1 4 2 3 2 4 1"
        case .thumbUp: return "1 2 1 3 1 4"
        case .thumbUpDown: return "1 2 1 3 1 4 1 3"
        case .pinkyUp: return "1 4 2 4 3 4"
        case .pinkyUpDown: return "1 4 2 4 3 4 2 4"
        case .random: return "n'importe laquelle"
        case .randomNoRepeat: return "toutes passent avant de revenir"
        case .randomOnce: return "un ordre tiré, puis répété"
        case .randomWalk: return "une voisine au-dessus ou au-dessous"
        case .stairs: return "1 2 3 2 3 4"
        case .skip: return "1 3 2 4"
        case .octaveJump: return "1 1' 2 2' 3 3' 4 4'"
        case .inversions: return "1 2 3 4, puis 2 3 4 1'…"
        case .strum: return "accord égrené, bas puis haut"
        }
    }

    var help: String {
        switch self {
        case .played: return "Les notes dans l'ordre où les touches ont été enfoncées"
        case .chord: return "Tout l'accord à chaque pas"
        case .randomOnce: return "Un ordre au hasard est tiré à chaque nouvel accord, puis rejoué tel quel"
        case .randomWalk: return "Chaque note est la voisine de la précédente, au-dessus ou au-dessous"
        case .stairs: return "Groupes de trois qui montent d'une marche"
        case .octaveJump: return "Chaque note puis la même une octave plus haut"
        case .inversions: return "Montée, et à chaque tour l'accord se renverse (la basse passe en haut)"
        case .strum: return "Comme une guitare : l'accord est égrené très vite, vers le haut puis vers le bas"
        default: return example
        }
    }

    /// Plusieurs notes à la fois.
    var isGroup: Bool { self == .chord || self == .strum }
}

/// Le moteur : à partir de l'accord tenu, fournit les notes pas après pas.
/// Une file d'attente permet de connaître la note suivante (glissando) sans
/// changer ce qui sera joué, même dans les ordres au hasard.
struct ArpEngine {
    var order: ChordOrder = .up
    var octaves = 1
    var octDir: OctDir = .up
    var repeatCount = 1

    private(set) var played: [Int] = []      // ordre d'arrivée
    private var seq: [[Int]] = []            // un cycle, pour les ordres fixes
    private var expanded: [Int] = []         // notes triées, étendues aux octaves
    private var i = 0, cycle = 0, walk = 0
    private var bag: [Int] = []
    private var once: [Int] = []
    private var queue: [[Int]] = []
    private var last: [Int] = []
    private var rep = 0
    private(set) var strumUp = true

    var isEmpty: Bool { played.isEmpty }
    var sorted: [Int] { Array(Set(played)).sorted() }

    mutating func configure(order: ChordOrder, octaves: Int, octDir: OctDir, repeatCount: Int) {
        let o = max(1, min(4, octaves)), r = max(1, min(4, repeatCount))
        guard order != self.order || o != self.octaves || octDir != self.octDir || r != self.repeatCount else { return }
        let reorder = order != self.order
        self.order = order; self.octaves = o; self.octDir = octDir; self.repeatCount = r
        rebuild(keepPosition: !reorder)
    }

    mutating func set(chord: [Int]) {
        guard chord != played else { return }
        let fresh = played.isEmpty || Set(chord).isDisjoint(with: Set(played))
        played = chord
        if fresh { once = [] }
        rebuild(keepPosition: true)
    }

    mutating func reset() {
        i = 0; cycle = 0; walk = 0; bag = []; queue = []; rep = 0; last = []; strumUp = true
        rebuild(keepPosition: false)
    }

    /// Nombre de pas pour faire le tour complet de l'accord (export MIDI).
    var cycleLength: Int {
        let base: Int
        switch order {
        case .inversions: base = seq.count * max(1, sorted.count)
        case .chord: base = seq.count
        case .strum: base = seq.count * 2                  // vers le haut puis vers le bas
        default: base = max(seq.count, expanded.count)
        }
        return max(1, base * repeatCount)
    }

    /// Note(s) du pas, en avançant.
    mutating func next() -> [Int] {
        if !queue.isEmpty { return queue.removeFirst() }
        return produce()
    }

    /// Note(s) du pas suivant, sans avancer.
    mutating func peek() -> [Int] {
        if queue.isEmpty { queue.append(produce()) }
        return queue[0]
    }

    /// Pour le gratté : sens du prochain accord égrené (alterne à chaque fois).
    mutating func nextStrumDirection() -> Bool {
        defer { strumUp.toggle() }
        return strumUp
    }

    // MARK: -

    private var shifts: [Int] {
        switch octDir {
        case .up: return Array(0..<octaves)
        case .down: return Array((-(octaves - 1))...0)
        case .both: return Array((-(octaves - 1))...(octaves - 1))
        }
    }

    private mutating func rebuild(keepPosition: Bool) {
        queue = []
        rep = 0
        let base = sorted
        guard !base.isEmpty else { seq = []; expanded = []; return }
        expanded = shifts.flatMap { s in base.map { $0 + 12 * s } }.filter { (0...127).contains($0) }
        if expanded.isEmpty { expanded = base }
        let m = expanded.count
        let e = expanded
        func at(_ idx: [Int]) -> [[Int]] { idx.map { [e[$0]] } }
        switch order {
        case .up: seq = at(Array(0..<m))
        case .down: seq = at(Array((0..<m).reversed()))
        case .upDown: seq = at(Array(0..<m) + (m > 2 ? Array((1..<(m - 1)).reversed()) : []))
        case .upDownInc: seq = at(Array(0..<m) + Array((0..<m).reversed()))
        case .downUp: seq = at(Array((0..<m).reversed()) + (m > 2 ? Array(1..<(m - 1)) : []))
        case .downUpInc: seq = at(Array((0..<m).reversed()) + Array(0..<m))
        case .played:
            let p = Self.unique(played)
            seq = shifts.flatMap { s in p.map { [$0 + 12 * s] } }.filter { (0...127).contains($0[0]) }
        case .chord, .strum:
            seq = shifts.map { s in base.map { $0 + 12 * s } }.filter { $0.allSatisfy { (0...127).contains($0) } }
            if seq.isEmpty { seq = [base] }
        case .converge: seq = at(Self.converge(m))
        case .diverge: seq = at(Self.converge(m).reversed())
        case .convDiv:
            let c = Self.converge(m)
            seq = at(c + c.reversed().dropFirst())
        case .thumbUp: seq = at(m == 1 ? [0] : (1..<m).flatMap { [0, $0] })
        case .thumbUpDown:
            let up = m == 1 ? [0] : (1..<m).flatMap { [0, $0] }
            let down = m > 3 ? (2..<(m - 1)).reversed().flatMap { [0, $0] } : []
            seq = at(up + down)
        case .pinkyUp: seq = at(m == 1 ? [0] : (0..<(m - 1)).flatMap { [$0, m - 1] })
        case .pinkyUpDown:
            let up = m == 1 ? [0] : (0..<(m - 1)).flatMap { [$0, m - 1] }
            let down = m > 2 ? (1..<(m - 2)).reversed().flatMap { [$0, m - 1] } : []
            seq = at(up + down)
        case .stairs: seq = at(m < 3 ? Array(0..<m) : (0...(m - 3)).flatMap { [$0, $0 + 1, $0 + 2] })
        case .skip: seq = at(Array(stride(from: 0, to: m, by: 2)) + Array(stride(from: 1, to: m, by: 2)))
        case .octaveJump: seq = e.flatMap { n in n + 12 <= 127 ? [[n], [n + 12]] : [[n]] }
        case .inversions: seq = inversionCycle()
        case .random, .randomNoRepeat, .randomWalk: seq = at(Array(0..<m))
        case .randomOnce:
            if once.count != m { once = Array(0..<m).shuffled() }
            seq = at(once)
        }
        if keepPosition, !seq.isEmpty { i %= seq.count } else { i = 0 }
        walk = min(walk, max(0, m - 1))
        bag = bag.filter { $0 < m }
    }

    /// Un tour de renversement : l'accord monté, la basse passée à l'octave `cycle` fois.
    private func inversionCycle() -> [[Int]] {
        let base = sorted
        guard !base.isEmpty else { return [] }
        let k = cycle % base.count
        let inv = Array(base[k...]) + base[..<k].map { $0 + 12 }
        return shifts.flatMap { s in inv.map { [$0 + 12 * s] } }.filter { (0...127).contains($0[0]) }
    }

    private mutating func produce() -> [Int] {
        if rep > 0 && !last.isEmpty {
            rep -= 1
            return last
        }
        let item = produceBase()
        last = item
        rep = repeatCount - 1
        return item
    }

    private mutating func produceBase() -> [Int] {
        guard !expanded.isEmpty else { return [] }
        let m = expanded.count
        switch order {
        case .random:
            return [expanded[Int.random(in: 0..<m)]]
        case .randomNoRepeat:
            if bag.isEmpty {
                bag = Array(0..<m).shuffled()
                // pas deux fois la même note à la jointure de deux tirages
                if m > 1, let l = last.first, expanded[bag[0]] == l { bag.swapAt(0, m - 1) }
            }
            return [expanded[bag.removeFirst()]]
        case .randomWalk:
            if m > 1 {
                var w = walk + (Bool.random() ? 1 : -1)
                if w < 0 { w = 1 } else if w >= m { w = m - 2 }
                walk = w
            }
            return [expanded[walk]]
        default:
            guard !seq.isEmpty else { return [] }
            if i >= seq.count { i = 0 }
            let item = seq[i]
            i += 1
            if i >= seq.count {
                i = 0
                if order == .inversions { cycle += 1; seq = inversionCycle() }
            }
            return item
        }
    }

    private static func converge(_ m: Int) -> [Int] {
        var out: [Int] = [], l = 0, r = m - 1
        while l <= r {
            out.append(l)
            if l != r { out.append(r) }
            l += 1; r -= 1
        }
        return out
    }

    private static func unique(_ a: [Int]) -> [Int] {
        var seen = Set<Int>()
        return a.filter { seen.insert($0).inserted }
    }

    /// Mode Degrés : note de l'accord pour une ligne de la grille.
    static func degree(_ k: Int, chord: [Int]) -> Int? {
        let s = Array(Set(chord)).sorted()
        guard !s.isEmpty else { return nil }
        let n = s.count
        let idx = ((k % n) + n) % n
        let oct = Int(floor(Double(k) / Double(n)))
        return min(127, max(0, s[idx] + 12 * oct))
    }
}
