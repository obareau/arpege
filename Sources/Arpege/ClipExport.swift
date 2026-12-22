import Foundation

/// Rendu hors temps réel d'un motif (ou de la chaîne) en notes, puis en
/// fichier MIDI standard (.mid, format 0, 480 tics par noire).
///
/// Reprend les règles du séquenceur : sens, octaves, swing, gamme, ratchets,
/// liaisons, glissandos, chaîne. La probabilité n'est pas tirée au sort :
/// tous les pas allumés sont écrits (on retouche ensuite dans le DAW).
/// Les bandes de longueurs différentes et les pas conditionnels sont rendus tels
/// quels : le clip dure le temps que tout retombe en place, 64 passages au plus.
enum ClipExport {
    static let ppq = 480

    struct Note { var start: Int; var length: Int; let pitch: Int; let vel: Int }

    struct Clip {
        let notes: [Note]
        let lengthTicks: Int
        let name: String
    }

    /// Un cycle complet : le motif une fois (toutes octaves), ou toute la chaîne.
    static func render(patterns: [Pattern], settings s: Settings, root: Int, chain: Bool, chord: [Int] = []) -> Clip {
        let useChain = chain && !s.chain.isEmpty
        let order = useChain ? s.chain.map { min(max(0, $0), patterns.count - 1) } : [min(s.current, patterns.count - 1)]
        let mask = Scales.scale(s.scale).mask
        let tonic = s.tonic < 0 ? root : s.tonic

        func noteFor(_ offset: Int) -> Int {
            let raw = root + offset
            let q = s.scale == Scales.chromaticID ? raw : Scales.quantize(raw, mask: mask, tonic: tonic)
            return min(127, max(0, q))
        }

        let stepTicks = Double(ppq) * s.rate.beats
        let sw = s.swing * 0.33
        var gen = SystemRandomNumberGenerator()

        // 1. Liste des pas joués dans l'ordre (motif, pas, octave)
        var seq: [(pat: Int, step: Int, oct: Int, loop: Bool)] = []
        for p in order {
            let len = max(1, patterns[p].length)
            var pos = s.direction == .backward ? len - 1 : 0, ping = 1, oct = 0, count = 0
            let octs = max(1, s.octaves)
            var guardCount = 0
            while guardCount < 4096 {
                guardCount += 1
                let at = (p, pos, oct)
                var end = false, wrap = false
                switch s.direction {
                case .forward:
                    pos += 1; if pos >= len { wrap = true; pos = 0; oct = (oct + 1) % octs; end = oct == 0 }
                case .backward:
                    pos -= 1; if pos < 0 { wrap = true; pos = len - 1; oct = (oct + 1) % octs; end = oct == 0 }
                case .pingpong:
                    if len == 1 { wrap = true; oct = (oct + 1) % octs; end = oct == 0 }
                    else {
                        pos += ping
                        if pos >= len { ping = -1; pos = max(0, len - 2) }
                        else if pos < 0 { wrap = true; ping = 1; pos = min(1, len - 1); oct = (oct + 1) % octs; end = oct == 0 }
                    }
                case .random:
                    pos = Int.random(in: 0..<len, using: &gen)
                    if count % len == len - 1 { wrap = true; oct = Int.random(in: 0..<octs, using: &gen); end = true }
                }
                seq.append((at.0, at.1, at.2, wrap))
                count += 1
                if end { break }
            }
        }

        // Aller-retour sans chaîne : le pas 1 est déjà joué au retour, en direct le
        // passage suivant enchaîne sur le pas 2. Les répétitions font pareil.
        let bounce = s.direction == .pingpong && !useChain && seq.count > 1 && patterns[order[0]].length > 1
        let again = bounce ? Array(seq.dropFirst()) : seq

        // Mode accord : on répète le motif jusqu'à faire le tour de l'accord (16 fois au plus).
        let chordMode = s.playMode == .chord
        var engine = ArpEngine()
        var passes = 1
        if chordMode {
            engine.configure(order: s.chordOrder, octaves: s.octaves, octDir: s.chordOctDir, repeatCount: s.chordRepeat)
            engine.set(chord: chord.isEmpty ? [root] : chord)
            if s.chordGrid != .degrees {
                let perPass = again.filter { patterns[$0.pat].steps[$0.step].on }.count
                if perPass > 0 {
                    let L = engine.cycleLength
                    passes = min(16, L / Cycle.gcd(L, perPass))
                }
            }
        }
        // Polymétrie et conditions : on répète jusqu'à ce que tout retombe en place.
        for p in Set(order) {
            let mine = again.filter { $0.pat == p }
            passes = Cycle.lcm(passes, Cycle.passes(patterns[p], played: mine.count, loops: mine.filter { $0.loop }.count))
        }
        passes = min(64, passes)
        if passes > 1 { seq += Array(repeating: again, count: passes - 1).flatMap { $0 } }
        func chordNotes(_ st: Step, _ octave: Int, peek: Bool) -> [Int] {
            let quant: (Int) -> Int = { n in
                guard s.scale != Scales.chromaticID, s.tonic >= 0 else { return min(127, max(0, n)) }
                return min(127, max(0, Scales.quantize(n, mask: mask, tonic: s.tonic)))
            }
            switch s.chordGrid {
            case .degrees:
                return ArpEngine.degree(st.note, chord: engine.played).map { [quant($0 + octave * 12)] } ?? []
            case .rhythm, .interval:
                let add = s.chordGrid == .interval ? st.note : 0
                return (peek ? engine.peek() : engine.next()).map { quant($0 + add) }
            }
        }

        // 2. Notes
        var notes: [Note] = []
        var t = 0.0
        var groove = GrooveCounters()
        var tied: Int?            // index dans notes de la note liée encore ouverte
        for (k, e) in seq.enumerated() {
            let dur = k % 2 == 0 ? stepTicks * (1 + sw) : stepTicks * (1 - sw)
            let step = patterns[e.pat].resolved(e.step, at: groove.played(e.pat))
            let allowed = step.cond.allows(loop: groove.loop(e.pat), fill: false)
            groove.step(e.pat, looped: e.loop)
            let start = Int(t.rounded())
            defer { t += dur }
            guard step.on else { tied = nil; continue }
            let group = chordMode ? chordNotes(step, e.oct, peek: false) : [noteFor(step.note + e.oct * 12)]
            // L'accord avance même sur un pas qui se tait, comme en direct.
            guard allowed, let n = group.first else { tied = nil; continue }
            let next = seq[(k + 1) % seq.count]
            let nextStep = patterns[next.pat].steps[next.step]
            let target = chordMode
                ? (nextStep.on ? chordNotes(nextStep, next.oct, peek: true).first ?? n : n)
                : noteFor(nextStep.note + next.oct * 12)
            let r = max(1, min(Step.maxRatchet, step.ratchet))

            func add(_ at: Double, _ len: Double, _ pitch: Int, _ vel: Int) {
                notes.append(Note(start: Int(at.rounded()), length: max(1, Int(len.rounded())), pitch: pitch, vel: vel))
            }

            if group.count > 1 {
                // Accord plaqué ou gratté
                let strum = s.chordOrder == .strum
                let up = strum ? engine.nextStrumDirection() : true
                let g = up ? group : group.reversed()
                let gap = strum ? min(Double(ppq) / 32, dur / Double(g.count * 3)) : 0
                let sub = dur / Double(r)
                let len = r > 1 ? sub * min(step.gate, 0.85) : (step.link == .tie ? dur : (step.gate >= 0.99 ? dur : dur * step.gate))
                for i in 0..<r {
                    for (j, m) in g.enumerated() {
                        add(t + sub * Double(i) + gap * Double(j), max(1, len - gap * Double(j)), m,
                            strum ? max(1, step.vel - j * 4) : step.vel)
                    }
                }
                tied = nil
                continue
            }

            if r > 1 {
                let sub = dur / Double(r)
                for i in 0..<r { add(t + sub * Double(i), sub * min(step.gate, 0.85), n, step.vel) }
                tied = nil
                continue
            }
            // Liaison même hauteur : on allonge la note précédente.
            if let i = tied, notes[i].pitch == n {
                let length: Double = step.link == .tie ? dur : (step.link == .glide ? dur * 0.9 : dur * step.gate)
                notes[i].length = start + Int(length.rounded()) - notes[i].start
                tied = step.link == .tie ? i : nil
                continue
            }
            switch step.link {
            case .tie:
                add(t, dur + 10, n, step.vel)            // léger chevauchement = legato
                tied = notes.count - 1
            case .glide:
                let run = glissando(from: n, to: target, mask: mask, tonic: tonic,
                                    chromatic: s.scale == Scales.chromaticID)
                let sub = dur / Double(run.count + 1)
                add(t, sub * 0.9, n, step.vel)
                for (i, m) in run.enumerated() {
                    add(t + sub * Double(i + 1), sub * 0.9, m, max(1, Int(Double(step.vel) * 0.85)))
                }
                tied = nil
            case .none:
                add(t, step.gate >= 0.99 ? dur : dur * step.gate, n, step.vel)
                tied = nil
            }
        }
        // Comme en direct : une note est coupée quand la même hauteur est rejouée
        // (deux notes identiques qui se chevauchent sont ambiguës dans un .mid).
        notes.sort { ($0.start, $0.pitch) < ($1.start, $1.pitch) }
        var lastOfPitch: [Int: Int] = [:]
        for i in notes.indices {
            if let j = lastOfPitch[notes[i].pitch], notes[j].start + notes[j].length > notes[i].start {
                notes[j].length = max(1, notes[i].start - notes[j].start)
            }
            lastOfPitch[notes[i].pitch] = i
        }
        let total = Int(t.rounded())
        let name = useChain
            ? "Arpège chaîne " + order.map { String(UnicodeScalar(65 + $0)!) }.joined()
            : "Arpège " + patterns[order[0]].name
        return Clip(notes: notes, lengthTicks: total, name: name)
    }

    static func glissando(from a: Int, to b: Int, mask: [Bool], tonic: Int, chromatic: Bool) -> [Int] {
        guard abs(b - a) > 1 else { return [] }
        let dir = b > a ? 1 : -1
        var run = [Int]()
        var m = a + dir
        while m != b {
            if chromatic || mask[((m - tonic) % 12 + 12) % 12] { run.append(m) }
            m += dir
        }
        if run.count > 16 { run = (0..<16).map { run[$0 * run.count / 16] } }
        return run.map { min(127, max(0, $0)) }
    }

    // MARK: - Fichier MIDI standard

    /// Le dénominateur d'une mesure MIDI est une puissance de deux : 15/6 s'écrit
    /// avec la puissance de deux la plus proche (15/8). Les notes ne changent pas.
    static func midiDenominator(_ d: Int) -> Int {
        // au plus proche en rapport (6 → 8, 3 → 4, 12 → 16)
        let e = Int(log2(Double(max(1, d))).rounded())
        return 1 << min(6, max(0, e))
    }

    static func midiFile(_ clip: Clip, bpm: Double, channel: Int, sigNum: Int = 4, sigDen: Int = 4) -> Data {
        var track = Data()
        func vlq(_ v: Int) {
            var v = max(0, v)
            var bytes = [UInt8(v & 0x7F)]
            v >>= 7
            while v > 0 { bytes.insert(UInt8(v & 0x7F) | 0x80, at: 0); v >>= 7 }
            track.append(contentsOf: bytes)
        }
        func meta(_ type: UInt8, _ payload: [UInt8]) {
            vlq(0); track.append(contentsOf: [0xFF, type]); vlq(payload.count); track.append(contentsOf: payload)
        }
        meta(0x03, Array(clip.name.utf8))                                   // nom de piste
        let mpq = Int((60_000_000 / max(20, bpm)).rounded())
        meta(0x51, [UInt8((mpq >> 16) & 0xFF), UInt8((mpq >> 8) & 0xFF), UInt8(mpq & 0xFF)])
        let den = midiDenominator(sigDen)
        let denPow = UInt8(den.trailingZeroBitCount)
        let clocks = UInt8(max(1, min(255, 96 / den * (sigDen >= 8 && sigNum % 3 == 0 && sigNum > 3 ? 3 : 1))))
        meta(0x58, [UInt8(max(1, min(255, sigNum))), denPow, clocks, 8])     // mesure

        // Événements : à tic égal, les fins de note passent avant les débuts.
        var events: [(tick: Int, order: Int, bytes: [UInt8])] = []
        let ch = UInt8((channel - 1) & 0x0F)
        for n in clip.notes {
            events.append((n.start, 1, [0x90 | ch, UInt8(n.pitch), UInt8(max(1, min(127, n.vel)))]))
            events.append((n.start + n.length, 0, [0x80 | ch, UInt8(n.pitch), 0]))
        }
        events.sort { ($0.tick, $0.order) < ($1.tick, $1.order) }
        var last = 0
        for e in events {
            vlq(e.tick - last); last = e.tick
            track.append(contentsOf: e.bytes)
        }
        vlq(max(0, clip.lengthTicks - last))                                // fin calée sur la longueur du clip
        track.append(contentsOf: [0xFF, 0x2F, 0x00])

        var file = Data("MThd".utf8)
        file.append(contentsOf: [0, 0, 0, 6, 0, 0, 0, 1, UInt8(ppq >> 8), UInt8(ppq & 0xFF)])
        file.append(Data("MTrk".utf8))
        let n = track.count
        file.append(contentsOf: [UInt8((n >> 24) & 0xFF), UInt8((n >> 16) & 0xFF), UInt8((n >> 8) & 0xFF), UInt8(n & 0xFF)])
        file.append(track)
        return file
    }

    /// Écrit le clip dans un fichier temporaire (pour le glisser-déposer).
    static func temporaryFile(_ clip: Clip, bpm: Double, channel: Int, sigNum: Int = 4, sigDen: Int = 4, keyName: String) -> URL? {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("Arpege-clips", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let safe = (clip.name + " " + keyName)
            .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
        let url = dir.appendingPathComponent(safe + ".mid")
        do { try midiFile(clip, bpm: bpm, channel: channel, sigNum: sigNum, sigDen: sigDen).write(to: url, options: .atomic); return url }
        catch { return nil }
    }
}
