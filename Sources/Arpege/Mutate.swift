import Foundation

/// Muter et Euclide : deux façons de faire bouger un motif sans tout réécrire.
enum PatternTools {

    // MARK: - Muter

    /// Ce qu'une mutation a touché, pour le dire à l'écran.
    enum Change: String {
        case note = "note", accent = "accent", rest = "silence", hit = "pas",
             ratchet = "rafale", chance = "hasard", gate = "durée"
    }

    /// Fait varier un motif par petites touches : 1 à 3 pas changent (2 en général sur 16 pas).
    /// Les notes nouvelles viennent du motif lui-même (± octave, quarte, quinte),
    /// pour que la variante reste dans l'esprit de l'original.
    static func mutate<R: RandomNumberGenerator>(_ src: Pattern, using rng: inout R) -> (Pattern, [Change]) {
        var p = src
        let n = max(1, p.length)
        let count = min(n, 1 + (n >= 12 ? 1 : 0) + (Double.random(in: 0..<1, using: &rng) < 0.3 ? 1 : 0))
        var used = Set<Int>()
        var changes = [Change]()

        // Le vocabulaire du motif : ses notes, et leurs voisines consonantes.
        let notes = (0..<n).filter { p.steps[$0].on }.map { p.steps[$0].note }
        var palette = Set(notes.isEmpty ? [0] : notes)
        for x in palette { for d in [-12, -7, -5, 5, 7, 12] { palette.insert(x + d) } }
        let pal = palette.filter { Pattern.range.contains($0) }.sorted()

        for _ in 0..<count {
            guard let i = (0..<n).filter({ !used.contains($0) }).randomElement(using: &rng) else { break }
            used.insert(i)
            var s = p.steps[i]
            let r = Double.random(in: 0..<1, using: &rng)
            if !s.on {
                // Un silence peut se mettre à jouer.
                s.on = true
                s.note = pal.randomElement(using: &rng) ?? 0
                s.prob = 1; s.ratchet = 1; s.cond = .always
                changes.append(.hit)
            } else if r < 0.42 {
                // Une des quatre notes les plus proches : la variante ne saute pas trop loin.
                let near = pal.filter { $0 != s.note }.sorted { abs($0 - s.note) < abs($1 - s.note) }.prefix(4)
                if let x = near.randomElement(using: &rng) { s.note = x }
                changes.append(.note)
            } else if r < 0.60 {
                s.vel = s.vel >= 105 ? Int.random(in: 62...85, using: &rng) : Int.random(in: 112...124, using: &rng)
                changes.append(.accent)
            } else if r < 0.72 && i != 0 && notes.count > 2 {
                s.on = false
                changes.append(.rest)
            } else if r < 0.82 {
                s.ratchet = s.ratchet > 1 ? 1 : (Bool.random(using: &rng) ? 2 : 3)
                changes.append(.ratchet)
            } else if r < 0.91 {
                s.prob = s.prob < 1 ? 1 : (Bool.random(using: &rng) ? 0.5 : 0.75)
                changes.append(.chance)
            } else {
                s.gate = s.gate >= 0.6 ? 0.25 : 0.8
                changes.append(.gate)
            }
            // Une bande qui a sa propre longueur se modifie à sa place, sinon rien ne s'entendrait.
            for lane in LaneKind.allCases where p.lanes[lane] > 0 {
                let mine = s
                lane.copy(from: p.steps[i], to: &s)
                if mine != s { lane.copy(from: mine, to: &p.steps[i % p.lanes[lane]]) }
            }
            // La boucle a pu écrire dans p.steps[i] : on garde ses bandes, on pose le reste.
            for lane in LaneKind.allCases where p.lanes[lane] > 0 { lane.copy(from: p.steps[i], to: &s) }
            p.steps[i] = s
        }
        return (p, changes)
    }

    static func mutate(_ src: Pattern) -> (Pattern, [Change]) {
        var g = SystemRandomNumberGenerator()
        return mutate(src, using: &g)
    }

    // MARK: - Euclide

    /// Répartit `hits` coups aussi régulièrement que possible sur `steps` pas,
    /// puis tourne de `rotation` pas vers la droite. E(3,8) = x..x..x.
    static func euclid(hits: Int, steps: Int, rotation: Int = 0) -> [Bool] {
        let n = max(1, steps), k = max(0, min(n, hits))
        let base = (0..<n).map { (($0 * k) % n) < k }
        let r = ((rotation % n) + n) % n
        return (0..<n).map { base[(($0 - r) % n + n) % n] }
    }

    /// Comment remplir les coups du rythme euclidien.
    enum EuclidNotes: String, CaseIterable, Identifiable {
        case keep = "Mélodie", root = "Tonique", climb = "Montée"
        var id: String { rawValue }
        var help: String {
            switch self {
            case .keep: return "Les notes du motif, dans l'ordre, posées sur les coups"
            case .root: return "Tous les coups sur la touche jouée"
            case .climb: return "Les coups montent sur l'accord : 0 3 7 12"
            }
        }
    }

    /// Applique un rythme euclidien au motif `base` : longueur, coups, silences.
    /// En Tonique et Montée, le premier coup est accentué.
    static func applyEuclid(_ base: Pattern, hits: Int, steps: Int, rotation: Int,
                            notes mode: EuclidNotes) -> Pattern {
        var p = base
        let n = max(1, min(Pattern.maxSteps, steps))
        let mask = euclid(hits: hits, steps: n, rotation: rotation)
        let melody = (0..<base.length).filter { base.steps[$0].on }.map { base.steps[$0] }
        let climb = [0, 3, 7, 12]
        p.length = n
        var h = 0
        for i in 0..<Pattern.maxSteps {
            guard i < n, mask[i] else { p.steps[i].on = false; continue }
            var s: Step
            switch mode {
            case .keep:
                s = melody.isEmpty ? Step() : melody[h % melody.count]
            case .root:
                s = Step(note: 0, vel: 96, gate: 0.4)
            case .climb:
                s = Step(note: climb[h % climb.count], vel: 96, gate: 0.4)
            }
            s.on = true
            // Accent sur le premier coup du cycle : l'oreille y retrouve le « un ».
            if mode != .keep { s.vel = h == 0 ? 118 : 90 }
            p.steps[i] = s
            h += 1
        }
        return p
    }
}
