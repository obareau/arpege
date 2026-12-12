import Foundation

/// Un motif perso : le motif, rangé dans un style à soi, avec en option les
/// réglages du moment (tempo, division, sens, octaves, swing, timbre).
struct UserPreset: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var style: String
    var about: String = ""
    var pattern: Pattern
    var withSettings = true
    var rate: Rate = .sixteenth
    var bpm: Double = 120
    var program: Int = 81
    var octaves: Int = 1
    var direction: Direction = .forward
    var swing: Double = 0
    /// À la seconde près : le fichier garde les dates en ISO 8601, sans fractions.
    var created = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded(.down))

    static let defaultStyle = "Mes motifs"

    init(name: String, style: String, about: String, pattern: Pattern, settings s: Settings, withSettings: Bool) {
        self.name = name
        self.style = style
        self.about = about
        self.pattern = pattern
        self.pattern.name = name
        self.withSettings = withSettings
        rate = s.rate; bpm = s.bpm; program = s.program
        octaves = s.octaves; direction = s.direction; swing = s.swing
    }

    /// Décodage tolérant, comme pour les réglages : un fichier d'une autre
    /// version, ou écrit à la main, se charge quand même.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? def }
        pattern = try c.decode(Pattern.self, forKey: .pattern)
        id = v(.id, UUID())
        name = v(.name, pattern.name)
        style = v(.style, UserPreset.defaultStyle)
        about = v(.about, "")
        withSettings = v(.withSettings, true)
        rate = v(.rate, .sixteenth); bpm = v(.bpm, 120); program = v(.program, 81)
        octaves = v(.octaves, 1); direction = v(.direction, .forward); swing = v(.swing, 0)
        created = v(.created, Date())
    }

    /// Vu par la bibliothèque comme n'importe quel motif.
    var asLibrary: LibraryPreset {
        var p = LibraryPreset(name: name, style: style, about: about, seq: "",
                              rate: rate, bpm: bpm, program: program, octaves: octaves,
                              direction: direction, swing: swing)
        p.custom = pattern
        p.userID = id
        p.hasSettings = withSettings
        return p
    }
}

/// Le fichier des motifs perso, à côté de la sauvegarde.
enum UserLibrary {
    static let format = "arpege-motifs"

    static var url: URL { Storage.url.deletingLastPathComponent().appendingPathComponent("motifs-perso.json") }

    struct File: Codable {
        var format = UserLibrary.format
        var version = 1
        var presets: [UserPreset]
    }

    static func load() -> [UserPreset] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return decode(data) ?? []
    }

    static func save(_ presets: [UserPreset]) {
        if let data = encode(presets) { try? data.write(to: url, options: .atomic) }
    }

    static func encode(_ presets: [UserPreset]) -> Data? {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        return try? enc.encode(File(presets: presets))
    }

    /// Accepte le format complet, ou une simple liste de motifs.
    static func decode(_ data: Data) -> [UserPreset]? {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        if let f = try? dec.decode(File.self, from: data) { return f.presets }
        return try? dec.decode([UserPreset].self, from: data)
    }

    /// Fusionne des motifs importés : un motif déjà présent à l'identique est
    /// ignoré, un motif différent qui porte le même identifiant devient une copie.
    static func merge(_ incoming: [UserPreset], into existing: [UserPreset]) -> (all: [UserPreset], added: Int) {
        var all = existing
        var added = 0
        for var p in incoming {
            if let same = all.first(where: { $0.id == p.id }) {
                if same.pattern == p.pattern && same.name == p.name && same.style == p.style { continue }
                p.id = UUID()
            }
            all.append(p)
            added += 1
        }
        return (all, added)
    }
}
