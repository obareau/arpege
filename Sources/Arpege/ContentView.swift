import SwiftUI

struct ContentView: View {
    @ObservedObject var store: Store

    var body: some View {
        VStack(spacing: 0) {
            TopBar(store: store, live: store.live)
            Rectangle().fill(Theme.line).frame(height: 1)
            HStack(spacing: 0) {
                VStack(spacing: 8) {
                    PatternBar(store: store, live: store.live)
                    VStack(spacing: 2) {
                        StepNumbers(store: store, live: store.live)
                            .frame(height: 16)
                        SequenceGrid(store: store, live: store.live)
                            .frame(minHeight: 170)
                    }
                    StepLane(store: store, live: store.live, title: "vél", lane: .vel,
                             value: { Double($0.vel) / 127 },
                             set: { s, f in s.vel = max(1, Int((f * 127).rounded())) })
                        .frame(height: 46)
                    StepLane(store: store, live: store.live, title: "durée", lane: .gate,
                             value: { $0.gate },
                             set: { s, f in s.gate = max(0.05, f) })
                        .frame(height: 32)
                    StepLane(store: store, live: store.live, title: "proba", lane: .prob,
                             value: { $0.prob },
                             set: { s, f in s.prob = (f * 20).rounded() / 20 },
                             caption: { $0.prob < 1 ? "\(Int(($0.prob * 100).rounded()))%" : nil })
                        .frame(height: 32)
                        .help("Chance que le pas joue à chaque passage (glisser vers le bas pour la baisser)")
                    StepLane(store: store, live: store.live, title: "rafale", lane: .ratchet,
                             value: { Double($0.ratchet - 1) / Double(Step.maxRatchet - 1) },
                             set: { s, f in s.ratchet = 1 + Int((f * Double(Step.maxRatchet - 1)).rounded()) },
                             segments: Step.maxRatchet,
                             caption: { $0.ratchet > 1 ? "×\($0.ratchet)" : nil })
                        .frame(height: 32)
                        .help("Ratchet : nombre de notes en rafale dans le pas (1 à 4)")
                    LinkLane(store: store)
                        .frame(height: 22)
                    CondLane(store: store, live: store.live)
                        .frame(height: 22)
                    KeyboardHint(store: store, live: store.live)
                    PianoView(store: store, live: store.live)
                        .frame(height: 80)
                }
                .padding(14)
                Rectangle().fill(Theme.line).frame(width: 1)
                SidePanel(store: store)
                    .frame(width: 270)
            }
        }
        .background(Theme.bg)
        .preferredColorScheme(.dark)
        .tint(Theme.accent)
    }
}

// MARK: - Barre du haut

struct TopBar: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live
    @Local private var taps: [Date] = []

    var body: some View {
        HStack(spacing: 13) {
            Logo(playing: live.playing).fixedSize()

            Button(action: { store.seq.toggle() }) {
                ZStack {
                    Circle().fill(live.playing ? Theme.accent : Theme.panel)
                    Circle().stroke(Theme.accent, lineWidth: 1.5)
                    Image(systemName: live.playing ? "stop.fill" : "play.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(live.playing ? Theme.bg : Theme.accent)
                        .offset(x: live.playing ? 0 : 1.5)
                }
                .frame(width: 42, height: 42)
            }
            .buttonStyle(.plain)
            .help("Lecture / arrêt (barre d'espace)")

            FillButton(store: store, live: live)

            VStack(alignment: .leading, spacing: 2) {
                Text(Theme.spaced("tempo")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                if store.settings.clock == .external {
                    HStack(spacing: 8) {
                        Text(live.extBpm.map { String(format: "%.1f", $0) } ?? "—")
                            .font(Theme.mono(22, .bold))
                            .foregroundStyle(live.extBpm == nil ? Theme.dim : Theme.ink)
                            .frame(minWidth: 70, alignment: .leading)
                        Text("EXT")
                            .font(Theme.mono(10, .bold))
                            .foregroundStyle(Theme.bg)
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: 3)
                                .fill(live.extBpm == nil ? Theme.dim : Theme.accent))
                            .help(live.extBpm == nil ? "En attente d'horloge MIDI" : "Tempo reçu par l'horloge MIDI")
                    }
                    .frame(height: 28)
                } else {
                    HStack(spacing: 6) {
                        DragNumber(value: $store.settings.bpm, range: 30...300).fixedSize()
                        Button("TAP") { tap() }.fixedSize()
                            .buttonStyle(ArpButtonStyle(compact: true))
                            .help("Taper le tempo")
                    }
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(Theme.spaced("division")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                Seg(options: Rate.allCases, value: $store.settings.rate, label: { $0.rawValue })
                    .frame(minWidth: 216, maxWidth: 250)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(Theme.spaced("mesure")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                SignaturePicker(store: store).fixedSize()
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(Theme.spaced("touche")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                Seg(options: KeyMode.allCases, value: $store.settings.mode,
                    label: { $0.label }, help: { $0.help })
                    .frame(minWidth: 126, maxWidth: 150)
            }

            Spacer(minLength: 0)
            RootDisplay(store: store, live: live)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Color(hex: 0x0E0E0E))
    }

    private func tap() {
        let now = Date()
        taps = (taps + [now]).filter { now.timeIntervalSince($0) < 2.5 }
        guard taps.count >= 2 else { return }
        let gaps = zip(taps.dropFirst(), taps).map { $0.timeIntervalSince($1) }
        let avg = gaps.reduce(0, +) / Double(gaps.count)
        store.settings.bpm = min(300, max(30, (60 / avg).rounded()))
    }
}

/// « A R P È G E » avec une balise qui pulse en lecture.
struct Logo: View {
    let playing: Bool
    @Local private var pulse = false

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(Theme.accent)
                .frame(width: 9, height: 9)
                .shadow(color: Theme.accent, radius: playing ? (pulse ? 8 : 2) : 0)
                .opacity(playing ? (pulse ? 1 : 0.5) : 0.3)
                .animation(playing ? .easeInOut(duration: 0.5).repeatForever() : .default, value: pulse)
                .onAppear { pulse = true }
            HStack(spacing: 0) {
                Text("A R P ").foregroundStyle(Theme.ink)
                Text("È").foregroundStyle(Theme.accent)
                Text(" G E").foregroundStyle(Theme.ink)
            }
            .font(Theme.mono(17, .bold))
        }
    }
}

/// La touche tenue et la transposition qu'elle applique.
struct RootDisplay: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live

    var body: some View {
        let t = live.root - store.settings.refNote
        let chordMode = store.settings.playMode == .chord
        HStack(spacing: 14) {
            if chordMode {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Theme.spaced("accord")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                    Text(live.chord.isEmpty ? "—"
                         : Array(Set(live.chord)).sorted().map { NoteName.short($0) }.joined(separator: " "))
                        .font(Theme.mono(live.chord.count > 4 ? 13 : 18, .bold))
                        .foregroundStyle(live.chord.isEmpty ? Theme.dim : Theme.accent)
                        .lineLimit(1)
                        .frame(maxWidth: 260, alignment: .trailing)
                }
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Theme.spaced("ordre")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                    Text(store.settings.chordOrder.label)
                        .font(Theme.mono(12, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
                }
            } else {
            VStack(alignment: .trailing, spacing: 2) {
                Text(Theme.spaced("touche")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                Text(NoteName.name(live.root))
                    .font(Theme.mono(20, .bold))
                    .foregroundStyle(live.held.isEmpty ? Theme.ink : Theme.accent)
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text(Theme.spaced("transpo")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                Text(t == 0 ? "±0" : String(format: "%+d", t))
                    .font(Theme.mono(20, .bold))
                    .foregroundStyle(Theme.ink)
            }
            }
            if store.scaleOn {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Theme.spaced("gamme")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                    Text((store.settings.tonic < 0 ? NoteName.short(live.root) : NoteName.names[store.settings.tonic])
                         + " " + (Scales.scale(store.settings.scale).name.components(separatedBy: " · ").first ?? ""))
                        .font(Theme.mono(13, .bold))
                        .foregroundStyle(Theme.accent)
                        .lineLimit(1)
                        .frame(maxWidth: 220, alignment: .trailing)
                }
            }
            if store.settings.octaves > 1 {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Theme.spaced("oct")).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                    Text("\(live.octave + 1)/\(store.settings.octaves)")
                        .font(Theme.mono(20, .bold))
                        .foregroundStyle(Theme.ink)
                }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(minWidth: 180, alignment: .trailing)
    }
}

// MARK: - Motifs

struct PatternBar: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(0..<store.patterns.count, id: \.self) { i in
                    let on = i == store.settings.current
                    let playingHere = live.playing && live.pattern == i
                    let waiting = live.playing && on && !playingHere
                    Button(action: { store.settings.current = i }) {
                        HStack(spacing: 6) {
                            if playingHere { Text("▶").font(Theme.mono(8)).foregroundStyle(Theme.accent) }
                            Text(String(UnicodeScalar(65 + i)!)).font(Theme.mono(11, .bold))
                            Text(store.patterns[i].name).font(Theme.mono(10)).lineLimit(1)
                            if waiting { Text("…").font(Theme.mono(10, .bold)).foregroundStyle(Theme.accent) }
                        }
                    }
                    .buttonStyle(ArpButtonStyle(active: on, compact: true))
                    .help(waiting ? "En attente : prendra le relais à la fin du motif en cours"
                                  : "Motif \(String(UnicodeScalar(65 + i)!)) — touches 1 à 8 de la rangée des chiffres")
                }
                Spacer()
                LibraryPicker(store: store)
            }
            ChainBar(store: store, live: live)
            HStack(spacing: 8) {
                PatternName(store: store)

                Label2(text: "pas", width: 26)
                DragNumber(value: Binding(get: { Double(store.current.length) },
                                          set: { store.current.length = Int($0) }),
                           range: 1...Double(Pattern.maxSteps), size: 14)
                    .fixedSize()

                Spacer(minLength: 0)
                MutateControls(store: store)
                EuclidButton(store: store).fixedSize()
                Group {
                    Button("◀") { store.shift(-1) }.help("Décaler à gauche")
                    Button("▶") { store.shift(1) }.help("Décaler à droite")
                    Button("−1") { store.transpose(-1) }.help("Descendre d'un demi-ton")
                    Button("+1") { store.transpose(1) }.help("Monter d'un demi-ton")
                    IconButton(symbol: "shuffle", help: "Hasard : motif aléatoire (penta mineure)") { store.randomize() }
                    IconButton(symbol: "trash", help: "Effacer le motif") { store.clear() }
                    IconButton(symbol: "doc.on.doc", help: "Copier le motif") { store.copy() }
                    IconButton(symbol: "doc.on.clipboard", help: "Coller le motif copié") { store.paste() }.disabled(store.clipboard == nil)
                    Button("↺") { store.resetPattern() }.help("Revenir au motif d'origine")
                }
                .buttonStyle(ArpButtonStyle(compact: true))
                .fixedSize()
                MIDIExportButton(store: store).fixedSize()
            }
        }
    }
}

struct KeyboardHint: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live

    var body: some View {
        HStack(spacing: 10) {
            Text(Theme.spaced("clavier"))
                .font(Theme.mono(8, .bold)).foregroundStyle(Theme.accent)
            Text("Q S D F G H J K L M = blanches · Z E T Y U O P = noires · W / X = octave (\(NoteName.name(12 * (store.kbOctave + 2)))) · espace = lecture · V tenu = Fill")
                .font(Theme.mono(9))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .layoutPriority(-1)
            Spacer()
            if store.settings.playMode == .chord && store.settings.mode == .latch {
                Text("souris : un clic sur le piano ajoute ou retire une note de l'accord")
                    .font(Theme.mono(9)).foregroundStyle(Theme.accent).lineLimit(1)
                if !live.chord.isEmpty {
                    Button("Vider l'accord") { store.seq.releaseAll() }
                        .buttonStyle(ArpButtonStyle(compact: true))
                }
            } else if store.settings.mode == .latch && !live.held.isEmpty {
                Button("Libérer") { store.seq.releaseAll() }
                    .buttonStyle(ArpButtonStyle(compact: true))
            }
        }
    }
}

// MARK: - Panneau de droite

struct SidePanel: View {
    @ObservedObject var store: Store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "jeu")
                HStack {
                    Label2(text: "mode")
                    Seg(options: PlayMode.allCases, value: $store.settings.playMode,
                        label: { $0.label }, help: { $0.help })
                }
                if store.settings.playMode == .chord { ChordSection(store: store) }
                HStack { Label2(text: "sens"); Seg(options: Direction.allCases, value: $store.settings.direction,
                                                    label: { $0.rawValue }, help: { $0.label }) }
                HStack { Label2(text: "octaves"); Seg(options: [1, 2, 3, 4], value: $store.settings.octaves,
                                                       label: { "\($0)" }) }
                ArpSlider(label: "swing", value: $store.settings.swing)
                HStack {
                    Label2(text: "relance")
                    Seg(options: [true, false], value: $store.settings.retrig,
                        label: { $0 ? "Oui" : "Non" },
                        help: { $0 ? "Chaque nouvelle touche repart du pas 1" : "La séquence continue, seule la hauteur change" })
                }
                HStack {
                    Label2(text: "neutre")
                    ArpMenu(title: NoteName.name(store.settings.refNote),
                            items: (36...84).map { n in (NoteName.name(n), { store.settings.refNote = n }) },
                            selected: NoteName.name(store.settings.refNote))
                }
                .help("La touche qui joue le motif tel qu'il est écrit (aucune transposition)")

                SectionHeader(title: "gamme")
                HStack { Label2(text: "gamme"); ScalePicker(store: store) }
                HStack {
                    Label2(text: "tonique")
                    ArpMenu(title: store.settings.tonic < 0 ? "Suit la touche" : NoteName.names[store.settings.tonic],
                            items: [("Suit la touche", { store.settings.tonic = -1 })]
                                + (0..<12).map { i in (NoteName.names[i], { store.settings.tonic = i }) })
                }
                .help("Tonique fixe : tout reste dans la gamme, quelle que soit la touche. « Suit la touche » : la touche jouée devient la tonique.")
                .opacity(store.scaleOn ? 1 : 0.4)
                .disabled(!store.scaleOn)
                if store.scaleOn {
                    HStack(spacing: 8) {
                        Dots(mask: Scales.scale(store.settings.scale).mask)
                        Text("\(Scales.scale(store.settings.scale).steps.count) notes · les autres sont ramenées sur la plus proche")
                            .font(Theme.mono(9)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                SectionHeader(title: "horloge midi")
                ClockSection(store: store, live: store.live)

                SectionHeader(title: "son interne")
                HStack {
                    Label2(text: "synthé")
                    Seg(options: [true, false], value: $store.settings.synthOn, label: { $0 ? "Actif" : "Muet" })
                }
                HStack {
                    Label2(text: "timbre")
                    ArpMenu(title: Presets.programs.first { $0.0 == store.settings.program }?.1 ?? "GM \(store.settings.program)",
                            items: Presets.programs.map { p in (p.1, { store.settings.program = p.0 }) },
                            selected: Presets.programs.first { $0.0 == store.settings.program }?.1)
                }
                ArpSlider(label: "volume", value: $store.settings.volume)
                ArpSlider(label: "réverbe", value: $store.settings.reverb)

                SectionHeader(title: "midi")
                HStack {
                    Label2(text: "entrée")
                    ArpMenu(title: store.settings.midiIn.isEmpty ? "Toutes les sources" : store.settings.midiIn,
                            items: [("Toutes les sources", { store.settings.midiIn = "" })]
                                + store.sources.map { s in (s, { store.settings.midiIn = s }) },
                            selected: store.settings.midiIn.isEmpty ? "Toutes les sources" : store.settings.midiIn)
                }
                HStack {
                    Label2(text: "canal in")
                    ArpMenu(title: store.settings.inChannel == 0 ? "Tous" : "\(store.settings.inChannel)",
                            items: [("Tous", { store.settings.inChannel = 0 })]
                                + (1...16).map { c in ("\(c)", { store.settings.inChannel = c }) })
                }
                HStack {
                    Label2(text: "sortie")
                    ArpMenu(title: store.settings.midiOut.isEmpty ? "Port virtuel seul" : store.settings.midiOut,
                            items: [("Port virtuel seul", { store.settings.midiOut = "" })]
                                + store.destinations.map { d in (d, { store.settings.midiOut = d }) },
                            selected: store.settings.midiOut.isEmpty ? "Port virtuel seul" : store.settings.midiOut)
                }
                HStack {
                    Label2(text: "canal out")
                    ArpMenu(title: "\(store.settings.outChannel)",
                            items: (1...16).map { c in ("\(c)", { store.settings.outChannel = c }) })
                }
                Text("Le port virtuel « Arpège » apparaît comme entrée MIDI dans Logic, Ableton, etc.")
                    .font(Theme.mono(9))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Rafraîchir les ports") { store.refreshPorts() }
                    .buttonStyle(ArpButtonStyle(compact: true))

                SectionHeader(title: "astuce")
                Text("Clique dans la grille pour poser une note, reclique pour éteindre le pas, glisse pour peindre. Joue une touche : tout le motif suit.")
                    .font(Theme.mono(9))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
        }
        .background(Color(hex: 0x0D0D0D))
    }
}

/// Nom du motif : simple texte, modifiable seulement après un double-clic.
/// Ainsi aucun champ ne capte le clavier de l'ordi pendant qu'on joue.
struct PatternName: View {
    @ObservedObject var store: Store
    @Local private var editing = false
    @FocusState private var focused: Bool

    var body: some View {
        Group {
            if editing {
                TextField("Nom", text: Binding(get: { store.current.name },
                                               set: { store.current.name = $0 }))
                    .textFieldStyle(.plain)
                    .focused($focused)
                    .onSubmit { finish() }
                    .onAppear { DispatchQueue.main.async { focused = true } }
                    .onChange(of: focused) { f in if !f { editing = false } }
                    .onExitCommand { finish() }
            } else {
                HStack {
                    Text(store.current.name.isEmpty ? "Sans nom" : store.current.name)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("✎").font(Theme.mono(10)).foregroundStyle(Theme.dim)
                }
                .contentShape(Rectangle())
                .onTapGesture(count: 2) { editing = true }
                .help("Double-clic pour renommer")
            }
        }
        .font(Theme.mono(13, .bold))
        .foregroundStyle(Theme.ink)
        .frame(minWidth: 90, idealWidth: 150, maxWidth: 150)
        .layoutPriority(1)
        .padding(.horizontal, 6)
        .frame(height: 24)
        .background(RoundedRectangle(cornerRadius: 4).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(editing ? Theme.accent : Theme.line))
    }

    private func finish() {
        focused = false
        editing = false
        Focus.clear()
    }
}

struct ClockSection: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label2(text: "source")
                Seg(options: ClockSource.allCases, value: $store.settings.clock,
                    label: { $0.label }, help: { $0.help })
            }
            if store.settings.clock == .internal {
                HStack {
                    Label2(text: "envoyer")
                    Seg(options: [true, false], value: $store.settings.sendClock,
                        label: { $0 ? "Oui" : "Non" },
                        help: { $0 ? "Envoie horloge + start/stop sur la sortie MIDI : les autres machines suivent Arpège"
                                   : "Pas d'horloge envoyée" })
                }
            } else {
                HStack(spacing: 6) {
                    Circle()
                        .fill(live.extBpm == nil ? Theme.dim : Theme.accent)
                        .frame(width: 7, height: 7)
                    Text(live.extBpm.map { String(format: "%.1f BPM reçus", $0) } ?? "En attente d'horloge…")
                        .font(Theme.mono(10))
                        .foregroundStyle(live.extBpm == nil ? Theme.muted : Theme.ink)
                }
                Text("Start / Stop de l'appareil maître lancent et arrêtent Arpège. Une touche jouée part sur le prochain pas. L'horloge est lue sur l'entrée MIDI choisie plus bas.")
                    .font(Theme.mono(9))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// La chaîne : A A B C… jouée en boucle, un passage complet par motif.
struct ChainBar: View {
    @ObservedObject var store: Store
    @ObservedObject var live: Live

    private func letter(_ i: Int) -> String { String(UnicodeScalar(65 + i)!) }

    var body: some View {
        let chain = store.settings.chain
        let on = store.settings.chainOn && !chain.isEmpty
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Theme.spaced("chaîne"))
                    .font(Theme.mono(9, .bold))
                    .foregroundStyle(on ? Theme.accent : Theme.ink)
                Seg(options: [true, false], value: $store.settings.chainOn,
                    label: { $0 ? "On" : "Off" },
                    help: { $0 ? "Joue la chaîne en boucle (l'éditeur suit le motif qui joue)" : "Joue le motif choisi" })
                    .frame(width: 76)
                    .disabled(chain.isEmpty)
                    .opacity(chain.isEmpty ? 0.4 : 1)
            }
            .fixedSize()

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        if chain.isEmpty {
                            Text("Vide : ajoute des motifs avec « + motif » pour les jouer à la suite (ex. A A B C)")
                                .font(Theme.mono(10)).foregroundStyle(Theme.muted)
                                .padding(.leading, 4)
                        }
                        ForEach(Array(chain.enumerated()), id: \.offset) { k, i in
                            if k > 0 {
                                Text("›").font(Theme.mono(12, .bold)).foregroundStyle(Theme.muted)
                            }
                            ChainSlot(index: k, letter: letter(i),
                                      name: store.patterns[min(i, store.patterns.count - 1)].name,
                                      playing: on && live.playing && live.chainPos == k,
                                      dimmed: !on,
                                      remove: { store.chainRemove(at: k) })
                                .id(k)
                        }
                        if !chain.isEmpty {
                            Text("↻").font(Theme.mono(13, .bold))
                                .foregroundStyle(on ? Theme.accent : Theme.muted)
                                .help("La chaîne repart au début")
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onChange(of: live.chainPos) { k in
                    if on { withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(k, anchor: .center) } }
                }
            }

            VStack(spacing: 4) {
                ArpMenu(title: "+ motif",
                        items: (0..<store.patterns.count).map { i in
                            ("\(letter(i)) · \(store.patterns[i].name)", { store.chainAppend(i) })
                        },
                        selected: "")
                    .frame(width: 96)
                Button("Vider") { store.settings.chain = []; store.settings.chainOn = false }
                    .buttonStyle(ArpButtonStyle(compact: true))
                    .frame(width: 96)
                    .disabled(chain.isEmpty)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x111111)))
        .overlay(RoundedRectangle(cornerRadius: 6)
            .stroke(on ? Theme.accent.opacity(0.6) : Theme.line, lineWidth: 1))
    }
}

/// Une case de la chaîne : sa place, la lettre du motif, son nom.
struct ChainSlot: View {
    let index: Int
    let letter: String
    let name: String
    let playing: Bool
    let dimmed: Bool
    let remove: () -> Void
    @Local private var hover = false

    var body: some View {
        Button(action: remove) {
            VStack(spacing: 1) {
                Text("\(index + 1)")
                    .font(Theme.mono(8))
                    .foregroundStyle(playing ? Theme.bg.opacity(0.7) : Theme.muted)
                Text(hover ? "×" : letter)
                    .font(Theme.mono(15, .bold))
                Text(name)
                    .font(Theme.mono(8))
                    .lineLimit(1)
                    .foregroundStyle(playing ? Theme.bg.opacity(0.8) : Theme.muted)
            }
            .frame(width: 54, height: 46)
            .foregroundStyle(playing ? Theme.bg : (dimmed ? Theme.muted : Theme.ink))
            .background(RoundedRectangle(cornerRadius: 4).fill(playing ? Theme.accent : Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 4)
                .stroke(playing ? Theme.accent : (hover ? Theme.accent.opacity(0.6) : Theme.line), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help("Place \(index + 1) : motif \(letter). Clic pour le retirer de la chaîne")
    }
}

/// Clic : enregistre un .mid. Glisser : dépose le clip dans Ableton Live,
/// Logic, le Finder… (le DAW en fait directement un clip MIDI).
struct MIDIExportButton: View {
    @ObservedObject var store: Store

    var body: some View {
        let chain = store.settings.chainOn && !store.settings.chain.isEmpty
        HStack(spacing: 5) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Theme.bg.opacity(0.6))
            Text(chain ? "⤓ CHAÎNE .MID" : "⤓ .MID")
                .font(Theme.mono(10, .bold))
                .foregroundStyle(Theme.bg)
        }
        .padding(.horizontal, 8)
        .frame(height: 22)
        .background(RoundedRectangle(cornerRadius: 4).fill(Theme.accent))
        .contentShape(Rectangle())
        .onTapGesture { store.exportMIDI() }
        .onDrag {
            guard let url = store.clipFile() else { return NSItemProvider() }
            return NSItemProvider(contentsOf: url) ?? NSItemProvider()
        }
        .help("Clic : enregistrer en fichier MIDI.  Glisser : déposer le clip dans Ableton Live, Logic ou le Finder.")
    }
}

/// Choix de la mesure : préréglages, ou numérateur et dénominateur libres.
struct SignaturePicker: View {
    @ObservedObject var store: Store
    @Local private var open = false

    var body: some View {
        Button(action: { open.toggle() }) {
            HStack(spacing: 4) {
                Text(store.settings.signature).font(Theme.mono(14, .bold)).foregroundStyle(Theme.ink)
                Text("▾").font(Theme.mono(10)).foregroundStyle(Theme.accent)
            }
            .padding(.horizontal, 8)
            .frame(minWidth: 64, minHeight: 26)
            .background(RoundedRectangle(cornerRadius: 4).fill(Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(open ? Theme.accent : Theme.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Mesure : découpe la grille en temps et en mesures, et s'écrit dans l'export MIDI")
        .popover(isPresented: $open, arrowEdge: .bottom) { panel }
    }

    private var panel: some View {
        let st = store.settings
        let bar = st.stepsPerBar
        let whole = abs(bar - bar.rounded()) < 1e-6
        return VStack(alignment: .leading, spacing: 10) {
            Text(Theme.spaced("mesure")).font(Theme.mono(9, .bold)).foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 4) {
                ForEach(0..<Settings.signaturePresets.count, id: \.self) { r in
                    HStack(spacing: 4) {
                        ForEach(0..<Settings.signaturePresets[r].count, id: \.self) { k in
                            let (n, d) = Settings.signaturePresets[r][k]
                            let on = st.sigNum == n && st.sigDen == d
                            Button("\(n)/\(d)") { store.settings.sigNum = n; store.settings.sigDen = d }
                                .buttonStyle(ArpButtonStyle(active: on, compact: true))
                                .frame(width: 52)
                        }
                    }
                }
            }
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("temps").font(Theme.mono(9)).foregroundStyle(Theme.muted)
                    DragNumber(value: Binding(get: { Double(store.settings.sigNum) },
                                              set: { store.settings.sigNum = Int($0) }),
                               range: Double(Settings.sigNumRange.lowerBound)...Double(Settings.sigNumRange.upperBound),
                               size: 16)
                }
                Text("/").font(Theme.mono(18, .bold)).foregroundStyle(Theme.muted).padding(.top, 12)
                VStack(alignment: .leading, spacing: 2) {
                    Text("valeur").font(Theme.mono(9)).foregroundStyle(Theme.muted)
                    DragNumber(value: Binding(get: { Double(store.settings.sigDen) },
                                              set: { store.settings.sigDen = Int($0) }),
                               range: Double(Settings.sigDenRange.lowerBound)...Double(Settings.sigDenRange.upperBound),
                               size: 16)
                }
            }
            Text(whole
                 ? "1 mesure = \(Int(bar.rounded())) pas en \(st.rate.rawValue)" + (st.compound ? " · temps groupés par 3" : "")
                 : String(format: "1 mesure = %.2f pas en %@ : les barres tombent au pas le plus proche", bar, st.rate.rawValue))
                .font(Theme.mono(10)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Button("Motif = 1 mesure (\(min(32, max(1, Int(bar.rounded())))) pas)") {
                store.setLength(min(32, max(1, Int(bar.rounded()))))
            }
            .buttonStyle(ArpButtonStyle(compact: true))
            .disabled(bar.rounded() > 32)
            .help(bar.rounded() > 32 ? "Une mesure dépasse 32 pas : choisir une division plus longue" : "Règle la longueur du motif sur une mesure")
        }
        .padding(14)
        .frame(width: 360)
        .background(Theme.bg)
    }
}

/// Réglages du mode accord, dans le panneau JEU.
struct ChordSection: View {
    @ObservedObject var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Label2(text: "ordre"); ChordOrderPicker(store: store) }
            HStack {
                Label2(text: "grille")
                Seg(options: ChordGrid.allCases, value: $store.settings.chordGrid,
                    label: { $0.label }, help: { $0.help })
            }
            HStack {
                Label2(text: "côté oct.")
                Seg(options: OctDir.allCases, value: $store.settings.chordOctDir,
                    label: { $0.label }, help: { $0.help })
            }
            .help("De quel côté s'ajoutent les octaves réglées plus bas")
            HStack {
                Label2(text: "répéter")
                Seg(options: [1, 2, 3, 4], value: $store.settings.chordRepeat,
                    label: { "×\($0)" }, help: { "Chaque note de l'accord jouée \($0) fois" })
            }
            Text(store.settings.chordGrid.help)
                .font(Theme.mono(9)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Choix de l'ordre de jeu de l'accord : par familles, avec un exemple.
struct ChordOrderPicker: View {
    @ObservedObject var store: Store
    @Local private var open = false

    var body: some View {
        Button(action: { open.toggle() }) {
            HStack {
                Text(store.settings.chordOrder.label).font(Theme.mono(10, .bold))
                    .foregroundStyle(Theme.accent).lineLimit(1)
                Spacer(minLength: 4)
                Text("▾").font(Theme.mono(10)).foregroundStyle(Theme.accent)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 24)
            .background(RoundedRectangle(cornerRadius: 4).fill(open ? Theme.accent.opacity(0.14) : Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(open ? Theme.accent : Theme.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(store.settings.chordOrder.help)
        .popover(isPresented: $open, arrowEdge: .leading) { list }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(Theme.spaced("ordre de l'accord")).font(Theme.mono(9, .bold)).foregroundStyle(Theme.accent)
                Text("Exemples sur un accord de 4 notes, de la plus grave (1) à la plus aiguë (4) ; ' = octave au-dessus")
                    .font(Theme.mono(9)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(ChordOrder.families, id: \.0) { fam in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(fam.0.uppercased()).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                            .padding(.top, 4)
                        ForEach(fam.1) { o in
                            let on = o == store.settings.chordOrder
                            Button(action: { store.settings.chordOrder = o }) {
                                HStack {
                                    Text(o.label).font(Theme.mono(11, on ? .bold : .regular))
                                        .foregroundStyle(on ? Theme.bg : Theme.ink)
                                    Spacer()
                                    Text(o.example).font(Theme.mono(10))
                                        .foregroundStyle(on ? Theme.bg.opacity(0.8) : Theme.muted)
                                }
                                .padding(.horizontal, 8)
                                .frame(height: 24)
                                .background(RoundedRectangle(cornerRadius: 4).fill(on ? Theme.accent : Color.clear))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help(o.help)
                        }
                    }
                }
            }
            .padding(14)
        }
        .frame(width: 480, height: 560)
        .background(Theme.bg)
    }
}
