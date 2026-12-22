import Darwin
import Foundation

/// Le cœur : un fil d'exécution à haute priorité qui égrène les pas au temps
/// machine (mach_absolute_time) et transpose chaque note selon la touche tenue.
///
/// Deux horloges :
/// - interne : le fil calcule l'heure de chaque pas à partir du tempo, et peut
///   envoyer l'horloge MIDI (24 impulsions par noire, start / stop) ;
/// - externe : chaque pas tombe sur une impulsion F8 reçue (6 impulsions par
///   double-croche…) ; start FA / continue FB / stop FC pilotent la lecture.
final class Sequencer {
    struct Tick { let step: Int; let note: Int?; let root: Int; let octave: Int; let pattern: Int; let chainPos: Int
        let played: Int; let loop: Int }

    private let lock = NSLock()
    private var patterns: [Pattern]
    private var active = 0                      // motif en cours de lecture
    private var chainPos = 0                    // place dans la chaîne
    private var pattern: Pattern { patterns[min(active, patterns.count - 1)] }
    private var tiedNote: Int?                  // note liée au pas précédent, encore tenue
    private var s: Settings { didSet { scaleMask = Scales.scale(s.scale).mask } }
    private var scaleMask: [Bool]

    private var held: [Int] = []
    private var chord: [Int] = []               // mode accord : l'accord en cours (ordre d'arrivée)
    private var engine = ArpEngine()
    private(set) var root: Int
    private var playing = false
    private var gen = 0
    private var restart = false

    private var pos = 0, pingDir = 1, oct = 0, count = 0
    private var wrapped = false                 // le dernier pas joué finissait un tour
    private var groove = GrooveCounters()
    private var fill = false                    // Fill tenu
    private var nextTime: UInt64 = 0
    private var offs: [(t: UInt64, note: Int, ch: Int)] = []
    /// Notes à venir à l'intérieur d'un pas (ratchets).
    private var ons: [(t: UInt64, note: Int, vel: Int, ch: Int, len: Double)] = []

    // Horloge externe
    private var tickCount = 0
    private var lastTick: UInt64 = 0
    private var tickPeriod: Double = 0          // secondes entre deux F8, lissé
    private var extRunning = false              // dernier message : start/continue (vrai) ou stop

    // Horloge envoyée (mode interne)
    private var clockNext: UInt64 = .max

    let midi: MIDIIO
    let synth: Synth
    /// Vélocité des notes envoyées, frappe par frappe.
    let meter = Meter(floor: 0, fall: 190)

    /// Rappels, toujours sur le fil principal.
    var onTick: ((Tick) -> Void)?
    var onState: ((_ playing: Bool, _ held: [Int], _ root: Int) -> Void)?
    /// Mode accord : l'accord égrené (même quand les touches sont lâchées en mode maintien).
    var onChord: (([Int]) -> Void)?
    /// Tempo de l'horloge externe (nil = rien reçu depuis un moment).
    var onExternalTempo: ((Double?) -> Void)?

    private static let timebase: mach_timebase_info_data_t = {
        var t = mach_timebase_info_data_t(); mach_timebase_info(&t); return t
    }()
    private static func ticks(_ seconds: Double) -> UInt64 {
        UInt64(max(0, seconds) * 1e9 * Double(timebase.denom) / Double(timebase.numer))
    }
    private static func seconds(_ ticks: UInt64) -> Double {
        Double(ticks) * Double(timebase.numer) / Double(timebase.denom) / 1e9
    }

    init(patterns: [Pattern], settings: Settings, midi: MIDIIO, synth: Synth) {
        self.patterns = patterns
        self.s = settings
        self.active = min(settings.current, patterns.count - 1)
        self.scaleMask = Scales.scale(settings.scale).mask
        self.root = settings.refNote
        self.midi = midi
        self.synth = synth
        configureEngine()
        startWatchdog()
    }

    private var external: Bool { s.clock == .external }
    private var sendingClock: Bool { s.clock == .internal && s.sendClock }

    /// Impulsions d'horloge (24 par noire) par pas.
    private var ticksPerStep: Int { max(1, Int((s.rate.beats * 24).rounded())) }

    /// Durée d'une noire : tempo réglé, ou mesuré sur l'horloge reçue.
    private var beatSeconds: Double {
        if external && tickPeriod > 0 { return tickPeriod * 24 }
        return 60.0 / max(20, s.bpm)
    }

    // MARK: - Commandes (n'importe quel fil)

    func update(patterns: [Pattern], settings: Settings) {
        lock.lock()
        let channelChanged = settings.outChannel != s.outChannel
        let clockChanged = settings.clock != s.clock || settings.sendClock != s.sendClock
        let modeChanged = settings.playMode != s.playMode
        self.patterns = patterns
        self.s = settings
        configureEngine()
        if modeChanged { chord = s.playMode == .chord ? held : []; engine.set(chord: chord) }
        // À l'arrêt, le motif choisi prend effet tout de suite ; en lecture,
        // à la fin du passage en cours (voir fire).
        if !playing { chainPos = 0; active = wantedPattern() }
        lock.unlock()
        if clockChanged { stop() } else if channelChanged { flushNotes() }
    }

    var isPlaying: Bool { lock.lock(); defer { lock.unlock() }; return playing }

    func play() {
        lock.lock()
        startLocked()
        lock.unlock()
        publishState()
    }

    func stop() {
        lock.lock()
        let wasSending = playing && sendingClock
        gen += 1
        playing = false
        clockNext = .max
        lock.unlock()
        if wasSending { midi.sendRealtime(0xFC) }
        flushNotes()
        publishState()
    }

    func toggle() { isPlaying ? stop() : play() }

    func keyDown(_ n: Int) {
        lock.lock()
        held.removeAll { $0 == n }
        let newChord = held.isEmpty
        held.append(n)
        root = n
        if chordMode {
            // Maintien : un accord tout neuf commence quand toutes les touches étaient lâchées.
            if s.mode == .gate { chord = held }
            else {
                if newChord { chord = [] }
                if !chord.contains(n) { chord.append(n) }
            }
            engine.set(chord: chord)
        }
        if !playing {
            startLocked()
        } else if s.retrig && (!chordMode || newChord) {
            restart = true
            // Horloge interne sans horloge envoyée : on repart tout de suite.
            // Sinon on attend le prochain pas pour rester calé sur l'horloge.
            if !external && !sendingClock { nextTime = mach_absolute_time() }
        }
        lock.unlock()
        publishState()
    }

    func keyUp(_ n: Int) {
        lock.lock()
        held.removeAll { $0 == n }
        if let last = held.last { root = last }
        if chordMode && s.mode == .gate { chord = held; engine.set(chord: chord) }
        let shouldStop = held.isEmpty && s.mode == .gate && playing
        lock.unlock()
        if shouldStop { stop() } else { publishState() }
    }

    /// Mode accord + maintien, à la souris : un clic ajoute la note à l'accord ou l'en retire.
    func toggleChordNote(_ n: Int) {
        lock.lock()
        if let i = chord.firstIndex(of: n) { chord.remove(at: i) } else { chord.append(n); root = n }
        engine.set(chord: chord)
        let stopNow = chord.isEmpty && playing
        if !chord.isEmpty && !playing { startLocked() }
        lock.unlock()
        if stopNow { stop() } else { publishState() }
    }

    /// Lâche toutes les touches (bouton « libérer » en mode maintien).
    func releaseAll() {
        lock.lock()
        held = []
        let stopNow = chordMode && playing
        if chordMode { chord = []; engine.set(chord: []) }
        lock.unlock()
        if stopNow { stop() } else { publishState() }
    }

    /// Fill : tant qu'il est tenu, le motif s'emballe (dès le pas suivant) sans perdre sa place.
    func setFill(_ on: Bool) {
        lock.lock(); fill = on; lock.unlock()
    }

    /// Fait entendre une note isolée (édition de la grille à l'arrêt).
    func preview(offset: Int, velocity: Int) {
        lock.lock()
        let n = noteFor(offset)
        let ch = s.outChannel
        if playing { lock.unlock(); return }
        lock.unlock()
        noteOn(n, velocity, ch)
        DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + 0.18) { [weak self] in
            self?.noteOff(n, ch)
        }
    }

    // MARK: - Horloge externe (fil CoreMIDI)

    func realtime(_ status: UInt8) {
        lock.lock()
        guard external else { lock.unlock(); return }
        let now = mach_absolute_time()
        var action: (() -> Void)?
        switch status {
        case 0xF8:
            if lastTick != 0 {
                let dt = Sequencer.seconds(now &- lastTick)
                if dt > 0.004 && dt < 0.5 {
                    tickPeriod = tickPeriod == 0 ? dt : tickPeriod * 0.85 + dt * 0.15
                }
            }
            lastTick = now
            if playing && tickCount % ticksPerStep == 0 {
                // Swing : le pas impair est retardé, le fil le jouera à l'heure dite.
                let sw = s.swing * 0.33
                if count % 2 == 1 && sw > 0 && !restart {
                    nextTime = now + Sequencer.ticks(sw * beatSeconds * s.rate.beats)
                } else {
                    fire(now)
                }
            }
            tickCount += 1
            if tickCount % 24 == 0 {
                let bpm = tickPeriod > 0 ? 60 / (tickPeriod * 24) : nil
                DispatchQueue.main.async { [weak self] in self?.onExternalTempo?(bpm) }
            }
        case 0xFA:                       // start : depuis le début
            tickCount = 0
            extRunning = true
            restart = true
            if !playing { startLocked() }
            action = { [weak self] in self?.publishState() }
        case 0xFB:                       // continue : là où on en était
            extRunning = true
            if !playing { startLocked(); restart = false }
            action = { [weak self] in self?.publishState() }
        case 0xFC:                       // stop
            extRunning = false
            action = { [weak self] in self?.stop() }
        default:
            break
        }
        lock.unlock()
        action?()
    }

    /// Prévient l'interface quand l'horloge externe se tait.
    private func startWatchdog() {
        let t = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        t.schedule(deadline: .now() + 1, repeating: 1)
        t.setEventHandler { [weak self] in
            guard let self else { return }
            self.lock.lock()
            let silent = self.external && self.lastTick != 0
                && Sequencer.seconds(mach_absolute_time() &- self.lastTick) > 1
            if silent { self.lastTick = 0; self.tickPeriod = 0 }
            self.lock.unlock()
            if silent { DispatchQueue.main.async { self.onExternalTempo?(nil) } }
        }
        t.resume()
        watchdog = t
    }
    private var watchdog: DispatchSourceTimer?

    // MARK: - Fil de lecture

    private func startLocked() {
        guard !playing else { return }
        playing = true
        restart = true
        gen += 1
        let now = mach_absolute_time()
        if external {
            nextTime = .max              // on attend la prochaine impulsion de pas
        } else {
            nextTime = now
            if s.sendClock {
                midi.sendRealtime(0xFA)
                clockNext = now
            }
        }
        let g = gen
        let t = Thread { [weak self] in self?.loop(g) }
        t.qualityOfService = .userInteractive
        t.name = "Arpège séquenceur"
        t.start()
    }

    private func loop(_ myGen: Int) {
        let quantum = Sequencer.ticks(0.003)
        while true {
            lock.lock()
            if gen != myGen { lock.unlock(); return }
            let now = mach_absolute_time()
            if !offs.isEmpty {
                let due = offs.filter { $0.t <= now }
                if !due.isEmpty {
                    offs.removeAll { $0.t <= now }
                    for o in due { noteOff(o.note, o.ch) }
                }
            }
            if !ons.isEmpty {
                let due = ons.filter { $0.t <= now }
                if !due.isEmpty {
                    ons.removeAll { $0.t <= now }
                    for o in due { strike(o.note, o.vel, o.ch, at: now, length: o.len) }
                }
            }
            if sendingClock {
                let period = Sequencer.ticks(60.0 / max(20, s.bpm) / 24)
                var sent = 0
                while clockNext <= now && sent < 4 {
                    midi.sendRealtime(0xF8)
                    clockNext += period
                    sent += 1
                }
                if clockNext + period * 8 < now { clockNext = now + period }   // rattrapage après un trou
            }
            if now >= nextTime { fire(now) }
            var wake = min(nextTime, now + quantum)
            if sendingClock { wake = min(wake, clockNext) }
            if let first = offs.map({ $0.t }).min() { wake = min(wake, first) }
            if let first = ons.map({ $0.t }).min() { wake = min(wake, first) }
            lock.unlock()
            mach_wait_until(wake)
        }
    }

    /// Appelé verrou tenu.
    private func fire(_ now: UInt64) {
        if restart {
            restart = false
            chainPos = 0
            active = wantedPattern()
            let l = max(1, pattern.length)
            pos = s.direction == .backward ? l - 1 : 0
            pingDir = 1; oct = 0; count = 0
            tiedNote = nil
            groove.reset()
            engine.reset()
            if !external { nextTime = now }
        }
        let len = max(1, pattern.length)
        if pos >= len { pos = pos % len }
        if oct >= s.octaves { oct = 0 }

        let base = beatSeconds * s.rate.beats
        let sw = s.swing * 0.33
        let dur = count % 2 == 0 ? base * (1 + sw) : base * (1 - sw)

        let idx = pos, playedPattern = active, playedChainPos = chainPos
        let played = groove.played(active), loop = groove.loop(active)
        var step = pattern.resolved(idx, at: played)
        var lift = 0                             // saut d'octave du Fill
        if fill && !pattern.hasFillSteps {
            let f = Fill.apply(step, at: played, dur: dur)
            step = f.step; lift = f.octave * 12
        }
        let stepOct = oct
        // Le pas peut se taire à ce passage : condition de tour, puis probabilité.
        let rolled = step.on && step.cond.allows(loop: loop, fill: fill)
            && (step.prob >= 1 || Double.random(in: 0..<1) < step.prob)
        // Mode accord : le pas allumé prend la note suivante de l'accord (même s'il se tait,
        // pour que le rythme et l'ordre restent alignés).
        var group: [Int] = []
        if chordMode {
            if step.on { group = chordNotes(step, octave: stepOct, peek: false) }
        } else {
            group = [noteFor(step.note + stepOct * 12)]
        }
        if lift > 0 { group = group.map { $0 + lift <= 127 ? $0 + lift : $0 } }
        let sounds = rolled && !group.isEmpty
        let n = group.first ?? 0

        // On avance d'abord : le lien a besoin de connaître le pas suivant
        // (qui peut appartenir au motif suivant de la chaîne).
        let ended = advance(len)
        groove.step(playedPattern, looped: wrapped)
        if ended { nextPattern() }
        let nextStep = pattern.steps[min(pos, pattern.length - 1)]
        let target: Int? = chordMode
            ? (nextStep.on ? chordNotes(nextStep, octave: oct, peek: true).first : nil)
            : noteFor(nextStep.note + oct * 12)

        var sounded: Int?
        if sounds {
            let r = max(1, min(Step.maxRatchet, step.ratchet))
            let ch = s.outChannel
            if group.count > 1 {
                playGroup(group, step: step, dur: dur, ratchets: r, ch: ch, at: now)
            } else if r > 1 {
                // Ratchet : r frappes régulières dans le pas, chacune bien détachée.
                let sub = dur / Double(r)
                let length = sub * min(step.gate, 0.85)
                strike(n, step.vel, ch, at: now, length: length)
                for i in 1..<r {
                    ons.append((now + Sequencer.ticks(sub * Double(i)), n, step.vel, ch, length))
                }
            } else {
                switch step.link {
                case .tie:
                    // Tient jusqu'au pas suivant (léger chevauchement = legato).
                    play(n, step.vel, ch, at: now, length: dur + 0.012)
                case .glide:
                    let run = target.map { glissando(from: n, to: $0) } ?? []
                    if run.isEmpty {
                        play(n, step.vel, ch, at: now, length: dur * max(step.gate, 0.5))
                    } else {
                        let sub = dur / Double(run.count + 1)
                        play(n, step.vel, ch, at: now, length: sub * 0.9)
                        let v = max(1, Int(Double(step.vel) * 0.85))
                        for (i, m) in run.enumerated() {
                            ons.append((now + Sequencer.ticks(sub * Double(i + 1)), m, v, ch, sub * 0.9))
                        }
                    }
                case .none:
                    play(n, step.vel, ch, at: now, length: step.gate >= 0.99 ? dur * 1.02 : dur * step.gate)
                }
            }
            sounded = n
        }
        tiedNote = sounds && group.count == 1 && step.link == .tie && step.ratchet <= 1 ? n : nil

        if external {
            nextTime = .max              // le prochain pas viendra de l'horloge
        } else {
            // Prochain pas, calé sur la grille (pas sur « maintenant ») pour ne pas dériver.
            nextTime += Sequencer.ticks(dur)
            if nextTime + Sequencer.ticks(0.25) < now { nextTime = now }   // rattrapage après un trou
        }
        count += 1

        let tick = Tick(step: idx, note: sounded, root: root, octave: stepOct,
                        pattern: playedPattern, chainPos: playedChainPos,
                        played: played, loop: loop)
        DispatchQueue.main.async { [weak self] in self?.onTick?(tick) }
    }

    // MARK: - Mode accord

    private var chordMode: Bool { s.playMode == .chord }

    private func configureEngine() {
        engine.configure(order: s.chordOrder, octaves: s.octaves, octDir: s.chordOctDir, repeatCount: s.chordRepeat)
    }

    /// Note(s) d'un pas en mode accord (verrou tenu).
    private func chordNotes(_ step: Step, octave: Int, peek: Bool) -> [Int] {
        if engine.isEmpty { engine.set(chord: [root]) }      // lecture sans accord : la touche neutre
        let quant: (Int) -> Int = { n in
            // Avec une tonique fixe, l'accord est ramené dans la gamme ;
            // « suit la touche » laisse l'accord tel qu'il est joué.
            guard self.s.scale != Scales.chromaticID, self.s.tonic >= 0 else { return self.clampNote(n) }
            return self.clampNote(Scales.quantize(n, mask: self.scaleMask, tonic: self.s.tonic))
        }
        switch s.chordGrid {
        case .degrees:
            guard let d = ArpEngine.degree(step.note, chord: engine.played) else { return [] }
            return [quant(d + octave * 12)]
        case .rhythm, .interval:
            let add = s.chordGrid == .interval ? step.note : 0
            let raw = peek ? engine.peek() : engine.next()
            return raw.map { quant($0 + add) }
        }
    }

    /// Plusieurs notes dans le pas : accord plaqué, ou gratté (égrené très vite).
    private func playGroup(_ group: [Int], step: Step, dur: Double, ratchets r: Int, ch: Int, at now: UInt64) {
        let strum = s.chordOrder == .strum
        let up = strum ? engine.nextStrumDirection() : true
        let notes = up ? group : group.reversed()
        let gap = strum ? min(0.03, dur / Double(notes.count * 3)) : 0
        let sub = dur / Double(r)
        let length = r > 1 ? sub * min(step.gate, 0.85)
            : (step.link == .tie ? dur + 0.012 : (step.gate >= 0.99 ? dur * 1.02 : dur * step.gate))
        for k in 0..<r {
            for (j, m) in notes.enumerated() {
                let off = sub * Double(k) + gap * Double(j)
                if off == 0 { strike(m, step.vel, ch, at: now, length: length) }
                else {
                    let v = strum ? max(1, step.vel - j * 4) : step.vel
                    ons.append((now + Sequencer.ticks(off), m, v, ch, max(0.01, length - gap * Double(j))))
                }
            }
        }
    }

    /// Joue la note, sauf si elle prolonge la même note liée au pas précédent.
    private func play(_ n: Int, _ vel: Int, _ ch: Int, at now: UInt64, length: Double) {
        if let t = tiedNote, t == n, let i = offs.firstIndex(where: { $0.note == n }) {
            offs[i].t = now + Sequencer.ticks(max(0.005, length))
        } else {
            strike(n, vel, ch, at: now, length: length)
        }
    }

    /// Notes de passage d'un glissando, sans les extrémités : celles de la
    /// gamme choisie, ou tous les demi-tons sans gamme (16 au plus).
    private func glissando(from a: Int, to b: Int) -> [Int] {
        guard abs(b - a) > 1 else { return [] }
        let dir = b > a ? 1 : -1
        let tonic = s.tonic < 0 ? root : s.tonic
        let chromatic = s.scale == Scales.chromaticID
        var run = [Int]()
        var m = a + dir
        while m != b {
            if chromatic || scaleMask[((m - tonic) % 12 + 12) % 12] { run.append(m) }
            m += dir
        }
        if run.count > 16 {
            run = (0..<16).map { run[$0 * run.count / 16] }
        }
        return run.map(clampNote)
    }

    /// Avance d'un pas ; vrai à la fin d'un passage complet (toutes octaves jouées).
    private func advance(_ len: Int) -> Bool {
        let octs = max(1, s.octaves)
        wrapped = false
        switch s.direction {
        case .forward:
            pos += 1
            if pos >= len { wrapped = true; pos = 0; oct = (oct + 1) % octs; return oct == 0 }
        case .backward:
            pos -= 1
            if pos < 0 { wrapped = true; pos = len - 1; oct = (oct + 1) % octs; return oct == 0 }
        case .pingpong:
            if len == 1 { wrapped = true; oct = (oct + 1) % octs; return oct == 0 }
            pos += pingDir
            if pos >= len { pingDir = -1; pos = max(0, len - 2) }
            else if pos < 0 { wrapped = true; pingDir = 1; pos = min(1, len - 1); oct = (oct + 1) % octs; return oct == 0 }
        case .random:
            pos = Int.random(in: 0..<len)
            if count % len == len - 1 { wrapped = true; oct = Int.random(in: 0..<octs); return true }
        }
        return false
    }

    // MARK: - Chaîne

    private var chainActive: Bool { s.chainOn && !s.chain.isEmpty }

    /// Motif voulu maintenant : celui de la chaîne, ou celui choisi.
    private func wantedPattern() -> Int {
        let i = chainActive ? s.chain[chainPos % s.chain.count] : s.current
        return min(max(0, i), patterns.count - 1)
    }

    /// Fin d'un passage complet : motif suivant de la chaîne, ou motif mis en attente.
    private func nextPattern() {
        if chainActive { chainPos = (chainPos + 1) % s.chain.count }
        let next = wantedPattern()
        guard next != active || chainActive else { return }
        if !chainActive { groove.reset(next) }   // motif choisi à la main : il part de son premier tour
        active = next
        let len = max(1, pattern.length)
        pos = s.direction == .backward ? len - 1 : 0
        pingDir = 1; oct = 0
    }

    // MARK: - Notes

    private func clampNote(_ n: Int) -> Int { min(127, max(0, n)) }

    /// Joue une note et programme sa fin (verrou tenu).
    private func strike(_ n: Int, _ vel: Int, _ ch: Int, at t: UInt64, length: Double) {
        // Même hauteur encore tenue : on la coupe avant de la rejouer.
        if let i = offs.firstIndex(where: { $0.note == n }) {
            noteOff(n, offs[i].ch)
            offs.remove(at: i)
        }
        noteOn(n, vel, ch)
        offs.append((t + Sequencer.ticks(max(0.005, length)), n, ch))
    }

    /// Note jouée pour un décalage donné : transposée, puis ramenée dans la gamme.
    private func noteFor(_ offset: Int) -> Int {
        let raw = root + offset
        guard s.scale != Scales.chromaticID else { return clampNote(raw) }
        let tonic = s.tonic < 0 ? root : s.tonic
        return clampNote(Scales.quantize(raw, mask: scaleMask, tonic: tonic))
    }

    private func noteOn(_ n: Int, _ v: Int, _ ch: Int) {
        if s.synthOn { synth.noteOn(n, v) }
        meter.hit(Double(v))
        midi.send(0x90 | UInt8((ch - 1) & 0x0F), UInt8(n), UInt8(max(1, min(127, v))))
    }

    private func noteOff(_ n: Int, _ ch: Int) {
        synth.noteOff(n)
        midi.send(0x80 | UInt8((ch - 1) & 0x0F), UInt8(n), 0)
    }

    private func flushNotes() {
        lock.lock()
        let pending = offs
        offs = []
        ons = []
        tiedNote = nil
        let ch = s.outChannel
        lock.unlock()
        for o in pending { noteOff(o.note, o.ch) }
        midi.allNotesOff(channel: ch)
        synth.allOff()
    }

    private func publishState() {
        lock.lock()
        let p = playing, h = held, r = root, c = chordMode ? chord : []
        lock.unlock()
        DispatchQueue.main.async { [weak self] in
            self?.onState?(p, h, r)
            self?.onChord?(c)
        }
    }
}
