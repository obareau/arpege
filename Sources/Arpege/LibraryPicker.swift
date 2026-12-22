import SwiftUI

/// Fenêtre de la bibliothèque : les styles à gauche, leurs motifs à droite.
/// Un clic charge le motif dans le motif affiché ; on peut écouter en lecture
/// et passer d'un motif à l'autre sans fermer. En haut, les motifs perso.
struct LibraryPicker: View {
    @ObservedObject var store: Store
    @Local private var open = false
    @Local private var style = "Disco de Munich"
    @Local private var userSide = false            // la colonne de droite montre un style perso
    @Local private var editor: PresetEditor.Draft? = nil
    @Local private var confirmDelete: UUID? = nil
    @Local private var renaming: String? = nil
    @Local private var message: String? = nil

    private var total: Int { Library.everything.count + store.userPresets.count }
    private var slot: String { String(UnicodeScalar(65 + store.settings.current)!) }

    var body: some View {
        Button(action: { open.toggle() }) {
            HStack(spacing: 6) {
                Image(systemName: "square.grid.3x3.fill").font(.system(size: 10, weight: .bold))
                Text("BIBLIOTHÈQUE").font(Theme.mono(10, .bold))
                Text("\(total)").font(Theme.mono(9)).opacity(0.7)
            }
            .foregroundStyle(open ? Theme.bg : Theme.accent)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(RoundedRectangle(cornerRadius: 4).fill(open ? Theme.accent : Theme.accent.opacity(0.12)))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.accent, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Bibliothèque : \(total) motifs, dont les tiens, à charger dans le motif affiché")
        .popover(isPresented: $open, arrowEdge: .bottom) { panel }
    }

    private var panel: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Theme.line).frame(height: 1)
            HStack(spacing: 0) {
                sidebar
                Rectangle().fill(Theme.line).frame(width: 1)
                if let d = editor {
                    PresetEditor(store: store, draft: d, styles: store.userStyles,
                                 cancel: { editor = nil },
                                 done: { st in editor = nil; style = st; userSide = true })
                } else {
                    list
                }
            }
        }
        .frame(width: 800, height: 600)
        .background(Theme.bg)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(Theme.spaced("bibliothèque")).font(Theme.mono(10, .bold)).foregroundStyle(Theme.accent)
            Text("charge dans le motif \(slot)").font(Theme.mono(10)).foregroundStyle(Theme.muted)
            Spacer()
            Text("avec tempo, division, timbre").font(Theme.mono(9)).foregroundStyle(Theme.muted)
            Seg(options: [true, false], value: $store.settings.libStyle,
                label: { $0 ? "Oui" : "Non" },
                help: { $0 ? "Le motif règle aussi tempo, division, sens, octaves, swing et timbre"
                           : "Ne charge que les notes" })
                .frame(width: 84)
            Button("Annuler") { store.undoLoad() }
                .buttonStyle(ArpButtonStyle(compact: true))
                .disabled(store.libUndo == nil)
                .help("Revenir au motif et aux réglages d'avant le chargement")
        }
        .padding(12)
    }

    private func styleButton(_ name: String, count: Int, user: Bool) -> some View {
        let on = name == style && userSide == user && editor == nil
        return Button(action: { style = name; userSide = user; editor = nil; confirmDelete = nil; renaming = nil }) {
            HStack {
                Text(name).font(Theme.mono(11, on ? .bold : .regular)).lineLimit(1)
                Spacer()
                Text("\(count)").font(Theme.mono(9)).opacity(0.6)
            }
            .foregroundStyle(on ? Theme.bg : Theme.ink)
            .padding(.horizontal, 10)
            .frame(height: 26)
            .background(RoundedRectangle(cornerRadius: 4).fill(on ? Theme.accent : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("MES MOTIFS").font(Theme.mono(8, .bold)).foregroundStyle(Theme.accent).padding(.horizontal, 10)
            Button(action: {
                editor = .init(id: nil, name: store.current.name,
                               style: userSide ? style : (store.userStyles.first ?? UserPreset.defaultStyle),
                               about: "", withSettings: true)
            }) {
                Text("＋ Enregistrer le motif \(slot)")
                    .font(Theme.mono(10, .bold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(ArpButtonStyle(prominent: true, compact: true))
            .help("Range le motif affiché (et, si tu veux, ses réglages) dans tes motifs perso")
            .padding(.vertical, 4)
            if store.userStyles.isEmpty {
                Text("Aucun pour l'instant").font(Theme.mono(9)).foregroundStyle(Theme.muted)
                    .padding(.horizontal, 10).padding(.vertical, 4)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(store.userStyles, id: \.self) { st in
                        styleButton(st, count: store.userPresets.filter { $0.style == st }.count, user: true)
                    }
                }
            }
            .frame(maxHeight: 150)
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 4) {
                Button("Importer") { message = store.importUserPresets() }
                    .help("Ajouter des motifs depuis un fichier exporté par Arpège")
                Button("Tout exporter") { store.exportUserPresets(style: nil) }
                    .disabled(store.userPresets.isEmpty)
                    .help("Enregistrer tous tes motifs perso dans un fichier, pour les sauvegarder ou les partager")
            }
            .buttonStyle(ArpButtonStyle(compact: true))
            .padding(.vertical, 4)
            if let m = message {
                Text(m).font(Theme.mono(9)).foregroundStyle(Theme.accent).padding(.horizontal, 10)
            }

            Rectangle().fill(Theme.line).frame(height: 1).padding(.vertical, 6)
            Text("BIBLIOTHÈQUE").font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted).padding(.horizontal, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Library.styles, id: \.name) { st in
                        styleButton(st.name, count: Library.everything.filter { $0.style == st.name }.count, user: false)
                    }
                }
            }
        }
        .padding(8)
        .frame(width: 230)
    }

    private var list: some View {
        let presets: [LibraryPreset] = userSide
            ? store.userPresets.filter { $0.style == style }.map(\.asLibrary)
            : Library.everything.filter { $0.style == style }
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                if userSide, let r = renaming {
                    TextField("Nom du style", text: Binding(get: { r }, set: { renaming = $0 }))
                        .textFieldStyle(.plain).font(Theme.mono(11, .bold)).foregroundStyle(Theme.ink)
                        .padding(4).background(RoundedRectangle(cornerRadius: 3).stroke(Theme.accent))
                        .onSubmit { store.renameUserStyle(style, to: r); style = r; renaming = nil }
                    Button("OK") { store.renameUserStyle(style, to: r); style = r; renaming = nil }
                        .buttonStyle(ArpButtonStyle(compact: true))
                } else {
                    Text(userSide ? "Tes motifs · \(style)" : (Library.styles.first { $0.name == style }?.about ?? ""))
                        .font(Theme.mono(10)).foregroundStyle(Theme.muted).lineLimit(1)
                    Spacer()
                    if userSide && !presets.isEmpty {
                        Button("Renommer le style") { renaming = style }
                            .buttonStyle(ArpButtonStyle(compact: true))
                        Button("Exporter ce style") { store.exportUserPresets(style: style) }
                            .buttonStyle(ArpButtonStyle(compact: true))
                    }
                }
            }
            .padding(.horizontal, 12).padding(.top, 10).padding(.bottom, 6)
            if userSide && presets.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tes motifs perso apparaîtront ici.").font(Theme.mono(11, .bold)).foregroundStyle(Theme.ink)
                    Text("Compose un motif, puis « ＋ Enregistrer le motif \(slot) ». Range-le dans un style à toi (par exemple « Live du samedi »), ajoute une description, et garde ou non son tempo, sa division et son timbre.")
                        .font(Theme.mono(10)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                Spacer()
            } else {
                ScrollViewReader { reader in
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(presets) { p in
                                if let uid = p.userID {
                                    HStack(spacing: 6) {
                                        PresetRow(preset: p, loaded: store.libLoaded == p.id) { store.load(p) }
                                        userActions(uid)
                                    }
                                } else {
                                    PresetRow(preset: p, loaded: store.libLoaded == p.id) { store.load(p) }
                                }
                            }
                        }
                        .padding(.horizontal, 8).padding(.bottom, 8)
                    }
                    .id(style)   // chaque style repart du haut de sa liste…
                    .onAppear {  // … sauf si le motif chargé s'y trouve
                        if let l = store.libLoaded, presets.contains(where: { $0.id == l }) { reader.scrollTo(l, anchor: .center) }
                    }
                }
            }
        }
    }

    @ViewBuilder private func userActions(_ id: UUID) -> some View {
        if confirmDelete == id {
            VStack(spacing: 4) {
                Text("Supprimer ?").font(Theme.mono(9, .bold)).foregroundStyle(Theme.accent)
                HStack(spacing: 4) {
                    Button("Oui") {
                        store.deleteUserPreset(id); confirmDelete = nil
                        if !store.userStyles.contains(style) { userSide = false; style = "Disco de Munich" }
                    }
                    .buttonStyle(ArpButtonStyle(prominent: true, compact: true))
                    Button("Non") { confirmDelete = nil }.buttonStyle(ArpButtonStyle(compact: true))
                }
            }
            .frame(width: 96)
        } else {
            VStack(spacing: 4) {
                Button("Modifier") {
                    guard let u = store.userPresets.first(where: { $0.id == id }) else { return }
                    editor = .init(id: id, name: u.name, style: u.style, about: u.about, withSettings: u.withSettings)
                }
                .help("Changer le nom, le style, la description")
                Button("← Motif \(slot)") { store.overwriteUserPreset(id) }
                    .help("Remplacer ce motif perso par le motif affiché (et les réglages du moment)")
                Button("Supprimer") { confirmDelete = id }
            }
            .buttonStyle(ArpButtonStyle(compact: true))
            .frame(width: 96)
        }
    }
}

/// Formulaire pour enregistrer ou modifier un motif perso.
struct PresetEditor: View {
    struct Draft: Equatable {
        var id: UUID?
        var name: String
        var style: String
        var about: String
        var withSettings: Bool
    }

    @ObservedObject var store: Store
    @Local var draft: Draft
    let styles: [String]
    let cancel: () -> Void
    let done: (String) -> Void
    @FocusState private var focus: Bool

    init(store: Store, draft: Draft, styles: [String], cancel: @escaping () -> Void, done: @escaping (String) -> Void) {
        self.store = store
        self._draft = Local(wrappedValue: draft)
        self.styles = styles
        self.cancel = cancel
        self.done = done
    }

    private func field(_ title: String, _ text: Binding<String>, _ prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title.uppercased()).font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
            TextField(prompt, text: text)
                .textFieldStyle(.plain)
                .font(Theme.mono(12))
                .foregroundStyle(Theme.ink)
                .padding(7)
                .background(RoundedRectangle(cornerRadius: 4).fill(Theme.panel))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.line))
        }
    }

    var body: some View {
        let p = store.current
        let st = store.settings
        VStack(alignment: .leading, spacing: 12) {
            Text(draft.id == nil ? "ENREGISTRER LE MOTIF \(String(UnicodeScalar(65 + st.current)!))" : "MODIFIER LE MOTIF PERSO")
                .font(Theme.mono(10, .bold)).foregroundStyle(Theme.accent)
            if draft.id == nil {
                HStack(spacing: 12) {
                    MiniPattern(pattern: p, lit: true).frame(width: 180, height: 44)
                    Text("\(p.length) pas · \(st.rate.rawValue) · \(Int(st.bpm)) bpm\n"
                         + (Presets.programs.first { $0.0 == st.program }?.1 ?? ""))
                        .font(Theme.mono(10)).foregroundStyle(Theme.muted)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("NOM").font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                TextField("Nom du motif", text: $draft.name)
                    .textFieldStyle(.plain)
                    .font(Theme.mono(12, .bold))
                    .foregroundStyle(Theme.ink)
                    .padding(7)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Theme.panel))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.accent))
                    .focused($focus)
            }
            field("Style", $draft.style, "Mes motifs")
            if !styles.isEmpty {
                HStack(spacing: 4) {
                    ForEach(styles.prefix(6), id: \.self) { s in
                        Button(s) { draft.style = s }
                            .buttonStyle(ArpButtonStyle(active: s == draft.style, compact: true))
                    }
                }
            }
            field("Description", $draft.about, "Ce qu'il évoque, où tu l'utilises…")
            HStack {
                Text("RÉGLAGES").font(Theme.mono(8, .bold)).foregroundStyle(Theme.muted)
                Seg(options: [true, false], value: $draft.withSettings,
                    label: { $0 ? "Avec" : "Notes seules" },
                    help: { $0 ? "Garde aussi tempo, division, sens, octaves, swing et timbre"
                               : "Ne garde que les notes" })
                    .frame(width: 180)
            }
            Spacer()
            HStack {
                Button("Annuler", action: cancel).buttonStyle(ArpButtonStyle(compact: true))
                Spacer()
                Button(draft.id == nil ? "Enregistrer" : "Valider") { commit() }
                    .buttonStyle(ArpButtonStyle(prominent: true))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .onAppear { DispatchQueue.main.async { focus = true } }
        .onSubmit { commit() }
    }

    private func commit() {
        Focus.clear()
        let style = draft.style.trimmingCharacters(in: .whitespaces).isEmpty ? UserPreset.defaultStyle : draft.style
        if let id = draft.id {
            store.editUserPreset(id, name: draft.name, style: style, about: draft.about, withSettings: draft.withSettings)
        } else {
            store.saveUserPreset(name: draft.name, style: style, about: draft.about, withSettings: draft.withSettings)
        }
        done(style.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

struct PresetRow: View {
    let preset: LibraryPreset
    let loaded: Bool
    let action: () -> Void
    @Local private var hover = false

    private var details: String {
        guard preset.style != "Classiques" else { return "\(Library.pattern(preset).length) pas" }
        let prog = Presets.programs.first { $0.0 == preset.program }?.1 ?? ""
        let p = Library.pattern(preset)
        let own = [("vél", p.lanes.vel), ("durée", p.lanes.gate), ("proba", p.lanes.prob), ("rafale", p.lanes.ratchet)]
            .filter { $0.1 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: ", ")
        var d = "\(p.length) pas" + (own.isEmpty ? "" : " (\(own))") + " · \(preset.rate.rawValue) · \(Int(preset.bpm)) bpm · \(prog)"
        if preset.octaves > 1 { d += " · \(preset.octaves) oct." }
        if preset.direction != .forward { d += " · \(preset.direction.rawValue)" }
        return d
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                MiniPattern(pattern: Library.pattern(preset), lit: loaded)
                    .frame(width: 150, height: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text(preset.name).font(Theme.mono(12, .bold))
                        .foregroundStyle(loaded ? Theme.accent : Theme.ink)
                    Text(preset.about).font(Theme.mono(10)).foregroundStyle(Theme.ink.opacity(0.8))
                        .lineLimit(1)
                    Text(details).font(Theme.mono(9)).foregroundStyle(Theme.muted).lineLimit(1)
                }
                Spacer()
                if loaded { Text("chargé").font(Theme.mono(9, .bold)).foregroundStyle(Theme.accent) }
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 5)
                .fill(loaded ? Theme.accent.opacity(0.12) : (hover ? Theme.panel : Color(hex: 0x111111))))
            .overlay(RoundedRectangle(cornerRadius: 5)
                .stroke(loaded ? Theme.accent : (hover ? Theme.dim : Theme.line), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help("Charger « \(preset.name) » dans le motif affiché")
    }
}

/// Aperçu miniature d'un motif : une barre par pas, à la hauteur de la note.
struct MiniPattern: View {
    let pattern: Pattern
    var lit = false

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 3),
                     with: .color(Color(hex: 0x0A0A0A)))
            let n = max(1, pattern.length)
            let w = size.width / CGFloat(n)
            let range = CGFloat(Pattern.range.count - 1)
            for i in 0..<n {
                let s = pattern.resolved(i, at: i)
                guard s.on else { continue }
                let y = (CGFloat(Pattern.range.upperBound - s.note) / range) * (size.height - 6) + 1
                let width = s.link == .none ? max(2, (w - 1) * max(0.35, s.gate)) : w
                let r = CGRect(x: CGFloat(i) * w + 0.5, y: y, width: width, height: 4)
                let alpha = (0.45 + 0.55 * Double(s.vel) / 127) * (s.prob < 1 || s.cond != .always ? 0.55 : 1)
                ctx.fill(Path(roundedRect: r, cornerRadius: 1),
                         with: .color((lit ? Theme.accent : Theme.accent.opacity(0.85)).opacity(alpha)))
            }
        }
    }
}
