import AppKit
import Combine
import UniformTypeIdentifiers
import SwiftUI

/// État vivant, rafraîchi à chaque pas : séparé du Store pour que la lecture
/// ne redessine que la grille et le clavier.
final class Live: ObservableObject {
    @Published var step = -1
    @Published var sounding: Int?
    @Published var root = 60
    @Published var octave = 0
    @Published var playing = false
    @Published var held: [Int] = []
    @Published var chord: [Int] = []          // mode accord : l'accord égrené
    @Published var extBpm: Double?        // tempo de l'horloge MIDI reçue
    @Published var pattern = 0            // motif en cours de lecture
    @Published var chainPos = 0           // place dans la chaîne
    @Published var played = 0             // pas joués par ce motif (place des bandes)
    @Published var loop = 0               // tours complets de ce motif
    @Published var fill = false           // Fill tenu
}

final class Store: ObservableObject {
    @Published var patterns: [Pattern] { didSet { changed() } }
    @Published var settings: Settings { didSet { changed(old: oldValue) } }
    @Published var sources: [String] = []
    @Published var destinations: [String] = []
    @Published var kbOctave = 3            // clavier de l'ordi : Do 3 sur la touche Q
    @Published var clipboard: Pattern?
    @Published var userPresets: [UserPreset] = UserLibrary.load() {
        didSet { UserLibrary.save(userPresets) }
    }

    let live = Live()
    let midi = MIDIIO()
    let synth = Synth()
    let seq: Sequencer

    private var saveWork: DispatchWorkItem?
    private var keyMonitor: Any?
    private var kbDown: [UInt16: Int] = [:]

    init() {
        let saved = Storage.load()
        var pats = saved?.patterns ?? Presets.patterns
        while pats.count < Presets.patterns.count { pats.append(Presets.patterns[pats.count]) }
        let set = saved?.settings ?? Settings()
        patterns = pats
        settings = set
        seq = Sequencer(patterns: pats, settings: set, midi: midi, synth: synth)
        live.root = set.refNote

        seq.onTick = { [weak self, weak live] t in
            guard let live else { return }
            live.pattern = t.pattern
            live.chainPos = t.chainPos
            // En chaîne, l'éditeur suit le motif qui joue.
            if let self, self.settings.chainOn, !self.settings.chain.isEmpty, self.settings.current != t.pattern {
                self.settings.current = t.pattern
            }
            live.step = t.step
            live.played = t.played
            live.loop = t.loop
            live.sounding = t.note
            live.root = t.root
            live.octave = t.octave
        }
        seq.onState = { [weak live] playing, held, root in
            guard let live else { return }
            live.playing = playing
            live.held = held
            live.root = root
            if !playing { live.step = -1; live.sounding = nil; live.played = 0; live.loop = 0 }
        }
        seq.onChord = { [weak live] c in live?.chord = c }
        midi.onMessage = { [weak self] status, d1, d2 in self?.midiIn(status, d1, d2) }
        midi.onRealtime = { [weak self] st in self?.seq.realtime(st) }
        seq.onExternalTempo = { [weak live] bpm in live?.extBpm = bpm }
        midi.onSetupChanged = { [weak self] in self?.refreshPorts() }

        synth.setProgram(set.program)
        synth.setVolume(set.volume)
        synth.setReverb(set.reverb)
        refreshPorts()
        installKeyboard()
        // Fenêtre quittée touche enfoncée : le relâchement n'arriverait jamais.
        NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) {
            [weak self] _ in self?.setFill(false)
        }
    }

    // MARK: - Gamme (pour l'affichage ; le séquenceur a sa propre copie)

    var scaleOn: Bool { settings.scale != Scales.chromaticID }

    func tonic(for root: Int) -> Int { settings.tonic < 0 ? root : settings.tonic }

    func inScale(_ n: Int, root: Int) -> Bool {
        guard scaleOn else { return true }
        let mask = Scales.scale(settings.scale).mask
        return mask[((n - tonic(for: root)) % 12 + 12) % 12]
    }

    /// La note qui sonnera vraiment pour cette note écrite.
    func quantized(_ n: Int, root: Int) -> Int {
        guard scaleOn else { return n }
        return Scales.quantize(n, mask: Scales.scale(settings.scale).mask, tonic: tonic(for: root))
    }

    var current: Pattern {
        get { patterns[settings.current] }
        set { patterns[settings.current] = newValue }
    }

    // MARK: - Changements

    private func changed(old: Settings? = nil) {
        seq.update(patterns: patterns, settings: settings)
        if let old {
            if old.program != settings.program { synth.setProgram(settings.program) }
            if old.volume != settings.volume { synth.setVolume(settings.volume) }
            if old.reverb != settings.reverb { synth.setReverb(settings.reverb) }
            if old.midiIn != settings.midiIn { midi.listen(to: settings.midiIn) }
            if old.midiOut != settings.midiOut { midi.sendTo(settings.midiOut) }
            if old.synthOn && !settings.synthOn { synth.allOff() }
        }
        saveWork?.cancel()
        let w = DispatchWorkItem { [weak self] in
            guard let self else { return }
            Storage.save(SavedState(settings: self.settings, patterns: self.patterns))
        }
        saveWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: w)
    }

    func saveNow() {
        saveWork?.cancel()
        Storage.save(SavedState(settings: settings, patterns: patterns))
    }

    func refreshPorts() {
        sources = MIDIIO.sources().map(\.name)
        destinations = MIDIIO.destinations().map(\.name)
        midi.listen(to: settings.midiIn)
        midi.sendTo(settings.midiOut)
    }

    // MARK: - Entrée MIDI

    private func midiIn(_ status: UInt8, _ d1: UInt8, _ d2: UInt8) {
        let kind = status & 0xF0, ch = Int(status & 0x0F) + 1
        let want = settings.inChannel
        if want != 0 && want != ch { return }
        if kind == 0x90 && d2 > 0 { seq.keyDown(Int(d1)) }
        else if kind == 0x80 || (kind == 0x90 && d2 == 0) { seq.keyUp(Int(d1)) }
    }

    // MARK: - Clavier de l'ordinateur (positions physiques, AZERTY ou QWERTY)

    /// Rangée du milieu = touches blanches, rangée du haut = noires.
    /// En AZERTY : Q S D F G H J K L M  /  Z E  T Y U  O P   — W / X = octave.
    private static let keyMap: [UInt16: Int] = [
        0: 0, 13: 1, 1: 2, 14: 3, 2: 4, 3: 5, 17: 6, 5: 7, 16: 8, 4: 9, 32: 10, 38: 11,
        40: 12, 31: 13, 37: 14, 35: 15, 41: 16,
    ]

    /// Rangée des chiffres 1 … 8 = motifs A … H.
    private static let patternKeys: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28]

    private func installKeyboard() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] e in
            guard let self else { return e }
            if e.type == .keyUp && e.keyCode == 9 { self.setFill(false) }     // même parti dans un champ
            if NSApp.keyWindow?.firstResponder is NSText {                // on tape dans un champ
                if e.type == .keyDown && e.keyCode == 53 { Focus.clear(); return nil }   // Échap
                return e
            }
            if e.modifierFlags.contains(.command) { return e }
            return self.handleKey(e) ? nil : e
        }
    }

    private func handleKey(_ e: NSEvent) -> Bool {
        let down = e.type == .keyDown
        switch e.keyCode {
        case 49:  // espace
            if down && !e.isARepeat { seq.toggle() }
            return true
        case 6:   // W (AZERTY) / Z (QWERTY)
            if down { kbOctave = max(0, kbOctave - 1) }
            return true
        case 7:   // X
            if down { kbOctave = min(7, kbOctave + 1) }
            return true
        case 9:   // V
            if down && !e.isARepeat { setFill(true) }
            return true
        default:
            break
        }
        if let i = Store.patternKeys.firstIndex(of: e.keyCode) {
            if down && i < patterns.count { settings.current = i }
            return true
        }
        guard let off = Store.keyMap[e.keyCode] else { return false }
        if down {
            if e.isARepeat { return true }
            let n = 12 * (kbOctave + 2) + off
            kbDown[e.keyCode] = n
            seq.keyDown(n)
        } else if let n = kbDown.removeValue(forKey: e.keyCode) {
            seq.keyUp(n)
        }
        return true
    }

    // MARK: - Fill

    func setFill(_ on: Bool) {
        guard live.fill != on else { return }
        live.fill = on
        seq.setFill(on)
    }

    // MARK: - Édition du motif

    /// Longueur d'une bande ; celle du motif (ou 0) la raccroche au motif.
    func setLane(_ k: LaneKind, _ n: Int) {
        let v = min(Pattern.maxSteps, max(0, n))
        current.lanes[k] = v == current.length ? 0 : v
    }

    func setStep(_ i: Int, _ f: (inout Step) -> Void) {
        var p = current
        f(&p.steps[i])
        current = p
    }

    func setLength(_ n: Int) {
        current.length = min(32, max(1, n))
    }

    func clear() {
        var p = current
        for i in p.steps.indices { p.steps[i] = Step(on: false) }
        p.steps[0].on = true
        p.lanes = LaneLengths()
        current = p
    }

    func randomize() {
        let scale = [-12, -9, -7, -5, -2, 0, 0, 3, 5, 7, 7, 10, 12]  // pentatonique mineure
        var p = current
        for i in 0..<p.length {
            p.steps[i].on = i == 0 || Double.random(in: 0...1) < 0.8
            p.steps[i].note = scale.randomElement()!
            p.steps[i].vel = i % 4 == 0 ? 118 : Int.random(in: 60...105)
            p.steps[i].gate = [0.25, 0.4, 0.5, 0.7].randomElement()!
            p.steps[i].prob = i == 0 || Double.random(in: 0...1) < 0.75 ? 1 : [0.5, 0.75].randomElement()!
            p.steps[i].ratchet = Double.random(in: 0...1) < 0.12 ? [2, 3].randomElement()! : 1
        }
        current = p
    }

    // MARK: - Muter

    /// Les mutations successives, pour revenir en arrière pas à pas.
    @Published var mutHistory: [(slot: Int, before: Pattern, after: Pattern)] = []
    @Published var lastMutation: String?

    /// On ne peut défaire que si le motif n'a pas été retouché depuis la mutation.
    var canUndoMutation: Bool {
        guard let t = mutHistory.last else { return false }
        return t.slot == settings.current && t.after == current
    }

    func mutate() {
        if !canUndoMutation { mutHistory.removeAll { $0.slot == settings.current } }
        let before = current
        let (m, changes) = PatternTools.mutate(before)
        mutHistory.append((settings.current, before, m))
        if mutHistory.count > 64 { mutHistory.removeFirst() }
        current = m
        var seen = [String]()
        for c in changes where !seen.contains(c.rawValue) { seen.append(c.rawValue) }
        lastMutation = seen.joined(separator: " · ")
    }

    func undoMutation() {
        guard canUndoMutation, let t = mutHistory.popLast() else { return }
        current = t.before
        lastMutation = canUndoMutation ? "retour" : nil
    }

    func shift(_ d: Int) {
        var p = current
        let n = p.length
        let head = Array(p.steps[0..<n])
        for i in 0..<n {
            p.steps[i] = head[((i - d) % n + n) % n]
            // Une bande qui tourne de son côté reste où elle est.
            for lane in LaneKind.allCases where p.lanes[lane] > 0 { lane.copy(from: head[i], to: &p.steps[i]) }
        }
        current = p
    }

    func transpose(_ d: Int) {
        var p = current
        for i in p.steps.indices {
            p.steps[i].note = min(Pattern.range.upperBound, max(Pattern.range.lowerBound, p.steps[i].note + d))
        }
        current = p
    }

    func copy() { clipboard = current }

    func paste() {
        guard var c = clipboard else { return }
        c.name = current.name
        current = c
    }

    // MARK: - Export MIDI

    /// La chaîne si elle est active, sinon le motif affiché ; dans la tonalité
    /// de la touche jouée en dernier.
    func makeClip() -> ClipExport.Clip {
        ClipExport.render(patterns: patterns, settings: settings, root: live.root,
                          chain: settings.chainOn && !settings.chain.isEmpty, chord: live.chord)
    }

    func clipFile() -> URL? {
        ClipExport.temporaryFile(makeClip(), bpm: live.extBpm ?? settings.bpm,
                                 channel: settings.outChannel,
                                 sigNum: settings.sigNum, sigDen: settings.sigDen, keyName: NoteName.name(live.root))
    }

    func exportMIDI() {
        let clip = makeClip()
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.midi]
        panel.nameFieldStringValue = clip.name + " " + NoteName.name(live.root) + ".mid"
        panel.title = "Exporter en fichier MIDI"
        panel.message = "Un cycle complet, dans la tonalité de la touche jouée (\(NoteName.name(live.root)))."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try? ClipExport.midiFile(clip, bpm: live.extBpm ?? settings.bpm, channel: settings.outChannel,
                                 sigNum: settings.sigNum, sigDen: settings.sigDen)
            .write(to: url, options: .atomic)
    }

    // MARK: - Chaîne

    func chainAppend(_ i: Int) {
        guard settings.chain.count < 32 else { return }
        settings.chain.append(i)
    }

    func chainRemove(at k: Int) {
        guard settings.chain.indices.contains(k) else { return }
        settings.chain.remove(at: k)
        if settings.chain.isEmpty { settings.chainOn = false }
    }

    // MARK: - Bibliothèque

    /// Dernier chargement, pour pouvoir l'annuler.
    @Published var libUndo: (pattern: Pattern, settings: Settings, slot: Int)?
    @Published var libLoaded: String?

    func load(_ p: LibraryPreset) {
        if libUndo == nil || libUndo?.slot != settings.current {
            libUndo = (current, settings, settings.current)
        }
        current = Library.pattern(p)
        libLoaded = p.id
        guard settings.libStyle, p.style != "Classiques", p.hasSettings else { return }
        var s = settings
        s.rate = p.rate
        s.direction = p.direction
        s.octaves = p.octaves
        s.swing = p.swing
        s.program = p.program
        if s.clock == .internal { s.bpm = p.bpm }
        settings = s
    }

    // MARK: - Motifs perso

    /// Styles perso, dans l'ordre alphabétique.
    var userStyles: [String] {
        Array(Set(userPresets.map(\.style))).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    @discardableResult
    func saveUserPreset(name: String, style: String, about: String, withSettings: Bool) -> UserPreset {
        let p = UserPreset(name: clean(name, current.name), style: clean(style, UserPreset.defaultStyle),
                           about: about.trimmingCharacters(in: .whitespacesAndNewlines),
                           pattern: current, settings: settings, withSettings: withSettings)
        userPresets.append(p)
        libLoaded = p.asLibrary.id
        return p
    }

    func editUserPreset(_ id: UUID, name: String, style: String, about: String, withSettings: Bool) {
        guard let i = userPresets.firstIndex(where: { $0.id == id }) else { return }
        userPresets[i].name = clean(name, userPresets[i].name)
        userPresets[i].pattern.name = userPresets[i].name
        userPresets[i].style = clean(style, userPresets[i].style)
        userPresets[i].about = about.trimmingCharacters(in: .whitespacesAndNewlines)
        userPresets[i].withSettings = withSettings
    }

    /// Remplace les notes (et les réglages) d'un motif perso par le motif affiché.
    func overwriteUserPreset(_ id: UUID) {
        guard let i = userPresets.firstIndex(where: { $0.id == id }) else { return }
        let old = userPresets[i]
        var p = UserPreset(name: old.name, style: old.style, about: old.about,
                           pattern: current, settings: settings, withSettings: old.withSettings)
        p.id = old.id
        p.created = old.created
        userPresets[i] = p
    }

    func deleteUserPreset(_ id: UUID) {
        userPresets.removeAll { $0.id == id }
    }

    func renameUserStyle(_ old: String, to new: String) {
        let n = clean(new, old)
        for i in userPresets.indices where userPresets[i].style == old { userPresets[i].style = n }
    }

    private func clean(_ s: String, _ fallback: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? fallback : String(t.prefix(60))
    }

    /// Exporte un style perso (ou tous) dans un fichier à partager.
    func exportUserPresets(style: String?) {
        let list = style.map { s in userPresets.filter { $0.style == s } } ?? userPresets
        guard !list.isEmpty, let data = UserLibrary.encode(list) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Arpège – " + (style ?? "motifs perso") + ".json"
        panel.title = "Exporter des motifs perso"
        panel.message = "\(list.count) motif\(list.count > 1 ? "s" : "") · le fichier s'ouvre dans Arpège avec « Importer »"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try? data.write(to: url, options: .atomic)
    }

    /// Importe des motifs depuis un fichier exporté (le sien ou celui de quelqu'un d'autre).
    /// Renvoie un message pour l'interface.
    func importUserPresets() -> String? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = true
        panel.title = "Importer des motifs perso"
        guard panel.runModal() == .OK else { return nil }
        var incoming: [UserPreset] = []
        var bad = 0
        for url in panel.urls {
            if let data = try? Data(contentsOf: url), let list = UserLibrary.decode(data) { incoming += list }
            else { bad += 1 }
        }
        let r = UserLibrary.merge(incoming, into: userPresets)
        userPresets = r.all
        var msg = r.added == 0 ? "Aucun nouveau motif" : "\(r.added) motif\(r.added > 1 ? "s" : "") importé\(r.added > 1 ? "s" : "")"
        if bad > 0 { msg += " · \(bad) fichier\(bad > 1 ? "s" : "") illisible\(bad > 1 ? "s" : "")" }
        return msg
    }

    func undoLoad() {
        guard let u = libUndo else { return }
        let keep = settings
        var s = u.settings
        // On ne revient que sur ce que le chargement a pu changer.
        s.current = keep.current; s.chain = keep.chain; s.chainOn = keep.chainOn
        s.scale = keep.scale; s.tonic = keep.tonic; s.sigNum = keep.sigNum; s.sigDen = keep.sigDen
        s.libStyle = keep.libStyle; s.outChannel = keep.outChannel; s.midiOut = keep.midiOut
        s.midiIn = keep.midiIn; s.inChannel = keep.inChannel; s.clock = keep.clock; s.sendClock = keep.sendClock
        s.synthOn = keep.synthOn; s.volume = keep.volume; s.reverb = keep.reverb
        settings = s
        patterns[u.slot] = u.pattern
        libUndo = nil
        libLoaded = nil
    }

    func resetPattern() {
        current = Presets.patterns[settings.current]
    }
}
