import Foundation

/// Un pas de la séquence : décalage en demi-tons par rapport à la touche jouée.
struct Step: Codable, Equatable {
    var on: Bool = true
    var note: Int = 0          // -12 … +12, relatif à la touche
    var vel: Int = 100         // 1 … 127
    var gate: Double = 0.5     // 0.05 … 1 (1 = lié)
    var prob: Double = 1       // 0 … 1 : chance que le pas joue à chaque passage
    var ratchet: Int = 1       // 1 … 4 : notes en rafale dans le pas
    var link: Link = .none     // liaison ou glissando vers le pas suivant
    var cond: Cond = .always   // tours où le pas joue (1:2, 3:4, Fill…)

    static let maxRatchet = 4

    init(on: Bool = true, note: Int = 0, vel: Int = 100, gate: Double = 0.5, prob: Double = 1,
         ratchet: Int = 1, link: Link = .none, cond: Cond = .always) {
        self.on = on; self.note = note; self.vel = vel; self.gate = gate; self.prob = prob
        self.ratchet = ratchet; self.link = link; self.cond = cond
    }

    /// Décodage tolérant : les motifs des versions antérieures n'ont ni prob ni ratchet.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        on = (try? c.decodeIfPresent(Bool.self, forKey: .on)) ?? true
        note = (try? c.decodeIfPresent(Int.self, forKey: .note)) ?? 0
        vel = (try? c.decodeIfPresent(Int.self, forKey: .vel)) ?? 100
        gate = (try? c.decodeIfPresent(Double.self, forKey: .gate)) ?? 0.5
        prob = (try? c.decodeIfPresent(Double.self, forKey: .prob)) ?? 1
        ratchet = (try? c.decodeIfPresent(Int.self, forKey: .ratchet)) ?? 1
        link = (try? c.decodeIfPresent(Link.self, forKey: .link)) ?? .none
        cond = (try? c.decodeIfPresent(Cond.self, forKey: .cond)) ?? .always
    }
}

/// Ce qui relie un pas au suivant.
enum Link: String, Codable, CaseIterable {
    case none, tie, glide
    /// tie : la note tient jusqu'au pas suivant (même hauteur = pas rejouée, sinon legato)
    /// glide : glissando — les notes intermédiaires défilent jusqu'au pas suivant
    var next: Link { self == .none ? .tie : (self == .tie ? .glide : .none) }
    var label: String {
        switch self {
        case .none: return "Aucun lien"
        case .tie: return "Lié au pas suivant"
        case .glide: return "Glissando vers le pas suivant"
        }
    }
}

struct Pattern: Codable, Equatable {
    static let maxSteps = 32
    var name: String
    var length: Int
    var steps: [Step]
    var lanes = LaneLengths()  // bandes qui tournent sur leur propre longueur

    init(name: String, notes: [Int?], vel: [Int]? = nil, gate: Double = 0.5) {
        self.name = name
        self.length = max(1, min(Pattern.maxSteps, notes.count))
        var s = [Step]()
        for i in 0..<Pattern.maxSteps {
            let n = i < notes.count ? notes[i] : nil
            let v = vel.map { $0[i % $0.count] } ?? 100
            s.append(Step(on: n != nil, note: n ?? 0, vel: v, gate: gate))
        }
        steps = s
    }

    /// Décodage tolérant : les fichiers d'avant la 1.11 n'ont pas de `lanes`.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        steps = Array(try c.decode([Step].self, forKey: .steps).prefix(Pattern.maxSteps))
        while steps.count < Pattern.maxSteps { steps.append(Step(on: false)) }
        length = min(Pattern.maxSteps, max(1, try c.decode(Int.self, forKey: .length)))
        lanes = (try? c.decodeIfPresent(LaneLengths.self, forKey: .lanes)) ?? LaneLengths()
    }

    static let range = -12...12
}

enum Rate: String, Codable, CaseIterable, Identifiable {
    case quarter = "1/4", eighth = "1/8", eighthT = "1/8T", sixteenth = "1/16", sixteenthT = "1/16T", thirtySecond = "1/32"
    var id: String { rawValue }
    /// Durée d'un pas en noires.
    var beats: Double {
        switch self {
        case .quarter: return 1
        case .eighth: return 0.5
        case .eighthT: return 1.0 / 3
        case .sixteenth: return 0.25
        case .sixteenthT: return 1.0 / 6
        case .thirtySecond: return 0.125
        }
    }
}

enum Direction: String, Codable, CaseIterable, Identifiable {
    case forward = "→", backward = "←", pingpong = "↔", random = "⁇"
    var id: String { rawValue }
    var label: String {
        switch self {
        case .forward: return "Avant"
        case .backward: return "Arrière"
        case .pingpong: return "Aller-retour"
        case .random: return "Hasard"
        }
    }
}

enum KeyMode: String, Codable, CaseIterable, Identifiable {
    case latch, gate
    var id: String { rawValue }
    var label: String { self == .latch ? "Maintien" : "Touche" }
    var help: String {
        self == .latch
            ? "La séquence continue après avoir relâché la touche"
            : "La séquence ne joue que tant qu'une touche est enfoncée"
    }
}

struct Settings: Codable, Equatable {
    var bpm: Double = 120
    var rate: Rate = .sixteenth
    var swing: Double = 0            // 0 … 1
    var direction: Direction = .forward
    var octaves: Int = 1             // 1 … 4
    var mode: KeyMode = .latch
    var retrig: Bool = true          // une nouvelle touche relance la séquence au pas 1
    var refNote: Int = 60            // touche « neutre » (pas de transposition) : Do 3
    var outChannel: Int = 1          // 1 … 16
    var inChannel: Int = 0           // 0 = tous
    var midiIn: String = ""          // "" = toutes les sources
    var midiOut: String = ""         // "" = aucune (sortie virtuelle seule)
    var synthOn: Bool = true
    var program: Int = 81
    var volume: Double = 0.8
    var reverb: Double = 0.25
    var current: Int = 0
    var clock: ClockSource = .internal
    var sendClock: Bool = false      // envoyer l'horloge MIDI (mode interne)
    var scale: String = Scales.chromaticID
    var tonic: Int = 0               // 0…11 (Do…Si), -1 = la touche jouée est la tonique
    var chainOn: Bool = false        // jouer la chaîne de motifs
    var chain: [Int] = []            // indices des motifs, dans l'ordre
    var sigNum: Int = 4              // mesure : nombre de temps…
    var sigDen: Int = 4              // … et valeur du temps (4 = noire, 8 = croche…)
    var libStyle: Bool = true        // bibliothèque : charger aussi tempo, division, timbre…
    var playMode: PlayMode = .transpose
    var chordOrder: ChordOrder = .up
    var chordGrid: ChordGrid = .rhythm
    var chordOctDir: OctDir = .up
    var chordRepeat: Int = 1

    init() {}

    /// Décodage tolérant : une clé absente (fichier d'une version antérieure)
    /// garde sa valeur par défaut au lieu de faire échouer toute la lecture.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Settings()
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? def }
        bpm = v(.bpm, d.bpm); rate = v(.rate, d.rate); swing = v(.swing, d.swing)
        direction = v(.direction, d.direction); octaves = v(.octaves, d.octaves)
        mode = v(.mode, d.mode); retrig = v(.retrig, d.retrig); refNote = v(.refNote, d.refNote)
        outChannel = v(.outChannel, d.outChannel); inChannel = v(.inChannel, d.inChannel)
        midiIn = v(.midiIn, d.midiIn); midiOut = v(.midiOut, d.midiOut)
        synthOn = v(.synthOn, d.synthOn); program = v(.program, d.program)
        volume = v(.volume, d.volume); reverb = v(.reverb, d.reverb); current = v(.current, d.current)
        clock = v(.clock, d.clock); sendClock = v(.sendClock, d.sendClock)
        scale = v(.scale, d.scale); tonic = v(.tonic, d.tonic)
        chainOn = v(.chainOn, d.chainOn); chain = v(.chain, d.chain)
        sigNum = v(.sigNum, d.sigNum); sigDen = v(.sigDen, d.sigDen)
        libStyle = v(.libStyle, d.libStyle)
        playMode = v(.playMode, d.playMode); chordOrder = v(.chordOrder, d.chordOrder)
        chordGrid = v(.chordGrid, d.chordGrid); chordOctDir = v(.chordOctDir, d.chordOctDir)
        chordRepeat = v(.chordRepeat, d.chordRepeat)
    }
}

// MARK: - Mesure

extension Settings {
    static let sigNumRange = 1...32
    static let sigDenRange = 1...32

    var signature: String { "\(sigNum)/\(sigDen)" }

    /// Pas par temps (un temps = une 1/sigDen de ronde).
    var stepsPerBeat: Double { (4.0 / Double(max(1, sigDen))) / rate.beats }
    /// Pas par mesure.
    var stepsPerBar: Double { Double(sigNum) * stepsPerBeat }
    /// Mesures composées (6/8, 9/8, 12/8…) : les temps se groupent par trois.
    var compound: Bool { sigDen >= 8 && sigNum % 3 == 0 && sigNum > 3 }
    var stepsPerPulse: Double { stepsPerBeat * (compound ? 3 : 1) }

    /// 2 = début de mesure, 1 = temps (ou pulsation en mesure composée), 0 = autre pas.
    /// Marche aussi quand un temps ne tombe pas pile sur un pas (15/6…) :
    /// le premier pas après la frontière la porte.
    func stepLevel(_ c: Int) -> Int {
        func crosses(_ unit: Double) -> Bool {
            guard unit > 0 else { return false }
            if c == 0 { return true }
            let e = 1e-6
            return floor((Double(c) + e) / unit) > floor((Double(c - 1) + e) / unit)
        }
        if crosses(stepsPerBar) { return 2 }
        if crosses(stepsPerPulse) { return 1 }
        return 0
    }

    static let signaturePresets: [[(Int, Int)]] = [
        [(2, 4), (3, 4), (4, 4), (5, 4), (6, 4), (7, 4)],
        [(3, 8), (5, 8), (6, 8), (7, 8), (9, 8), (12, 8)],
        [(5, 16), (7, 16), (11, 16), (13, 16), (15, 16), (2, 2)],
        [(15, 6), (7, 6), (5, 6), (4, 3), (3, 3), (9, 12)],
    ]
}

enum ClockSource: String, Codable, CaseIterable, Identifiable {
    case `internal`, external
    var id: String { rawValue }
    var label: String { self == .internal ? "Interne" : "Externe" }
    var help: String {
        self == .internal ? "Arpège mène le tempo"
            : "Arpège suit l'horloge MIDI reçue (Logic, boîte à rythmes…) : start, stop, tempo"
    }
}

struct SavedState: Codable {
    var settings: Settings
    var patterns: [Pattern]
}

enum Presets {
    static let patterns: [Pattern] = [
        Pattern(name: "Montée", notes: [0, 4, 7, 12, 7, 4, 0, 4, 7, 12, 7, 4, 0, 4, 7, 11],
                vel: [118, 80, 90, 100]),
        Pattern(name: "Mineur", notes: [0, 3, 7, 10, 12, 10, 7, 3], vel: [115, 85, 95, 85]),
        Pattern(name: "Octaves", notes: [0, 12, 0, 12, 0, 12, 0, 12, -12, 0, -12, 0, 0, 12, 7, 12],
                vel: [120, 70], gate: 0.3),
        Pattern(name: "Berlin", notes: [0, 7, 12, 15, 12, 7, 3, 7, 0, 7, 12, 15, 17, 15, 12, 7].map { min($0, 12) },
                vel: [120, 75, 90, 75], gate: 0.4),
        Pattern(name: "Trance", notes: [0, 0, 12, 0, 7, 0, 12, 10, 0, 0, 12, 0, 7, 0, 3, 5],
                vel: [110, 60, 100, 60], gate: 0.35),
        Pattern(name: "Ritournelle", notes: [0, nil, 7, 4, nil, 7, 9, 7, 0, nil, 5, 4, 2, nil, -1, nil],
                vel: [110, 90], gate: 0.7),
        Pattern(name: "Basse", notes: [-12, nil, -12, 0, nil, -12, -5, nil, -12, nil, -12, 0, -2, nil, -5, -7],
                vel: [127, 90, 105], gate: 0.45),
        Pattern(name: "Vide", notes: [0, nil, nil, nil, nil, nil, nil, nil]),
    ]
    static let programs: [(Int, String)] = [
        (0, "Piano"), (4, "Piano électrique"), (8, "Célesta"), (10, "Boîte à musique"),
        (11, "Vibraphone"), (12, "Marimba"), (46, "Harpe"), (24, "Guitare nylon"),
        (38, "Basse synthé"), (80, "Lead carré"), (81, "Lead scie"), (87, "Lead basse"),
        (88, "Nappe new age"), (90, "Nappe polysynth"), (98, "Cristal"), (102, "Échos"),
        (19, "Orgue d'église"), (48, "Cordes"), (52, "Chœurs"), (114, "Steel drums"),
    ]
}

/// Sauvegarde JSON dans ~/Library/Application Support/Arpege/
enum Storage {
    static var url: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Arpege", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("arpege.json")
    }

    static func load() -> SavedState? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SavedState.self, from: data)
    }

    static func save(_ s: SavedState) {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(s) { try? data.write(to: url, options: .atomic) }
    }
}

enum NoteName {
    static let names = ["Do", "Do♯", "Ré", "Ré♯", "Mi", "Fa", "Fa♯", "Sol", "Sol♯", "La", "La♯", "Si"]
    /// Convention française : le Do central (MIDI 60) est Do 3.
    static func name(_ n: Int) -> String { "\(names[((n % 12) + 12) % 12]) \(n / 12 - 2)" }
    static func short(_ n: Int) -> String { names[((n % 12) + 12) % 12] }
    static func isBlack(_ n: Int) -> Bool { [1, 3, 6, 8, 10].contains(((n % 12) + 12) % 12) }
}
