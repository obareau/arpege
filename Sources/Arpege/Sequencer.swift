import Darwin
import Foundation

/// Le cœur : un fil d'exécution à haute priorité qui égrène les pas au temps
/// machine (mach_absolute_time) et transpose chaque note selon la touche tenue.
final class Sequencer {
    struct Tick { let step: Int; let note: Int?; let root: Int; let octave: Int }

    private let lock = NSLock()
    private var pattern: Pattern
    private var s: Settings

    private var held: [Int] = []
    private(set) var root: Int
    private var playing = false
    private var gen = 0
    private var restart = false

    private var pos = 0, pingDir = 1, oct = 0, count = 0
    private var nextTime: UInt64 = 0
    private var offs: [(t: UInt64, note: Int, ch: Int)] = []

    let midi: MIDIIO
    let synth: Synth

    /// Rappels, toujours sur le fil principal.
    var onTick: ((Tick) -> Void)?
    var onState: ((_ playing: Bool, _ held: [Int], _ root: Int) -> Void)?

    private static let timebase: mach_timebase_info_data_t = {
        var t = mach_timebase_info_data_t(); mach_timebase_info(&t); return t
    }()
    private static func ticks(_ seconds: Double) -> UInt64 {
        UInt64(max(0, seconds) * 1e9 * Double(timebase.denom) / Double(timebase.numer))
    }

    init(pattern: Pattern, settings: Settings, midi: MIDIIO, synth: Synth) {
        self.pattern = pattern
        self.s = settings
        self.root = settings.refNote
        self.midi = midi
        self.synth = synth
    }

    // MARK: - Commandes (n'importe quel fil)

    func update(pattern: Pattern, settings: Settings) {
        lock.lock()
        let channelChanged = settings.outChannel != s.outChannel
        self.pattern = pattern
        self.s = settings
        lock.unlock()
        if channelChanged { flushNotes() }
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
        gen += 1
        playing = false
        lock.unlock()
        flushNotes()
        publishState()
    }

    func toggle() { isPlaying ? stop() : play() }

    func keyDown(_ n: Int) {
        lock.lock()
        held.removeAll { $0 == n }
        held.append(n)
        root = n
        if !playing {
            startLocked()
        } else if s.retrig {
            restart = true
            nextTime = mach_absolute_time()
        }
        lock.unlock()
        publishState()
    }

    func keyUp(_ n: Int) {
        lock.lock()
        held.removeAll { $0 == n }
        if let last = held.last { root = last }
        let shouldStop = held.isEmpty && s.mode == .gate && playing
        lock.unlock()
        if shouldStop { stop() } else { publishState() }
    }

    /// Lâche toutes les touches (bouton « libérer » en mode maintien).
    func releaseAll() {
        lock.lock(); held = []; lock.unlock()
        publishState()
    }

    /// Fait entendre une note isolée (édition de la grille à l'arrêt).
    func preview(offset: Int, velocity: Int) {
        lock.lock()
        let n = clampNote(root + offset)
        let ch = s.outChannel
        if playing { lock.unlock(); return }
        lock.unlock()
        noteOn(n, velocity, ch)
        DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + 0.18) { [weak self] in
            self?.noteOff(n, ch)
        }
    }

    // MARK: - Fil de lecture

    private func startLocked() {
        guard !playing else { return }
        playing = true
        restart = true
        gen += 1
        nextTime = mach_absolute_time()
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
            if now >= nextTime { fire(now) }
            var wake = min(nextTime, now + quantum)
            if let first = offs.map({ $0.t }).min() { wake = min(wake, first) }
            lock.unlock()
            mach_wait_until(wake)
        }
    }

    /// Appelé verrou tenu.
    private func fire(_ now: UInt64) {
        let len = max(1, pattern.length)
        if restart {
            restart = false
            pos = s.direction == .backward ? len - 1 : 0
            pingDir = 1; oct = 0; count = 0
            nextTime = now
        }
        if pos >= len { pos = pos % len }
        if oct >= s.octaves { oct = 0 }

        let base = 60.0 / max(20, s.bpm) * s.rate.beats
        let sw = s.swing * 0.33
        let dur = count % 2 == 0 ? base * (1 + sw) : base * (1 - sw)

        let idx = pos
        let step = pattern.steps[idx]
        var sounded: Int?
        if step.on {
            let n = clampNote(root + step.note + oct * 12)
            // Même hauteur encore tenue : on la coupe avant de la rejouer.
            if let i = offs.firstIndex(where: { $0.note == n }) {
                noteOff(n, offs[i].ch)
                offs.remove(at: i)
            }
            noteOn(n, step.vel, s.outChannel)
            let length = step.gate >= 0.99 ? dur * 1.02 : dur * step.gate
            offs.append((nextTime + Sequencer.ticks(length), n, s.outChannel))
            sounded = n
        }

        // Prochain pas, calé sur la grille (pas sur « maintenant ») pour ne pas dériver.
        nextTime += Sequencer.ticks(dur)
        if nextTime + Sequencer.ticks(0.25) < now { nextTime = now }   // rattrapage après un trou
        advance(len)
        count += 1

        let tick = Tick(step: idx, note: sounded, root: root, octave: oct)
        DispatchQueue.main.async { [weak self] in self?.onTick?(tick) }
    }

    private func advance(_ len: Int) {
        let octs = max(1, s.octaves)
        switch s.direction {
        case .forward:
            pos += 1
            if pos >= len { pos = 0; oct = (oct + 1) % octs }
        case .backward:
            pos -= 1
            if pos < 0 { pos = len - 1; oct = (oct + 1) % octs }
        case .pingpong:
            if len == 1 { oct = (oct + 1) % octs; return }
            pos += pingDir
            if pos >= len { pingDir = -1; pos = len - 2 }
            else if pos < 0 { pingDir = 1; pos = 1; oct = (oct + 1) % octs }
        case .random:
            pos = Int.random(in: 0..<len)
            if count % len == len - 1 { oct = Int.random(in: 0..<octs) }
        }
    }

    // MARK: - Notes

    private func clampNote(_ n: Int) -> Int { min(127, max(0, n)) }

    private func noteOn(_ n: Int, _ v: Int, _ ch: Int) {
        if s.synthOn { synth.noteOn(n, v) }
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
        let ch = s.outChannel
        lock.unlock()
        for o in pending { noteOff(o.note, o.ch) }
        midi.allNotesOff(channel: ch)
        synth.allOff()
    }

    private func publishState() {
        lock.lock()
        let p = playing, h = held, r = root
        lock.unlock()
        DispatchQueue.main.async { [weak self] in self?.onState?(p, h, r) }
    }
}
