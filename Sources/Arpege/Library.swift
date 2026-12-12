import Foundation

/// La bibliothèque : des motifs rangés par styles, à charger dans le motif affiché.
///
/// Chaque motif s'écrit en une ligne, un pas par mot :
///   `0` `12` `-5`   note (demi-tons depuis la touche, −12 … +12)
///   `.`             silence
/// suivis au besoin de marques :
///   `!` accent (vélocité 125)      `'` doux (vélocité 68)
///   `?` une chance sur deux        `??` une chance sur quatre
///   `*2` `*3` `*4` rafale          `~` lié au pas suivant     `/` glissando
///   `_` note longue                `>` note très courte
struct LibraryPreset: Identifiable {
    let name: String
    let style: String
    let about: String
    let seq: String
    var rate: Rate = .sixteenth
    var bpm: Double = 120
    var program: Int = 81
    var octaves: Int = 1
    var direction: Direction = .forward
    var swing: Double = 0
    var gate: Double = 0.5
    /// Motif perso : le motif tel qu'enregistré, son identifiant, et s'il emporte ses réglages.
    var custom: Pattern? = nil
    var userID: UUID? = nil
    var hasSettings = true

    var id: String { userID.map { "perso/" + $0.uuidString } ?? (style + "/" + name) }
    var isUser: Bool { userID != nil }

    var pattern: Pattern { LibraryPreset.parse(seq, name: name, gate: gate) }

    static func parse(_ s: String, name: String, gate: Double) -> Pattern {
        var p = Pattern(name: name, notes: [nil])
        let words = s.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
        p.length = max(1, min(Pattern.maxSteps, words.count))
        for (i, w) in words.prefix(Pattern.maxSteps).enumerated() {
            var st = Step(on: false)
            st.gate = gate
            guard w.first != "." else { p.steps[i] = st; continue }
            var digits = ""
            var rest = Substring(w)
            if let f = rest.first, f == "-" || f == "+" { digits.append(f); rest = rest.dropFirst() }
            while let f = rest.first, f.isNumber { digits.append(f); rest = rest.dropFirst() }
            guard let n = Int(digits) else { p.steps[i] = st; continue }
            st.on = true
            st.note = min(Pattern.range.upperBound, max(Pattern.range.lowerBound, n))
            st.vel = 100
            var marks = String(rest)
            if marks.contains("??") { st.prob = 0.25; marks = marks.replacingOccurrences(of: "??", with: "") }
            if marks.contains("?") { st.prob = 0.5 }
            if marks.contains("!") { st.vel = 125 }
            if marks.contains("'") { st.vel = 68 }
            if marks.contains("_") { st.gate = 0.95 }
            if marks.contains(">") { st.gate = 0.15 }
            if marks.contains("~") { st.link = .tie }
            if marks.contains("/") { st.link = .glide }
            if let r = marks.firstIndex(of: "*"), let k = Int(String(marks[marks.index(after: r)])) {
                st.ratchet = max(1, min(Step.maxRatchet, k))
            }
            p.steps[i] = st
        }
        return p
    }
}

enum Library {
    static let styles: [(name: String, about: String)] = [
        ("Classiques", "Les 8 motifs de départ"),
        ("Disco de Munich", "Basses en octaves qui galopent, à la Giorgio Moroder"),
        ("Robots de Düsseldorf", "Mécanique, sec, minimal, à la Kraftwerk"),
        ("École de Berlin", "Longues séquences hypnotiques, Tangerine Dream, Klaus Schulze"),
        ("Ambient sombre", "Lent, lié, glissé, plein de vide"),
        ("Trance", "Arpèges euphoriques, contretemps, montées"),
        ("Electro", "Electro-funk de Detroit, EBM, syncopes et rafales"),
        ("Acid", "Glissandos et accents façon 303"),
        ("Cosmique", "Synthés de l'espace, à la Jean-Michel Jarre et Vangelis"),
        ("Robōtariis", "Usines endormies, signaux perdus, gammes japonaises"),
    ]

    static let classics: [LibraryPreset] = zip(Presets.patterns, [
        "Accord majeur qui monte et redescend",
        "Arpège mineur sur une octave",
        "Rebond d'octaves",
        "Séquence Berlin classique",
        "Arpège trance à contretemps",
        "Petite mélodie sautillante",
        "Ligne de basse",
        "Une seule note, pour partir de zéro",
    ]).map { p, about in
        LibraryPreset(name: p.name, style: "Classiques", about: about, seq: "")
    }

    static let all: [LibraryPreset] = [
        // MARK: Disco de Munich
        .init(name: "Munich 77", style: "Disco de Munich", about: "L'octave qui galope, la basse qui descend",
              seq: "-12! 0' -12 0' -12 0' -12 0' -9! 3' -9 3' -7! 5' -7 5'", bpm: 124, program: 38, gate: 0.35),
        .init(name: "Amour électrique", style: "Disco de Munich", about: "Quinte et octave, un ton plus bas à mi-chemin",
              seq: "0! 12 7 12 0 12 7 12 -2! 10 5 10 -2 10 5 10", bpm: 122, program: 81, gate: 0.3),
        .init(name: "Basse galopante", style: "Disco de Munich", about: "Le galop note-note-octave",
              seq: "-12! -12' 0 -12' -12 -12' 0 -12' -5! -5' 7 -5' -7! -7' 5 -7'", bpm: 126, program: 38, gate: 0.3),
        .init(name: "Boule à facettes", style: "Disco de Munich", about: "Majeur septième qui scintille sur deux octaves",
              seq: "0! 4 7 11 12 11 7 4 0! 4 7 11 12 11 7 4", bpm: 118, program: 90, octaves: 2, gate: 0.4),
        .init(name: "Nuit sur la piste", style: "Disco de Munich", about: "Pédale d'octave, la basse grimpe en mineur",
              seq: "0! 12' 0 12' 3! 12' 3 12' 5! 12' 5 12' 7! 12' 10 12'", bpm: 124, program: 87, gate: 0.3),
        .init(name: "Séquenceur Moog", style: "Disco de Munich", about: "Doubles croches serrées, filtre fermé",
              seq: "0! 0' 12 0' 0 0' 12 0' -2! -2' 10 -2' -5! -5' 7 -5'", bpm: 120, program: 38, gate: 0.25),
        .init(name: "Hi-NRG", style: "Disco de Munich", about: "Plus vite, plus fort : l'octave en mode club",
              seq: "0! 12 0 12 0! 12 0 12 -4! 8 -4 8 -2! 10 -2 10", bpm: 132, program: 87, gate: 0.3),
        .init(name: "Disco cosmique", style: "Disco de Munich", about: "Arpège ouvert avec un glissé vers l'aigu",
              seq: "0 7 12/ 7 0 7 12 7 -3 4 9/ 4 -5 2 7 2", bpm: 118, program: 90, gate: 0.45),

        // MARK: Robots de Düsseldorf
        .init(name: "Autoroute", style: "Robots de Düsseldorf", about: "Une note par temps, régulière comme les bornes",
              seq: "0 . 7 . 12 . 7 . 5 . 9 . 12 . 9 .", bpm: 112, program: 80, gate: 0.3),
        .init(name: "Calculette", style: "Robots de Düsseldorf", about: "Accords égrenés de haut en bas, bip bip",
              seq: "12 7 3 0 12 7 3 0 10 7 3 0 10 5 2 -2", bpm: 120, program: 80, gate: 0.2),
        .init(name: "Homme-machine", style: "Robots de Düsseldorf", about: "Basse sèche, rien qui dépasse",
              seq: "0! . 0 . 3 . 0 . 5! . 3 . 0 . -2 .", bpm: 128, program: 38, gate: 0.2),
        .init(name: "Rail d'acier", style: "Robots de Düsseldorf", about: "Le roulement régulier d'un train",
              seq: "0! 7 12 7 0 7 12 7 -2! 5 10 5 -2 5 10 5", bpm: 118, program: 80, gate: 0.25),
        .init(name: "Ondes courtes", style: "Robots de Düsseldorf", about: "Des bips espacés, une rafale de temps en temps",
              seq: "12 . . 12 . . 12*3 . 10 . . 10 . . 7 .", bpm: 110, program: 98, gate: 0.2),
        .init(name: "Salle des calculs", style: "Robots de Düsseldorf", about: "Le calculateur réfléchit au hasard",
              seq: "0 2 3 5 7 8 10 12", bpm: 124, program: 80, direction: .random, gate: 0.2),
        .init(name: "Mannequin", style: "Robots de Düsseldorf", about: "Pas raides, octave en écho",
              seq: "0! . 12' 0 . 12' 0 . -2! . 10' -2 . 10' -2 .", bpm: 116, program: 80, gate: 0.25),
        .init(name: "Néon", style: "Robots de Düsseldorf", about: "Majeur clair et propre, deux accords",
              seq: "7 4 0 4 7 12 7 4 5 2 -3 2 5 9 5 2", bpm: 114, program: 98, gate: 0.3),

        // MARK: École de Berlin
        .init(name: "Nuit de Berlin", style: "École de Berlin", about: "La séquence mineure qui tourne pendant vingt minutes",
              seq: "0! 7 12 7 3 7 12 7 0! 7 12 7 5 7 10 7", bpm: 112, program: 81, gate: 0.4),
        .init(name: "Spirale", style: "École de Berlin", about: "15 pas contre 16 : la boucle se décale à chaque tour",
              seq: "0! 3 7 10 12 10 7 3 0 3 7 10 12 10 7", bpm: 116, program: 81, gate: 0.4),
        .init(name: "Sablier", style: "École de Berlin", about: "13 pas autour d'une pédale aiguë",
              seq: "0! 12 3 12 7 12 3 12 0 12 10 12 7", bpm: 110, program: 90, gate: 0.4),
        .init(name: "Moog modulaire", style: "École de Berlin", about: "Basse profonde et réponse dans le médium",
              seq: "-12! 0 3 0 -12 0 7 0 -12! 0 3 0 -9 3 -5 7", bpm: 108, program: 87, gate: 0.35),
        .init(name: "Dérive", style: "École de Berlin", about: "Des notes qui viennent et s'en vont",
              seq: "0! 7? 12 3 7? 10 0 5? 12 7 3? 10 0 7 12? 10", bpm: 112, program: 81, gate: 0.4),
        .init(name: "Horizon", style: "École de Berlin", about: "Ostinato dorien qui monte par paliers",
              seq: "0! 7 0 7 2 9 2 9 3! 10 3 10 5 12 5 12", bpm: 114, program: 90, gate: 0.4),
        .init(name: "Cristal noir", style: "École de Berlin", about: "Aller-retour sur deux octaves",
              seq: "12 10 7 3 0 3 7 10", bpm: 106, program: 98, octaves: 2, direction: .pingpong, gate: 0.45),
        .init(name: "Câbles", style: "École de Berlin", about: "Pédale grave sous une mélodie qui saute",
              seq: "0! 0' 12 0' 7 0' 10 0' 0! 0' 12 0' 5 0' 3 0'", bpm: 118, program: 81, gate: 0.3),

        // MARK: Ambient sombre
        .init(name: "Crypte", style: "Ambient sombre", about: "Des notes tenues qui glissent vers le grave",
              seq: "0~ 0 . . 1/ 7 . . -5~ -5 . . -11/ -12 . .", rate: .eighth, bpm: 68, program: 88, gate: 0.95),
        .init(name: "Brume", style: "Ambient sombre", about: "Douze pas, beaucoup de silences, rien n'est sûr",
              seq: "0_ . 7? . 3_ . . 10?? . 2_ . .", rate: .eighth, bpm: 64, program: 102, gate: 0.9),
        .init(name: "Abysse", style: "Ambient sombre", about: "Tout en bas, une pédale qui frotte",
              seq: "-12~ -12~ -12 . -11/ -7 . . -12~ -12 . . -5/ -12 . .", rate: .eighth, bpm: 60, program: 88, gate: 0.95),
        .init(name: "Cathédrale vide", style: "Ambient sombre", about: "Notes douces jouées au hasard, longue réverbe",
              seq: "0' 7' 12' 7' 3' 10' 8' 3'", rate: .eighth, bpm: 70, program: 19, direction: .random, gate: 0.9),
        .init(name: "Lune noire", style: "Ambient sombre", about: "Des chutes glissées de l'aigu vers le grave",
              seq: "12/ 0 . . 11/ -1 . . 8/ -4 . . 7/ -5 . .", rate: .eighth, bpm: 66, program: 52, gate: 0.8),
        .init(name: "Signal perdu", style: "Ambient sombre", about: "Presque rien, et parfois un écho qui crépite",
              seq: "0' . . . . . 12?*3 . . . . . 6? . . .", bpm: 72, program: 102, gate: 0.6),
        .init(name: "Cendres", style: "Ambient sombre", about: "Quatre notes liées qui descendent, très lentement",
              seq: "3~ 3 2~ 2 0~ 0 -2~ -2", rate: .quarter, bpm: 60, program: 48, gate: 0.95),
        .init(name: "Rituel", style: "Ambient sombre", about: "Pulsation grave et triton qui rôde",
              seq: "0! . 0' . 1' . 0 . -1 . 0! . 6? . 0 .", rate: .eighth, bpm: 76, program: 52, gate: 0.7),

        // MARK: Trance
        .init(name: "Lever de soleil", style: "Trance", about: "L'octave aiguë en pédale, la mélodie dessous",
              seq: "0 12 7 12 3 12 7 12 0 12 7 12 5 12 7 12", bpm: 138, program: 81, gate: 0.35),
        .init(name: "Euphorie", style: "Trance", about: "Accents sur l'octave, doubles croches serrées",
              seq: "0' 0' 12! 0' 7' 0' 12! 10' 0' 0' 12! 0' 5' 0' 3! 5'", bpm: 138, program: 81, gate: 0.3),
        .init(name: "Contretemps", style: "Trance", about: "Tout sur le contretemps, comme une basse rolling",
              seq: ". 0 . 0 . 7 . 0 . 0 . 12 . 0 . 10", bpm: 136, program: 87, gate: 0.4),
        .init(name: "Hymne", style: "Trance", about: "Arpège mineur puis la tonalité du dessous",
              seq: "0 3 7 12 7 3 0 3 -2 2 5 10 5 2 -2 2", bpm: 138, program: 90, octaves: 2, gate: 0.4),
        .init(name: "Supersaw", style: "Trance", about: "Accords découpés au hachoir",
              seq: "12! 7 3 7 12! 7 3 7 10! 7 2 7 10! 5 2 5", bpm: 140, program: 81, gate: 0.3),
        .init(name: "Goa", style: "Trance", about: "Pédale et seconde mineure, transe psychédélique",
              seq: "0 1 0 7 0 1 0 6 0 1 0 7 0 10 0 12", bpm: 145, program: 87, gate: 0.3),
        .init(name: "Pluie d'étoiles", style: "Trance", about: "Triolets qui tombent en cascade",
              seq: "12 11? 7 4 0 4 7 11 12? 7 4 0", rate: .sixteenthT, bpm: 138, program: 98, gate: 0.4),
        .init(name: "Montée du drop", style: "Trance", about: "Les rafales s'accélèrent avant la chute",
              seq: "0 0 0 0 0*2 0*2 0*2 0*2 0*3 0*3 0*3 0*3 0*4 0*4 12*4 12*4", bpm: 138, program: 81, gate: 0.4),

        // MARK: Electro
        .init(name: "Planète funk", style: "Electro", about: "Syncopes de breakdance, accents sur le un",
              seq: "0! . . 0 . . 12' . 0! . 10' . 7 . 3' .", bpm: 128, program: 87, gate: 0.3),
        .init(name: "Basse de Detroit", style: "Electro", about: "Basse grave qui rebondit, groove serré",
              seq: "-12! . -12 . . -12' 0' . -12! . . -10 . -7' . -5'", bpm: 126, program: 38, swing: 0.15, gate: 0.35),
        .init(name: "Robot-funk", style: "Electro", about: "Rafales de robot dans un groove funk",
              seq: "0! . 7*2 . . 0 . 10 . . 0! . 12*3 . 7 .", bpm: 124, program: 80, swing: 0.2, gate: 0.25),
        .init(name: "EBM", style: "Electro", about: "Le marteau-pilon en doubles croches",
              seq: "-12! -12' -12' -12' -12! -12' -12' -12' -10! -10' -10' -10' -7! -7' -5! -5'", bpm: 125, program: 38, gate: 0.3),
        .init(name: "Aquatique", style: "Electro", about: "Electro des profondeurs, notes à contretemps",
              seq: ". 0! . 3 . 7? . 0 . 12! . 10 . 7/ . 3", bpm: 130, program: 87, gate: 0.35),
        .init(name: "Vocodeur", style: "Electro", about: "Petites phrases hachées, on dirait qu'il parle",
              seq: "0 0 . 12 0 . 7 . 0 0 . 10 0 . 5 .", bpm: 122, program: 80, gate: 0.2),
        .init(name: "Breakdance", style: "Electro", about: "Le groove du tapis de carton",
              seq: "0! . 0 0' . 0 . 12! . . 0 0' . 10 . .", bpm: 118, program: 87, swing: 0.25, gate: 0.3),
        .init(name: "Industrie", style: "Electro", about: "Triton, rafales, métal froid",
              seq: "0!*2 . 6 . 0! . 1' . 0!*3 . 6 . 12! . 11 .", bpm: 128, program: 81, gate: 0.25),

        // MARK: Acid
        .init(name: "Acide n°1", style: "Acid", about: "La ligne qui couine, glissés et accents",
              seq: "0! 0 12/ 0 0 10 0 12! 0 0/ 3 0 7/ 0 12! 0", bpm: 130, program: 87, gate: 0.4),
        .init(name: "Squelch", style: "Acid", about: "Un accent sur trois, toujours en mouvement",
              seq: "0 0! 0/ 12 0 3! 0 0/ -2 0 5! 0/ 7 0 10! 0", bpm: 132, program: 87, gate: 0.4),
        .init(name: "Chicago", style: "Acid", about: "Basse acid grave, glissés vers l'octave",
              seq: "-12! 0/ -12 -12 0! -12 -9/ -12 -12! 0 -10/ -12 -12 -7! -5/ -12", bpm: 126, program: 38, gate: 0.4),
        .init(name: "Résonance", style: "Acid", about: "Avec des trous, pour laisser le filtre crier",
              seq: "0 . 12!/ 0 . 3 . 0! . 10/ 0 . 7! . 0 .", bpm: 128, program: 87, gate: 0.45),
        .init(name: "Spirale acide", style: "Acid", about: "13 pas qui se décalent sur la mesure",
              seq: "0! 3 0/ 7 0 10! 0/ 12 0 3 0! 7/ 5", bpm: 134, program: 87, gate: 0.4),
        .init(name: "303 nocturne", style: "Acid", about: "Demi-ton qui glisse, ambiance de hangar",
              seq: "0 0/ 1 0! . 0 0/ 1 0! . 0 7/ 6 0! . .", bpm: 128, program: 38, gate: 0.45),
        .init(name: "Rave 89", style: "Acid", about: "Octaves qui sautent, l'été de l'amour acide",
              seq: "0! 12 0 12/ 0 12! 0 0/ 3! 12 3 12/ 5 12! 7/ 0", bpm: 128, program: 87, gate: 0.35),
        .init(name: "Bouillon", style: "Acid", about: "Rafales et glissés en même temps",
              seq: "0! 0*2 12/ 0 3*2 0! 7/ 0 0! 0*3 10/ 0 5 0! 12/ 0", bpm: 130, program: 87, gate: 0.35),

        // MARK: Cosmique
        .init(name: "Orbite", style: "Cosmique", about: "Quinte et octave qui tournent sans fin",
              seq: "0 7 12 7 0 7 12 7 2 9 12 9 2 9 12 9", bpm: 108, program: 90, gate: 0.6),
        .init(name: "Laser", style: "Cosmique", about: "Le trait de lumière qui descend",
              seq: "12/ 7 4 0 12 7 4 0 12/ 9 5 0 12 9 5 0", bpm: 112, program: 81, gate: 0.4),
        .init(name: "Planétarium", style: "Cosmique", about: "Triolets majeurs, voûte étoilée",
              seq: "0 4 7 12 7 4 -1 2 7 11 7 2", rate: .eighthT, bpm: 100, program: 98, gate: 0.6),
        .init(name: "Aurore boréale", style: "Cosmique", about: "Notes tenues qui se fondent l'une dans l'autre",
              seq: "0_~ 0 7_~ 7 12_~ 12 11/ 7 9_~ 9 4_~ 4 5/ 7 . .", rate: .eighth, bpm: 84, program: 88, gate: 0.95),
        .init(name: "Station spatiale", style: "Cosmique", about: "Pédale d'octave, basse qui change d'accord",
              seq: "0! 12 0 12 7 12 0 12 5! 12 0 12 3 12 2 12", bpm: 116, program: 90, gate: 0.4),
        .init(name: "Pulsar", style: "Cosmique", about: "Un astre qui clignote de plus en plus vite",
              seq: "12*2 . 0 . 12*2 . 0 . 12*3 . 0 . 12*4 . 0 .", bpm: 110, program: 98, gate: 0.5),
        .init(name: "Nébuleuse", style: "Cosmique", about: "Gamme lydienne en aller-retour sur deux octaves",
              seq: "0 2 4 6 7 9 11 12", bpm: 104, program: 90, octaves: 2, direction: .pingpong, gate: 0.5),
        .init(name: "Comète", style: "Cosmique", about: "Une traînée glissée puis une pluie de notes",
              seq: "12/ 0 . 7 . 4 . 0 12/ 2 . 7 . 5 . 2", bpm: 106, program: 81, gate: 0.5),

        // MARK: Robōtariis
        .init(name: "Signal Robōtariis", style: "Robōtariis", about: "7 pas, l'indicatif d'une radio venue d'ailleurs",
              seq: "0! 7 3 12 5 . 10?", bpm: 116, program: 81, gate: 0.35),
        .init(name: "Usine endormie", style: "Robōtariis", about: "11 croches, une machine qui ronronne la nuit",
              seq: "0 . 0 7? . 0 12' . 5 . 3?", rate: .eighth, bpm: 96, program: 38, gate: 0.4),
        .init(name: "Rouille et néons", style: "Robōtariis", about: "Glitchs, rafales et grésillements",
              seq: "0*3 . 12 . 7*2 . . 0 10? . 3*4 . 12 . . 5", bpm: 120, program: 80, gate: 0.25),
        .init(name: "Hirajōshi mécanique", style: "Robōtariis", about: "Gamme japonaise jouée par un automate",
              seq: "0 2 3 7 8 12 8 7 3 2", bpm: 110, program: 11, gate: 0.4),
        .init(name: "Radio pirate", style: "Robōtariis", about: "Le signal passe mal, au hasard",
              seq: "0 12? 7 3?? 0 10? 5 12??", bpm: 118, program: 102, direction: .random, gate: 0.35),
        .init(name: "Pas de géant", style: "Robōtariis", about: "Un colosse de métal qui avance",
              seq: "-12! 0~ 0 -12! 7/ 12", rate: .quarter, bpm: 90, program: 87, gate: 0.8),
        .init(name: "Circuit imprimé", style: "Robōtariis", about: "Tierces mineures en aller-retour sur deux octaves",
              seq: "0 3 6 9 12", bpm: 124, program: 98, octaves: 2, direction: .pingpong, gate: 0.3),
        .init(name: "Dernière transmission", style: "Robōtariis", about: "Trois chutes glissées, puis le silence",
              seq: "12/ -12 . 7/ -5 . 3/ -9 . 0~ 0 0 . . . .", bpm: 92, program: 52, gate: 0.6),
    ]

    static var everything: [LibraryPreset] { classics + all }

    static func pattern(_ p: LibraryPreset) -> Pattern {
        if let c = p.custom { return c }
        if p.style == "Classiques", let i = Presets.patterns.firstIndex(where: { $0.name == p.name }) {
            return Presets.patterns[i]
        }
        return p.pattern
    }
}
