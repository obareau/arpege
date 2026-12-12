import Foundation

/// Catalogue des gammes (intervalles en demi-tons depuis la tonique, accord
/// tempéré). Les gammes non occidentales sont leur approximation tempérée
/// usuelle ; plusieurs traditions partagent parfois les mêmes intervalles,
/// d'où les noms alternatifs après « · ».
struct Scale: Identifiable {
    let id: String
    let name: String
    let family: String
    let steps: [Int]

    var mask: [Bool] {
        var m = [Bool](repeating: false, count: 12)
        for s in steps { m[s % 12] = true }
        return m
    }
}

enum Scales {
    static let chromaticID = "chromatique"

    static let families: [(String, [(String, String, [Int])])] = [
        ("Aucune", [
            (chromaticID, "Chromatique · aucune quantification", Array(0...11)),
        ]),
        ("Modes grecs", [
            ("majeur", "Majeur · ionien · Bilawal", [0, 2, 4, 5, 7, 9, 11]),
            ("dorien", "Dorien · Kafi", [0, 2, 3, 5, 7, 9, 10]),
            ("phrygien", "Phrygien · Bhairavi · Kurd", [0, 1, 3, 5, 7, 8, 10]),
            ("lydien", "Lydien · Kalyan", [0, 2, 4, 6, 7, 9, 11]),
            ("mixolydien", "Mixolydien · Khamaj", [0, 2, 4, 5, 7, 9, 10]),
            ("eolien", "Mineur naturel · éolien · Asavari", [0, 2, 3, 5, 7, 8, 10]),
            ("locrien", "Locrien", [0, 1, 3, 5, 6, 8, 10]),
        ]),
        ("Mineur harmonique et ses modes", [
            ("mineur-harmonique", "Mineur harmonique · Nahawand", [0, 2, 3, 5, 7, 8, 11]),
            ("locrien-6", "Locrien ♮6", [0, 1, 3, 5, 6, 9, 10]),
            ("ionien-5", "Ionien ♯5", [0, 2, 4, 5, 8, 9, 11]),
            ("dorien-4", "Dorien ♯4 · roumaine mineure · Nikriz · Mi Sheberach", [0, 2, 3, 6, 7, 9, 10]),
            ("phrygien-dominant", "Phrygien dominant · espagnole · Hijaz · Ahava Rabbah", [0, 1, 4, 5, 7, 8, 10]),
            ("lydien-2", "Lydien ♯2", [0, 3, 4, 6, 7, 9, 11]),
            ("ultralocrien", "Ultralocrien", [0, 1, 3, 4, 6, 8, 9]),
        ]),
        ("Mineur mélodique et ses modes", [
            ("mineur-melodique", "Mineur mélodique (jazz)", [0, 2, 3, 5, 7, 9, 11]),
            ("dorien-b2", "Dorien ♭2 · phrygien ♮6 · javanaise", [0, 1, 3, 5, 7, 9, 10]),
            ("lydien-augmente", "Lydien augmenté", [0, 2, 4, 6, 8, 9, 11]),
            ("lydien-dominant", "Lydien dominant · acoustique · harmoniques", [0, 2, 4, 6, 7, 9, 10]),
            ("mixolydien-b6", "Mixolydien ♭6 · hindoue · éolien dominant", [0, 2, 4, 5, 7, 8, 10]),
            ("locrien-2", "Locrien ♯2 · demi-diminuée", [0, 2, 3, 5, 6, 8, 10]),
            ("altere", "Altérée · super-locrien", [0, 1, 3, 4, 6, 8, 10]),
        ]),
        ("Majeur harmonique et ses modes", [
            ("majeur-harmonique", "Majeur harmonique", [0, 2, 4, 5, 7, 8, 11]),
            ("dorien-b5", "Dorien ♭5", [0, 2, 3, 5, 6, 9, 10]),
            ("phrygien-b4", "Phrygien ♭4", [0, 1, 3, 4, 7, 8, 10]),
            ("lydien-b3", "Lydien ♭3", [0, 2, 3, 6, 7, 9, 11]),
            ("mixolydien-b2", "Mixolydien ♭2", [0, 1, 4, 5, 7, 9, 10]),
            ("lydien-augmente-2", "Lydien augmenté ♯2", [0, 3, 4, 6, 8, 9, 11]),
            ("locrien-bb7", "Locrien ♭♭7", [0, 1, 3, 5, 6, 8, 9]),
        ]),
        ("Pentatoniques", [
            ("penta-majeure", "Pentatonique majeure · Gong · Bhupali · Mohanam", [0, 2, 4, 7, 9]),
            ("penta-mineure", "Pentatonique mineure · Yu", [0, 3, 5, 7, 10]),
            ("egyptienne", "Égyptienne · suspendue · Shang · Megh", [0, 2, 5, 7, 10]),
            ("blues-majeur-penta", "Blues majeure (penta) · Zhi · Durga", [0, 2, 5, 7, 9]),
            ("man-gong", "Man gong · Jue · Malkauns", [0, 3, 5, 8, 10]),
            ("penta-dominante", "Pentatonique dominante", [0, 2, 4, 7, 10]),
            ("penta-mineure-6", "Pentatonique mineure 6", [0, 3, 5, 7, 9]),
        ]),
        ("Japonaises", [
            ("hirajoshi", "Hirajōshi", [0, 2, 3, 7, 8]),
            ("hirajoshi-burrows", "Hirajōshi (Burrows) · chinoise · Amritavarshini", [0, 4, 6, 7, 11]),
            ("kumoi", "Kumoi · Kumoijōshi · Akebono", [0, 2, 3, 7, 9]),
            ("iwato", "Iwato", [0, 1, 5, 6, 10]),
            ("in", "In · Miyako-bushi · Sakura · Hon-kumoijōshi", [0, 1, 5, 7, 8]),
            ("insen", "In-sen · Kokin-jōshi", [0, 1, 5, 7, 10]),
            ("yo", "Yo · min'yō", [0, 2, 5, 7, 9]),
            ("ryukyu", "Ryūkyū · Okinawa", [0, 4, 5, 7, 11]),
            ("ritsu", "Ritsu (gagaku)", [0, 2, 3, 5, 7, 9, 10]),
            ("ryo", "Ryo (gagaku)", [0, 2, 4, 6, 7, 9, 11]),
        ]),
        ("Chinoises", [
            ("gong", "Gong 宫", [0, 2, 4, 7, 9]),
            ("shang", "Shang 商", [0, 2, 5, 7, 10]),
            ("jue", "Jue 角", [0, 3, 5, 8, 10]),
            ("zhi", "Zhi 徵", [0, 2, 5, 7, 9]),
            ("yu", "Yu 羽", [0, 3, 5, 7, 10]),
            ("qingyue", "Qingyue (heptatonique)", [0, 2, 4, 5, 7, 9, 11]),
            ("yayue", "Yayue (heptatonique)", [0, 2, 4, 6, 7, 9, 11]),
        ]),
        ("Indonésiennes", [
            ("pelog", "Pelog (selisir) · balinaise", [0, 1, 3, 7, 8]),
            ("pelog-tembung", "Pelog tembung", [0, 1, 5, 7, 8]),
            ("pelog-7", "Pelog (7 notes)", [0, 1, 3, 5, 7, 8, 10]),
            ("slendro", "Slendro (approx.)", [0, 2, 5, 7, 9]),
        ]),
        ("Indiennes (thaats et rāgas)", [
            ("bhairav", "Bhairav · double harmonique", [0, 1, 4, 5, 7, 8, 11]),
            ("todi", "Todi", [0, 1, 3, 6, 7, 8, 11]),
            ("purvi", "Purvi", [0, 1, 4, 6, 7, 8, 11]),
            ("marwa", "Marwa", [0, 1, 4, 6, 7, 9, 11]),
            ("malkauns", "Malkauns", [0, 3, 5, 8, 10]),
            ("hindol", "Hindol", [0, 4, 6, 9, 11]),
            ("kalavati", "Kalavati", [0, 4, 7, 9, 10]),
            ("chandrakauns", "Chandrakauns", [0, 3, 5, 8, 11]),
            ("hamsadhwani", "Hamsadhwani", [0, 2, 4, 7, 11]),
            ("shivaranjani", "Shivaranjani", [0, 2, 3, 7, 9]),
            ("bhupali", "Bhupali", [0, 2, 4, 7, 9]),
            ("vasanta", "Vasanta", [0, 1, 4, 5, 9, 11]),
            ("charukeshi", "Charukeshi", [0, 2, 4, 5, 7, 8, 10]),
            ("kirwani", "Kirwani", [0, 2, 3, 5, 7, 8, 11]),
        ]),
        ("Moyen-Orient et Méditerranée", [
            ("double-harmonique", "Double harmonique · byzantine · Hijaz Kar · flamenca", [0, 1, 4, 5, 7, 8, 11]),
            ("hijaz", "Hijaz (approx.)", [0, 1, 4, 5, 7, 8, 10]),
            ("persane", "Persane", [0, 1, 4, 5, 6, 8, 11]),
            ("arabe", "Arabe · majeur locrien", [0, 2, 4, 5, 6, 8, 10]),
            ("orientale", "Orientale", [0, 1, 4, 5, 6, 9, 10]),
            ("saba", "Saba (approx.)", [0, 2, 3, 4, 7, 8, 10]),
            ("espagnole-8", "Espagnole 8 notes", [0, 1, 3, 4, 5, 6, 8, 10]),
            ("juive", "Juive · Freygish", [0, 1, 4, 5, 7, 8, 10]),
        ]),
        ("Europe de l'Est", [
            ("hongroise-mineure", "Hongroise mineure · algérienne · tzigane", [0, 2, 3, 6, 7, 8, 11]),
            ("hongroise-majeure", "Hongroise majeure", [0, 3, 4, 6, 7, 9, 10]),
            ("tzigane-hongroise", "Tzigane hongroise", [0, 2, 3, 6, 7, 8, 10]),
            ("roumaine-majeure", "Roumaine majeure", [0, 1, 4, 6, 7, 9, 10]),
            ("ukrainienne", "Ukrainienne · dorien ♯4", [0, 2, 3, 6, 7, 9, 10]),
            ("napolitaine-mineure", "Napolitaine mineure", [0, 1, 3, 5, 7, 8, 11]),
            ("napolitaine-majeure", "Napolitaine majeure", [0, 1, 3, 5, 7, 9, 11]),
        ]),
        ("Africaines et autres", [
            ("ethiopienne-tizita", "Éthiopienne Tizita (majeure)", [0, 2, 4, 7, 9]),
            ("ethiopienne-ambassel", "Éthiopienne Ambassel", [0, 1, 5, 7, 8]),
            ("ethiopienne-anchihoye", "Éthiopienne Anchihoye", [0, 1, 5, 6, 9]),
            ("ethiopienne-bati", "Éthiopienne Bati", [0, 4, 5, 7, 11]),
            ("mongole", "Mongole", [0, 2, 4, 7, 9]),
            ("ecossaise", "Écossaise (cornemuse)", [0, 2, 5, 7, 9]),
            ("hawaienne", "Hawaïenne", [0, 2, 3, 5, 7, 9, 11]),
            ("enigmatique", "Énigmatique (Verdi)", [0, 1, 4, 6, 8, 10, 11]),
            ("prometheus", "Prométhée (Scriabine)", [0, 2, 4, 6, 9, 10]),
            ("prometheus-napolitain", "Prométhée napolitain", [0, 1, 4, 6, 9, 10]),
            ("tritonique", "Tritonique", [0, 1, 4, 6, 7, 10]),
            ("ton-entier-guide", "Par tons avec sensible", [0, 2, 4, 6, 8, 10, 11]),
        ]),
        ("Blues et jazz", [
            ("blues", "Blues (mineure)", [0, 3, 5, 6, 7, 10]),
            ("blues-majeur", "Blues majeure", [0, 2, 3, 4, 7, 9]),
            ("blues-9", "Blues 9 notes", [0, 2, 3, 4, 5, 7, 9, 10, 11]),
            ("bebop-dominant", "Bebop dominante", [0, 2, 4, 5, 7, 9, 10, 11]),
            ("bebop-majeur", "Bebop majeure", [0, 2, 4, 5, 7, 8, 9, 11]),
            ("bebop-dorien", "Bebop dorienne", [0, 2, 3, 4, 5, 7, 9, 10]),
            ("bebop-mineur", "Bebop mineure mélodique", [0, 2, 3, 5, 7, 8, 9, 11]),
            ("hexa-majeure", "Hexatonique majeure", [0, 2, 4, 5, 7, 9]),
            ("hexa-mineure", "Hexatonique mineure", [0, 2, 3, 5, 7, 10]),
        ]),
        ("Symétriques et Messiaen", [
            ("par-tons", "Par tons · Messiaen 1", [0, 2, 4, 6, 8, 10]),
            ("diminuee-ton", "Diminuée ton–demi-ton · Messiaen 2", [0, 2, 3, 5, 6, 8, 9, 11]),
            ("diminuee-demi", "Diminuée demi-ton–ton · dominante diminuée", [0, 1, 3, 4, 6, 7, 9, 10]),
            ("augmentee", "Augmentée", [0, 3, 4, 7, 8, 11]),
            ("messiaen-3", "Messiaen 3", [0, 2, 3, 4, 6, 7, 8, 10, 11]),
            ("messiaen-4", "Messiaen 4", [0, 1, 2, 5, 6, 7, 8, 11]),
            ("messiaen-5", "Messiaen 5", [0, 1, 5, 6, 7, 11]),
            ("messiaen-6", "Messiaen 6", [0, 2, 4, 5, 6, 8, 10, 11]),
            ("messiaen-7", "Messiaen 7", [0, 1, 2, 3, 5, 6, 7, 8, 9, 11]),
            ("double-triton", "Double triton", [0, 1, 2, 6, 7, 8]),
        ]),
        ("Accords (que les notes de l'accord)", [
            ("acc-majeur", "Accord majeur", [0, 4, 7]),
            ("acc-mineur", "Accord mineur", [0, 3, 7]),
            ("acc-sus2", "Accord sus2", [0, 2, 7]),
            ("acc-sus4", "Accord sus4", [0, 5, 7]),
            ("acc-dim", "Accord diminué", [0, 3, 6]),
            ("acc-aug", "Accord augmenté", [0, 4, 8]),
            ("acc-7", "Septième de dominante", [0, 4, 7, 10]),
            ("acc-maj7", "Septième majeure", [0, 4, 7, 11]),
            ("acc-m7", "Mineur septième", [0, 3, 7, 10]),
            ("acc-m7b5", "Demi-diminué (m7♭5)", [0, 3, 6, 10]),
            ("acc-dim7", "Septième diminuée", [0, 3, 6, 9]),
            ("acc-mmaj7", "Mineur majeur 7", [0, 3, 7, 11]),
            ("acc-6", "Sixte majeure", [0, 4, 7, 9]),
            ("acc-m6", "Sixte mineure", [0, 3, 7, 9]),
            ("acc-add9", "Add9", [0, 2, 4, 7]),
            ("acc-9", "Neuvième", [0, 2, 4, 7, 10]),
            ("acc-m9", "Mineur neuvième", [0, 2, 3, 7, 10]),
            ("acc-quartes", "Quartes empilées", [0, 5, 10]),
            ("acc-quintes", "Quintes à vide", [0, 7]),
            ("acc-octaves", "Octaves seules", [0]),
        ]),
    ]

    static let all: [Scale] = families.flatMap { fam in
        fam.1.map { Scale(id: $0.0, name: $0.1, family: fam.0, steps: $0.2) }
    }

    private static let byID: [String: Scale] = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

    static func scale(_ id: String) -> Scale { byID[id] ?? byID[chromaticID]! }

    /// Ramène la note sur le degré le plus proche de la gamme
    /// (à égalité, vers le bas). tonic = classe de hauteur 0…11.
    static func quantize(_ n: Int, mask: [Bool], tonic: Int) -> Int {
        let pc = ((n - tonic) % 12 + 12) % 12
        if mask[pc] { return n }
        for d in 1...6 {
            if mask[(pc - d + 12) % 12] { return n - d }
            if mask[(pc + d) % 12] { return n + d }
        }
        return n
    }
}
