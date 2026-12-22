"""Met en page le manuel d'Arpège : data.json + captures → manuel.html (A4, noir et blanc)."""
import html, json, re, sys
from pathlib import Path

W, VERSION = Path(sys.argv[1]), sys.argv[2]
V = ".".join(VERSION.split(".")[:2])
D = json.loads((W / "data.json").read_text())
E = html.escape
N_MOTIFS = sum(len(s["motifs"]) for s in D["styles"])
GAMMES = [f for f in D["scales"] if f["name"] != "Aucune"]
N_GAMMES = sum(len(f["list"]) for f in GAMMES)   # sans la chromatique, qui ne quantifie rien
N_ORDRES = sum(len(f["list"]) for f in D["orders"])

pages, toc = [], []

def page(running, body, cls=""):
    n = len(pages) + 1
    pages.append(f'<section class="page {cls}"><header><b>ARPÈGE {V}</b><span>{running}</span></header>'
                 f'<main>{body}</main><footer><span>Manuel d\'Arpège {VERSION}</span><b>{n}</b></footer></section>')

def h2(title, short=None):
    toc.append((title, len(pages) + 1))
    return f'<h2><i>{len(toc):02d}</i>{title}</h2>'

def k(s): return f'<kbd class="{"sym" if s in "↶↺" else ""}">{s}</kbd>'
def steps(*xs): return '<ol class="steps">' + "".join(f"<li><div>{x}</div></li>" for x in xs) + "</ol>"
def note(label, s): return f'<div class="note"><b>{label}</b><div>{s}</div></div>'
def table(head, rows, cls=""):
    t = f'<table class="{cls}"><tr>' + "".join(f"<th>{c}</th>" for c in head) + "</tr>"
    return t + "".join("<tr>" + "".join(f"<td>{c}</td>" for c in r) + "</tr>" for r in rows) + "</table>"

def euclid(kk, n):
    # Coups répartis au plus régulier, départ sur le premier pas.
    mask = [(i * kk) % n < kk for i in range(n)]
    c, r = 50, 38
    from math import cos, sin, pi
    pt = [(c + r * sin(2 * pi * i / n), c - r * cos(2 * pi * i / n)) for i in range(n)]
    hits = " ".join(f"{x:.1f},{y:.1f}" for (x, y), m in zip(pt, mask) if m)
    dots = "".join(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{5 if m else 3}" fill="{"#000" if m else "#fff"}" stroke="#000" stroke-width="1.4"/>'
                   for (x, y), m in zip(pt, mask))
    return (f'<div><svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="38" fill="none" stroke="#000" stroke-width=".6"/>'
            f'<polygon points="{hits}" fill="none" stroke="#000" stroke-width="1.6"/>{dots}</svg><b>E({kk},{n})</b></div>')

def mini(notes):
    n = len(notes)
    w = 100 / n
    r = "".join(f'<rect x="{i*w+w*.1:.2f}" y="{(12-v)*.6+.3:.2f}" width="{w*.8:.2f}" height="2"/>'
                for i, v in enumerate(notes) if v is not None)
    return f'<svg class="mini" viewBox="0 0 100 17" preserveAspectRatio="none">{r}</svg>'

# ───────── Couverture
pages.append(f'''<section class="page cover"><div class="frame">
<div class="band">Séquenceur arpégiateur pour macOS<span>Version {VERSION}</span></div>
<h1>ARPÈGE</h1><p class="sub">Le manuel</p>
<p class="lead">Tu dessines un motif, tu joues une touche, tout le motif suit.</p>
<img src="ecran-nb.png">
<div class="facts"><div><b>{N_MOTIFS}</b>motifs prêts à jouer</div><div><b>{len(D["styles"])}</b>styles</div>
<div><b>{N_ORDRES}</b>ordres d'accord</div><div><b>{N_GAMMES}</b>gammes</div></div>
</div></section>''')

pages.append("SOMMAIRE")   # rempli à la fin

# ───────── Installer, premiers pas
page("Installer et jouer", h2("Installer") + steps(
    "Télécharge le zip de la dernière version sur <b>github.com/obareau/arpege/releases</b>, puis décompresse-le.",
    "Glisse <b>Arpège.app</b> dans le dossier Applications.",
    "Autorise le premier lancement, selon ton macOS :<br><b>macOS 12 à 14</b> : clic droit sur l'app, puis « Ouvrir ».<br>"
    "<b>macOS 15 et plus récent</b> : ouvre l'app une fois, ferme l'avertissement, puis va dans Réglages Système → Confidentialité et sécurité → « Ouvrir quand même ».")
    + "<p>Il faut macOS 12.3 (Monterey) ou plus récent, sur Apple Silicon ou Intel. macOS affiche cet avertissement parce que l'app n'est pas notarisée par Apple. Il n'apparaît qu'une fois par version téléchargée.</p>"
    + h2("Premiers pas") + steps(
    f"Appuie sur la touche {k('Q')} de ton clavier ({k('A')} en QWERTY) : le motif démarre en Do.",
    f"Appuie sur {k('D')}, puis {k('G')} : le même motif repart en Mi, puis en Sol. C'est tout le principe d'Arpège.",
    f"Clique sur {k('Bibliothèque')}, choisis un style, puis un motif. Il joue tout de suite, avec son tempo et son timbre.",
    "Ferme la bibliothèque et clique dans la grille : tu poses une note. Un second clic sur la même note éteint le pas.",
    f"Clique sur {k('Muter')} : un à trois pas changent. Clique encore, ou reviens en arrière avec {k('↶')}.",
    f"{k('Espace')} arrête et relance la lecture.")
    + note("Bon à savoir", "Tout est enregistré automatiquement. En quittant l'app, tu ne perds rien."))

# ───────── L'écran
marks = [(22, 0), (60, 0), (89, 0), (49, 7), (66, 7), (52, 13), (29, 18.6), (46, 38), (52, 69), (52, 84), (40, 96), (79.6, 40), (79.6, 20)]
legend = ["<b>Transport</b> : lecture, Fill, tempo, TAP", "<b>Division, mesure, touche</b> : la vitesse des pas, le découpage, Maintien ou Touche",
          "<b>Affichage</b> : touche jouée et transposition", "<b>Emplacements A à H</b> : tes 8 motifs. Voyant allumé : il joue", "<b>Bibliothèque</b>",
          "<b>Chaîne</b> : jouer des motifs à la suite", "<b>Nom et longueur</b> du motif, puis les outils : Muter, Euclide, décaler, transposer, hasard, effacer, copier, coller, origine, export",
          "<b>Touches des pas et grille</b> : une colonne par pas, une ligne par demi-ton", "<b>Bandes</b> : vélocité, durée, proba, rafale", "<b>Lien et tour</b> : notes liées, glissandos, conditions",
          "<b>Clavier</b> à l'écran", "<b>Réglages</b> : jeu, gamme, horloge, son, MIDI", "<b>Vumètres</b> SON et MIDI, <b>potards</b> swing, volume, réverbe"]
page("L'écran", h2("L'écran") + '<div class="shot">' + '<img src="ecran-nb.png">'
     + "".join(f'<i style="left:{x}%;top:{y}%">{i+1}</i>' for i, (x, y) in enumerate(marks)) + "</div>"
     + '<ol class="legend">' + "".join(f"<li><i>{i+1}</i><span>{t}</span></li>" for i, t in enumerate(legend)) + "</ol>"
     + '<p class="small">Dans ce manuel, les captures sont en négatif pour l\'impression. À l\'écran, le fond est noir et les éléments actifs sont orange. '
       "Laisse la souris sur un bouton pour lire son aide.</p>")

# ───────── Motif
page("Le motif", h2("Dessiner un motif")
     + "<p>Un motif compte de <b>1 à 32 pas</b>. Chaque pas est une note écrite par rapport à la touche jouée, de <b>−12 à +12 demi-tons</b>. La ligne marquée ● est la touche elle-même. À gauche, les noms de notes changent avec la touche : ils montrent ce qui sonne vraiment.</p>"
     + table(["Geste", "Effet"], [
         ["Clic dans la grille", "Pose la note. Un second clic sur la même note éteint le pas"],
         ["Glisser dans la grille", "Peint plusieurs pas d'un coup, ou les éteint si tu pars d'une note allumée"],
         ["Bouton ⤢, à gauche des touches des pas", "Grande grille : replie les réglages des pas pour donner leur place aux notes. Un second clic les remet"],
         ["Touches des pas", "Au-dessus de la grille. Clic : allume ou éteint le pas, en gardant sa note. Glisser : en change plusieurs"],
         ["Double-clic sur le nom", f"Renomme le motif, {k('Entrée')} ou {k('Échap')} pour valider"],
         [f"pas {k('−')} {k('+')}", "Change la longueur. Tu peux aussi glisser sur le nombre, vers le haut ou le bas"],
         [f"{k('◀')} {k('▶')}", "Décale tout le motif d'un pas"],
         [f"{k('−1')} {k('+1')}", "Transpose le motif d'un demi-ton"],
         ["Icônes", "Dans l'ordre : hasard (pentatonique mineure), effacer, copier, coller"],
         [k("↺"), "Remet le motif d'origine de l'emplacement"]])
     + h2("Régler chaque pas") + "<p>Sous la grille, une bande par réglage. Clique ou glisse dans la bande pour dessiner les valeurs.</p>"
     + table(["Bande", "Ce qu'elle règle", "Sur la grille"], [
         ["<b>VÉL</b>", "La force de frappe", "Note plus ou moins vive"],
         ["<b>DURÉE</b>", "La longueur de la note, dans son pas", "Note plus ou moins longue"],
         ["<b>PROBA</b>", "La chance que le pas joue à chaque passage, de 0 à 100 %", "Contour pointillé"],
         ["<b>RAFALE</b>", "1 à 4 frappes dans le pas (ratchet)", "Note découpée"],
         ["<b>LIEN</b>", "Clic : aucun lien → lié ⌒ → glissando ⟋ → aucun", "Courbe ou trait en pente"],
         ["<b>TOUR</b>", "À quels tours le pas joue (voir « Tours »)", "Note effacée en attendant"]])
     + "<p><b>Lié</b> : la note tient jusqu'au pas suivant. Si c'est la même note, elle n'est pas rejouée. <b>Glissando</b> : un glissé vers la note suivante, par les notes de la gamme choisie, ou par tous les demi-tons sans gamme.</p>")

# ───────── Jouer
page("Jouer", h2("Jouer et transposer")
     + "<p>La <b>dernière touche tenue</b> donne la tonalité. La touche <b>neutre</b>, Do 3 au départ, joue le motif tel qu'il est écrit. Tu peux la changer dans le panneau JEU.</p>"
     + table(["Réglage", "Où", "Effet"], [
         ["<b>Maintien / Touche</b>", "En haut", "Maintien : le motif continue quand tu lâches. Touche : il ne joue que tant que tu tiens"],
         ["<b>Tempo</b>", "En haut", f"30 à 300 BPM. {k('TAP')} : tape le tempo à la main"],
         ["<b>Division</b>", "En haut", "Durée d'un pas : 1/4, 1/8, 1/16, 1/32, et les triolets 1/8T et 1/16T"],
         ["<b>Sens</b>", "JEU", "→ avant, ← arrière, ↔ aller-retour, ⁇ hasard"],
         ["<b>Octaves</b>", "JEU", "Répète le motif sur 1 à 4 octaves, une de plus à chaque passage"],
         ["<b>Swing</b>", "Potard", "Retarde un pas sur deux. À 100 %, le balancement est celui du triolet"],
         ["<b>Relance</b>", "JEU", "Oui : chaque nouvelle touche repart du pas 1. Non : le motif continue, seule la hauteur change"]])
     + h2("Le clavier de l'ordinateur")
     + '<div class="keys"><div class="r1">' + "".join(f'<kbd class="{"bk" if n else "off"}">{a}<small>{n}</small></kbd>' for a, n in
        [("Z", "Do♯"), ("E", "Ré♯"), ("R", ""), ("T", "Fa♯"), ("Y", "Sol♯"), ("U", "La♯"), ("I", ""), ("O", "Do♯"), ("P", "Ré♯")])
     + '</div><div class="r2">' + "".join(f"<kbd>{a}<small>{n}</small></kbd>" for a, n in
        zip("QSDFGHJKLM", ["Do", "Ré", "Mi", "Fa", "Sol", "La", "Si", "Do", "Ré", "Mi"])) + "</div></div>"
     + table(["Touche", "Effet"], [
         [f"{k('W')} {k('X')}", "Une octave plus bas, une octave plus haut"],
         [k("Espace"), "Lecture, arrêt"], [f"{k('V')} tenu", "Fill"],
         [f"{k('1')} … {k('8')}", "Motifs A à H (rangée des chiffres, sans Majuscule)"]])
     + "<p>Les touches sont reconnues par leur <b>position</b>. En QWERTY, ce sont donc les mêmes emplacements : A S D F… et W E T Y U…, avec Z et X pour les octaves.</p>"
     + "<p>Tu peux aussi jouer à la souris sur le piano de l'écran, ou avec un clavier MIDI. Le Do central (MIDI 60) s'appelle ici <b>Do 3</b>.</p>")

# ───────── Bibliothèque
page("La bibliothèque", h2("La bibliothèque")
     + f"<p>Le bouton {k('Bibliothèque')} ouvre {N_MOTIFS} motifs en {len(D['styles'])} styles. Un clic charge le motif dans l'emplacement affiché. En lecture, tu l'entends tout de suite et tu peux passer de l'un à l'autre sans fermer la fenêtre. La liste complète est à la fin de ce manuel.</p>"
     + '<img class="cap" src="biblio-nb.png">'
     + table(["Bouton", "Effet"], [
         ["avec tempo, division, timbre", "Oui : le motif règle aussi le tempo, la division, le sens, les octaves, le swing et le timbre. Non : seules les notes sont chargées. La gamme, la mesure et le MIDI ne bougent jamais"],
         [k("Annuler"), "Remet le motif et les réglages d'avant"]])
     + note("Attention", "Charger un motif remplace celui de l'emplacement affiché. Choisis d'abord un emplacement libre, ou range ton motif dans MES MOTIFS."))

page("La bibliothèque", h2("Tes propres motifs")
     + steps(f"Affiche le motif à garder, ouvre la bibliothèque et clique sur {k('＋ Enregistrer le motif')}.",
             "Donne-lui un nom, un style à toi (« Live du samedi », « Intros »…) et, si tu veux, une description.",
             "Choisis : <b>avec ses réglages</b> (tempo, division, sens, octaves, swing, timbre) ou <b>notes seules</b>.")
     + table(["Bouton", "Effet"], [
         [k("Modifier"), "Change le nom, le style ou la description"],
         [k("← Motif"), "Remplace ce motif perso par le motif affiché"],
         [k("Supprimer"), "Efface le motif, après confirmation"],
         [k("Renommer le style"), "Renomme tout un style d'un coup"],
         [k("Exporter ce style") + " " + k("Tout exporter"), "Écrit un fichier .json, à sauvegarder ou à partager"],
         [k("Importer"), "Ajoute les motifs d'un ou plusieurs fichiers. Un motif déjà présent n'est pas importé deux fois"]])
     + h2("Où sont tes données") + "<p>Dans le dossier <b>~/Library/Application Support/Arpege/</b> :</p>"
     + table(["Fichier", "Contenu"], [["<b>arpege.json</b>", "Les 8 emplacements, la chaîne et tous les réglages"],
                                      ["<b>motifs-perso.json</b>", "Tes motifs de bibliothèque"]])
     + "<p>Mettre l'app à jour ne touche pas à ces fichiers. Pour changer de Mac, quitte Arpège et copie le dossier entier.</p>"
     + h2("Le son intégré")
     + f"<p>{len(D['timbres'])} timbres General MIDI, tirés de la banque fournie avec macOS, avec volume et réverbe (potards : glisse vers le haut ou le bas, double-clic pour la valeur d'origine). Le vumètre <b>SON</b> montre le niveau du synthé avant le volume, le vumètre <b>MIDI</b> la vélocité des notes envoyées :</p><p class=\"box\">" + " · ".join(D["timbres"]) + "</p>"
     + "<p>Mets <b>synthé</b> sur <b>Muet</b> quand Arpège joue un autre instrument en MIDI.</p>")

# ───────── Polymétrie
def lane(n, tot, label):
    return f'<div class="lane"><b>{label}</b>' + "".join(f'<i class="{"on" if i % n == 0 else ""}">{i % n + 1}</i>' for i in range(tot)) + "</div>"
page("Faire vivre un motif", h2("Polymétrie")
     + f"<p>Les bandes VÉL, DURÉE, PROBA et RAFALE peuvent tourner chacune sur leur propre longueur. Clique sur le petit {k('=')} à gauche d'une bande et choisis de 1 à 32 pas. {k('= motif')} raccroche la bande au motif.</p>"
     + lane(16, 16, "NOTES 16") + lane(5, 16, "VÉL 5") + lane(7, 16, "DURÉE 7")
     + "<p>Ici, les accents repartent tous les 5 pas et les durées tous les 7 : ils glissent sous les notes. Avec 5 contre 16, tout retombe en place après <b>80 pas</b>. L'app affiche ce nombre quand tu règles la bande.</p>"
     + h2("Tours") + "<p>La bande <b>TOUR</b> dit à quels tours du motif un pas joue. Clique sur la case d'un pas pour choisir.</p>"
     + table(["Choix", "Le pas joue"], [
         ["Toujours", "À chaque tour"], ["<b>1:2</b> · <b>2:2</b>", "Un tour sur deux : le premier, ou le second"],
         ["<b>1:3</b> à <b>3:3</b>", "Un tour sur trois"], ["<b>1:4</b> à <b>4:4</b>", "Un tour sur quatre. 2:4 = au 2e tour sur 4"],
         ["<b>1:8</b> · <b>8:8</b>", "Au premier, ou au dernier tour sur huit"],
         ["Pendant le Fill · Sauf Fill", "Seulement quand le Fill est tenu, ou seulement quand il ne l'est pas"]])
     + "<p>En lecture, le numéro du tour s'affiche à gauche de la bande.</p>"
     + h2("Fill") + f"<p>Tiens le bouton {k('Fill')} ou la touche {k('V')} : le motif s'emballe. Relâche : il reprend exactement où il en serait.</p>"
     + "<p><b>Fill automatique</b> : un pas sur deux se dédouble, le dernier de chaque groupe de quatre part en rafale, le troisième saute à l'octave, et tous les pas incertains jouent.<br>"
       "<b>Ton propre Fill</b> : donne à des pas la condition « Pendant le Fill ». Le Fill automatique laisse alors la place au tien.</p>"
     + note("Pour essayer", "Charge un motif du style <b>Polymétrie</b> dans la bibliothèque, par exemple « Cinq contre seize »."))

# ───────── Muter, Euclide
page("Trouver des idées", h2("Muter")
     + f"<p>Chaque clic sur {k('Muter')} change <b>1 à 3 pas</b> : une note glisse vers une voisine, un accent se déplace, un silence joue, un pas se tait, une rafale ou un pas incertain apparaît. Ce qui a changé s'affiche à côté du bouton.</p>"
     + steps("Pars d'un motif qui te plaît et lance la lecture.", f"Clique sur {k('Muter')} : chaque clic part de la variante en cours, le motif dérive peu à peu.",
             f"Trop loin ? {k('↶')} revient d'une variante à chaque clic. Le compteur dit combien sont en réserve.",
             "Range les bonnes variantes : copie le motif, puis colle-le dans un autre emplacement.")
     + note("Attention", "Retoucher la grille à la main garde la variante telle quelle : le retour en arrière n'est alors plus possible.")
     + h2("Euclide") + "<p>Euclide répartit des coups aussi régulièrement que possible sur des pas. Beaucoup de rythmes traditionnels suivent ce principe. Clique sur "
     + k("Euclide") + ", règle les <b>coups</b>, les <b>pas</b> et la <b>rotation</b> : tout s'entend en direct.</p>"
     + '<div class="euc">' + "".join(euclid(*a) for a in [(3, 8), (5, 8), (5, 16), (7, 16)]) + "</div>"
     + "<p class=\"small\">● = un coup, ○ = un silence. Le départ est en haut, et on tourne dans le sens des aiguilles. La rotation change le départ.</p>"
     + table(["Notes", "Ce que jouent les coups"], [
         ["<b>Mélodie</b>", "Les notes de ton motif, dans l'ordre"], ["<b>Tonique</b>", "La touche jouée, à chaque coup"],
         ["<b>Montée</b>", "Un accord mineur qui grimpe : 0, 3, 7, 12"]])
     + f"<p>{k('Annuler')} rend le motif d'avant. {k('Garder')}, ou un clic ailleurs, garde le rythme.</p>")

# ───────── Accord
page("Le mode accord", h2("Le mode accord")
     + "<p>Dans le panneau JEU, mets <b>mode</b> sur <b>Accord</b>. Arpège égrène alors l'accord que tu tiens, au lieu de transposer le motif.</p>"
     + '<img class="cap" src="accord-nb.png">'
     + "<h3>Tenir un accord</h3><p>Au clavier, tiens les notes ensemble. En <b>Maintien</b>, l'accord reste quand tu lâches, et un nouvel accord commence dès que toutes les touches ont été lâchées. "
       f"À la souris, toujours en Maintien, chaque clic sur le piano ajoute ou retire une note. {k('Vider l’accord')} repart de zéro.</p>"
     + "<h3>À quoi sert la grille</h3>"
     + table(["Grille", "Effet"], [
         ["<b>Rythme</b>", "Chaque pas allumé joue la note suivante de l'accord. La hauteur écrite ne compte pas"],
         ["<b>Décalé</b>", "Pareil, et la hauteur du pas s'ajoute : +12 = une octave au-dessus, +7 = une quinte"],
         ["<b>Degrés</b>", "Chaque pas choisit sa note : 1 = la plus grave, 2 = la suivante… ↑1 et ↓1 = une octave plus haut ou plus bas"]])
     + "<p>Accents, durées, proba, rafales, liens et tours marchent comme d'habitude : les motifs de la bibliothèque servent donc aussi de rythmes.</p>")

rows = ""
for f in D["orders"]:
    rows += f'<tr class="fam"><td colspan="3">{E(f["name"])}</td></tr>'
    for o in f["list"]:
        rows += f'<tr><td><b>{E(o["name"])}</b></td>' + (
            f'<td class="ex">{E(o["ex"])}</td><td>{E(o["help"])}</td></tr>' if o["help"] != o["ex"] else f'<td class="ex" colspan="2">{E(o["ex"])}</td></tr>')
page("Le mode accord", h2(f"Les {N_ORDRES} ordres de jeu")
     + "<p>Exemples sur un accord de quatre notes, de la plus grave (1) à la plus aiguë (4). L'apostrophe veut dire une octave au-dessus.</p>"
     + f'<table class="tight"><tr><th>Ordre</th><th>Exemple</th><th>En clair</th></tr>{rows}</table>'
     + "<h3>Les autres réglages</h3>"
     + table(["Réglage", "Effet"], [["<b>octaves</b>", "Étend l'accord sur 1 à 4 octaves"], ["<b>côté oct.</b>", "↑ au-dessus, ↓ au-dessous, ↕ des deux côtés"],
                                    ["<b>répéter</b>", "Chaque note jouée 1 à 4 fois de suite"], ["<b>gamme</b>", "Avec une tonique fixe, l'accord est ramené dans la gamme"]], "tight"))

# ───────── Chaîne, mesure, gamme
page("Construire un morceau", h2("Enchaîner les motifs")
     + '<div class="chain">' + " › ".join(f"<b>{c}</b>" for c in "AABE") + " ↻</div>"
     + steps("Prépare tes motifs dans les emplacements A à H.", f"Ajoute-les dans l'ordre avec {k('+ motif')}, jusqu'à 32 places. Un clic sur une case la retire.",
             f"Mets la chaîne sur {k('On')}. Chaque motif joue un passage complet, puis laisse la place au suivant.")
     + "<p>Hors chaîne, choisir un autre motif pendant la lecture le met en attente (« … ») : il démarre à la fin du motif en cours. Tu peux donc changer de motif en direct sans casser le rythme.</p>"
     + h2("La mesure")
     + "<p>La mesure <b>ne change pas les notes</b> : elle découpe la grille et s'écrit dans l'export MIDI. Au-dessus de la grille, le début de chaque mesure est en orange et les temps sont en gras.</p>"
     + '<table class="sig">' + "".join("<tr>" + "".join(f"<td>{m}</td>" for m in r) + "</tr>" for r in D["mesures"]) + "</table>"
     + f"<p>Tu peux aussi régler librement le nombre de temps et la valeur du temps, de 1 à 32. {k('Motif = 1 mesure')} donne au motif la longueur d'une mesure.</p>"
     + h2("Les gammes")
     + f"<p>Choisis une gamme : chaque note jouée est ramenée sur la plus proche de la gamme. Il y a {N_GAMMES} gammes, avec une recherche. « Chromatique » ne déplace rien. Les notes hors gamme sont grisées sur la grille et le piano.</p>"
     + table(["Tonique", "Effet"], [["<b>Une note fixe</b>", "Tout reste dans la même gamme, quelle que soit la touche. Idéal pour improviser sans fausse note"],
                                    ["<b>Suit la touche</b>", "La touche jouée devient la tonique : la gamme se déplace avec toi"]]))

# ───────── MIDI
page("MIDI", h2("Jouer un autre instrument")
     + "<p>Arpège crée un <b>port MIDI virtuel « Arpège »</b>, que les autres logiciels voient comme une entrée. Il peut aussi envoyer directement vers un appareil : choisis-le dans <b>sortie</b>.</p>"
     + "<h3>Avec Ableton Live</h3>" + steps(
         "Lance Arpège, puis Live. Dans les réglages MIDI de Live, active <b>Piste</b> pour l'entrée « Arpège ».",
         "Sur une piste MIDI, choisis « Arpège » dans <b>MIDI From</b> et mets <b>Monitor</b> sur <b>In</b>.",
         "Dans Arpège, mets le synthé sur <b>Muet</b>, puis joue.")
     + "<h3>Avec un synthé matériel</h3>" + steps(
         f"Branche l'interface MIDI. Si elle n'apparaît pas, clique sur {k('Rafraîchir les ports')}.",
         "Choisis-la dans <b>sortie</b>, et règle <b>canal out</b> sur le canal du synthé.")
     + "<p>Pour jouer avec un clavier MIDI, laisse <b>entrée</b> sur « Toutes les sources », ou choisis ton clavier. <b>Canal in</b> filtre un seul canal si besoin.</p>"
     + h2("Se synchroniser")
     + table(["Tu veux que…", "Réglages dans HORLOGE MIDI"], [
         ["<b>Arpège suive</b> une machine ou un logiciel", "source : <b>Externe</b>. Choisis l'appareil dans <b>entrée</b>. Son Start et son Stop pilotent Arpège, et le tempo reçu s'affiche"],
         ["<b>Les autres suivent</b> Arpège", "source : <b>Interne</b>, envoyer : <b>Oui</b>. Arpège envoie 24 impulsions par noire, avec Start et Stop"]])
     + h2("Exporter en MIDI")
     + "<p>Le bouton " + k("⤓ .MID") + " exporte un cycle complet du motif, ou de toute la chaîne si elle est active, dans la tonalité de la dernière touche jouée.</p>"
     + table(["Geste", "Effet"], [["Clic", "Enregistre un fichier MIDI"], ["Glisser le bouton", "Dépose le clip directement dans Live, Logic, Bitwig ou le Finder"]])
     + "<p class=\"small\">L'export suit les longueurs de bandes et les tours, sur 64 passages au plus. La proba n'est pas tirée au sort : tous les pas allumés sont écrits. Le Fill n'est pas exporté. "
       "Un fichier MIDI n'accepte que 2, 4, 8, 16… comme valeur du temps : 15/6 y devient 15/8, sans changer les notes.</p>")

# ───────── Dépannage
page("En cas de souci", h2("En cas de souci") + table(["Ce qui se passe", "Ce qu'il faut regarder"], [
    ["Aucun son", "Le <b>synthé</b> est-il sur Actif, et le volume monté ? Le motif a-t-il des pas allumés ?"],
    ["Rien ne démarre", "Si l'horloge est sur <b>Externe</b>, Arpège attend l'horloge de l'autre machine. Remets la source sur Interne"],
    ["Le clavier de l'ordinateur ne joue pas", f"Un champ de texte a pris la main. Appuie sur {k('Échap')}, puis vérifie qu'Arpège est au premier plan"],
    ["Le motif s'arrête quand je lâche", "Tu es en mode <b>Touche</b>. Passe sur Maintien"],
    ["Les notes ne sont pas celles que j'écris", "Une <b>gamme</b> les ramène sur les siennes, ou la touche jouée n'est pas la touche <b>neutre</b>"],
    ["Un pas ne joue pas toujours", "Regarde sa <b>PROBA</b> et son <b>TOUR</b>"],
    ["Mon synthé MIDI reste muet", "Vérifie <b>sortie</b> et <b>canal out</b>, puis clique sur Rafraîchir les ports"],
    ["J'entends chaque note en double", "Le synthé d'Arpège et l'autre instrument jouent ensemble. Mets le synthé sur Muet"],
    ["Mon clavier MIDI ne fait rien", "Vérifie <b>entrée</b>, et mets <b>canal in</b> sur Tous"],
    ["J'ai écrasé un motif depuis la bibliothèque", "Le bouton Annuler de la bibliothèque le remet"]])
    + h2("Mémo") + '<div class="memo">' + "".join(f"<div>{a}<span>{b}</span></div>" for a, b in [
        (k("Q") + " à " + k("M"), "touches blanches"), (k("Z E T Y U O P"), "touches noires"), (k("W") + " " + k("X"), "octave − / +"),
        (k("Espace"), "lecture, arrêt"), (k("V") + " tenu", "Fill"), (k("1") + " à " + k("8"), "motifs A à H"),
        (k("Muter") + " " + k("↶"), "varier, revenir"), (k("="), "longueur d'une bande"), (k("2:4"), "2e tour sur 4"),
        ("⌒ &nbsp; ⟋", "lié, glissando"), ("Glisser " + k("⤓ .MID"), "clip dans Live"), ("Neutre", "Do 3 = tel qu'écrit")]) + "</div>"
    + "<p>Une question, un bug, une idée de motif ? <b>github.com/obareau/arpege/issues</b></p>")

# ───────── Catalogue
styles = D["styles"]
for i in range(0, len(styles), 3):
    b = h2(f"Les {N_MOTIFS} motifs") if i == 0 else ""
    for s in styles[i:i+3]:
        rows = ""
        for m in s["motifs"]:
            plus = [f"{m['oct']} oct."] if m["oct"] > 1 else []
            if m["dir"] != "→": plus.append(m["dir"])
            plus += [f"{n} {v}" for n, v in zip(["vél", "durée", "proba", "rafale"], m["lanes"]) if v]
            classic = s["name"] == "Classiques"
            rows += (f'<tr><td><b>{E(m["name"])}</b></td><td>{mini(m["notes"])}</td><td>{E(m["about"])}</td><td>{m["pas"]}</td>'
                     f'<td>{"–" if classic else m["rate"]}</td><td>{"–" if classic else m["bpm"]}</td>'
                     f'<td>{"–" if classic else E(m["timbre"])}{(" · " + " · ".join(plus)) if plus else ""}</td></tr>')
        b += (f'<div class="style"><h3>{E(s["name"])}<span>{E(s["about"])}</span></h3><table class="cat"><tr><th>Motif</th><th>Notes</th><th></th>'
              f'<th>Pas</th><th>Div.</th><th>BPM</th><th>Timbre et réglages</th></tr>{rows}</table></div>')
    if i == 0: b = b.replace("</h2>", '</h2><p class="small">Un tiret : les Classiques gardent ton tempo, ta division et ton timbre.</p>', 1)
    if i + 1 >= len(styles):   # la dernière page n'a qu'un style : de la place pour noter les siens
        b += ('<div class="style"><h3>Mes motifs<span>À remplir au crayon</span></h3><table class="mine"><tr><th>Motif</th><th>Emplacement</th><th>Touche</th>'
              '<th>BPM</th><th>Timbre</th><th>Notes</th></tr>' + ("<tr>" + "<td></td>" * 6 + "</tr>") * 18 + "</table></div>")
    page("Catalogue des motifs", b, "catalogue")

# ───────── Gammes
def dots(st): return '<span class="dots">' + "".join(f'<i class="{"on" if i in st else ""}"></i>' for i in range(12)) + "</span>"
fams = ""
for f in GAMMES:
    fams += f'<div class="gfam"><h3>{E(f["name"])}</h3></div>' + "".join(
        f'<div class="g">{dots([x % 12 for x in g["steps"]])}<span>{E(g["name"])}</span></div>' for g in f["list"])
b = h2(f"Les {N_GAMMES} gammes") + ("<p class=\"small\">Chaque ligne montre les 12 demi-tons depuis la tonique : ■ = dans la gamme. Avec la gamme chromatique, "
    "aucune note n'est déplacée. Les gammes non occidentales sont ramenées aux 12 demi-tons du clavier.</p>") + f'<div class="gammes">{fams}</div>'
page("Catalogue des gammes", b)

# ───────── Grille vierge
def blank():
    r = ""
    for n in range(12, -13, -1):
        lab = "● 0" if n == 0 else (f"+{n}" if n > 0 else f"−{-n}")
        r += f'<tr class="{"z" if n in (0, 12, -12) else ""}"><th>{lab}</th>' + "<td></td>" * 16 + "</tr>"
    for l in ["VÉL", "DURÉE", "PROBA", "RAFALE", "LIEN", "TOUR"]:
        r += f'<tr class="l"><th>{l}</th>' + "<td></td>" * 16 + "</tr>"
    return '<table class="blank"><tr><th>PAS</th>' + "".join(f"<th>{i+1}</th>" for i in range(16)) + f"</tr>{r}</table>"
page("À remplir au crayon", h2("Grille vierge") + '<div class="fields"><span>Motif</span><span>Tempo</span><span>Division</span><span>Gamme</span><span>Timbre</span></div>' + blank()
     + '<div class="fields one"><span>Notes</span></div>')

pages[1] = ('<section class="page"><header><b>ARPÈGE ' + V + '</b><span>Sommaire</span></header><main><h2>Sommaire</h2><table class="toc">'
            + "".join(f'<tr><td>{i+1:02d}</td><td><a href="#p{n}">{t}</a></td><td>{n}</td></tr>' for i, (t, n) in enumerate(toc))
            + f'</table></main><footer><span>Manuel d\'Arpège {VERSION}</span><b>2</b></footer></section>')
# Espaces insécables devant la ponctuation double et dans les guillemets.
pages = [re.sub(r" (?=[?!:;»›](?:[\s<]|$))|(?<=«) ", "\u00a0", p) for p in pages]
pages = [p.replace("<section ", f'<section id="p{i+1}" ', 1) for i, p in enumerate(pages)]

CSS = """
@page{size:A4;margin:0}*{box-sizing:border-box;margin:0;padding:0}
body{font:10.5pt/1.4 Helvetica,'Helvetica Neue',Arial,sans-serif;color:#000;background:#fff;-webkit-print-color-adjust:exact}
.page{width:210mm;height:297mm;padding:11mm 14mm 10mm;display:flex;flex-direction:column;overflow:hidden;break-after:page}
.page:last-child{break-after:auto}
header{display:flex;justify-content:space-between;text-transform:uppercase;font-size:8pt;letter-spacing:.04em;border-bottom:3pt solid #000;padding-bottom:1.6mm;margin-bottom:5mm}
footer{display:flex;justify-content:space-between;font-size:8pt;border-top:1pt solid #000;padding-top:1.6mm;margin-top:3mm}
main{flex:1;min-height:0;overflow:hidden}
h2{font-size:18pt;line-height:1.05;text-transform:uppercase;letter-spacing:-.03em;display:flex;align-items:center;gap:3mm;margin:6mm 0 3mm}
main>h2:first-child{margin-top:0}
h2 i{font-style:normal;font-size:13pt;border:2.5pt solid #000;padding:1mm 1.8mm;letter-spacing:0}
h3{font-size:11pt;text-transform:uppercase;letter-spacing:-.01em;margin:4mm 0 1.5mm}
p{margin:0 0 2.6mm}.small{font-size:8.3pt}.box{border:1pt solid #000;padding:2mm 3mm}
kbd{font:700 .82em Helvetica,Arial,sans-serif;text-transform:uppercase;border:1.2pt solid #000;padding:.2mm 1.3mm;white-space:nowrap;display:inline-block;line-height:1.35}
.sym{font:700 11pt/1 Menlo,monospace;padding:0 1.2mm;vertical-align:-.3mm}
table{width:100%;border-collapse:collapse;margin:0 0 3.2mm}
th{background:#000;color:#fff;text-align:left;font-size:8pt;text-transform:uppercase;padding:1mm 2mm}
td{border:.8pt solid #000;padding:1.2mm 2mm;vertical-align:top}
.tight td{padding:.45mm 2mm;font-size:8.6pt;line-height:1.22}.fam td{background:#000;color:#fff;font-weight:700;font-size:8pt;text-transform:uppercase}
.ex{white-space:nowrap;font-weight:700}
main>table:not(.sig):not(.blank):not(.toc) td:first-child{width:27%}
.steps{list-style:none;counter-reset:s;border:2.5pt solid #000;margin:0 0 3.2mm}
.steps li{counter-increment:s;display:flex;border-top:.8pt solid #000}.steps li:first-child{border-top:0}
.steps li::before{content:counter(s);background:#000;color:#fff;font-weight:700;font-size:12pt;width:9mm;flex:none;display:flex;align-items:center;justify-content:center;margin-top:-.8pt}
.steps li>div{padding:1.6mm 3mm}
.note{border:2.5pt solid #000;margin:3mm 0;padding:0 3mm 2mm}.note>b{display:inline-block;background:#000;color:#fff;text-transform:uppercase;font-size:8pt;padding:.8mm 2mm;margin:0 0 1.4mm -3mm}
img{display:block;width:100%}.cap{border:2.5pt solid #000;margin:0 0 3.2mm;width:auto;max-width:100%;max-height:96mm;margin-inline:auto}
.shot{position:relative;border:2.5pt solid #000;width:166mm;margin:0 auto 4mm}
.shot i,.legend i{font-style:normal;font-weight:700;background:#000;color:#fff;display:flex;align-items:center;justify-content:center;width:5.4mm;height:5.4mm;font-size:8.6pt;flex:none}
.shot i{position:absolute;transform:translate(-50%,-50%);outline:1.5pt solid #fff}
.legend{list-style:none;display:grid;grid-template-columns:1fr 1fr;gap:1.7mm 5mm;margin-bottom:3mm;font-size:9pt;line-height:1.25}.legend li{display:flex;gap:2mm}
.cover{padding:14mm}.frame{border:4pt solid #000;height:100%;display:flex;flex-direction:column}
.band{background:#000;color:#fff;text-transform:uppercase;font-weight:700;padding:4mm 6mm;display:flex;justify-content:space-between}
h1{font-size:96pt;line-height:.95;letter-spacing:-.055em;padding:10mm 6mm 0}
.sub{font-size:26pt;font-weight:700;text-transform:uppercase;letter-spacing:-.03em;padding:1mm 6mm 0;margin:0}.lead{font-size:14pt;padding:4mm 6mm 5mm;margin:0}
.cover img{border-block:4pt solid #000;height:124mm;object-fit:cover;object-position:top}
.facts{display:grid;grid-template-columns:repeat(4,1fr);flex:1}.facts div{border-left:2.5pt solid #000;padding:4mm;display:flex;flex-direction:column;justify-content:center}.facts div:first-child{border-left:0}
.facts b{font-size:34pt;letter-spacing:-.05em;line-height:1}
.toc td{border:0;border-bottom:1pt solid #000;font-size:11.5pt;line-height:1.2;padding:1.5mm 1mm}.toc td:first-child{width:12mm;font-weight:700}.toc td:last-child{text-align:right;font-weight:700}.toc a{color:#000;text-decoration:none}
.keys{margin:0 auto 3.2mm;width:max-content}.keys div{display:flex;gap:1.6mm}.keys .r1{margin:0 0 1.6mm 7.6mm}
.keys kbd{width:13.5mm;height:12mm;text-align:center;font-size:11pt;padding-top:1.2mm;border-width:1.6pt}.keys small{display:block;font-size:7pt;font-weight:400;text-transform:none}
.keys .bk{background:#000;color:#fff}.keys .off{border-style:dashed;border-width:.8pt}
.lane{display:flex;align-items:center;margin-bottom:1.2mm}.lane b{width:24mm;font-size:8.4pt}.lane i{font-style:normal;flex:1;text-align:center;border:.8pt solid #000;margin-left:-.8pt;font-size:8.6pt;padding:.8mm 0}.lane i.on{background:#000;color:#fff;font-weight:700}.lane+p{margin-top:2.6mm}
.euc{display:grid;grid-template-columns:repeat(4,1fr);border:2.5pt solid #000;margin-bottom:2mm;text-align:center;padding:2mm}.euc svg{width:33mm;display:block;margin:auto}
.chain{font-size:14pt;margin-bottom:3mm}.chain b{display:inline-block;border:2.5pt solid #000;padding:1.6mm 4.5mm}
.sig td{text-align:center;font-weight:700;font-size:11pt;padding:1.4mm}
.memo{display:grid;grid-template-columns:repeat(3,1fr);border:2.5pt solid #000;margin-bottom:3mm}.memo div{border:.5pt solid #000;padding:1.8mm 2.5mm;font-weight:700}.memo span{display:block;font-weight:400;font-size:8.6pt}
.catalogue main{display:flex;flex-direction:column;gap:2.6mm}.catalogue h2,.catalogue main>p{margin:0}
.style h3{margin:0;font-size:10.5pt;display:flex;gap:3mm;align-items:baseline;line-height:1.15;padding-bottom:.7mm}.style h3 span{font-size:7.8pt;font-weight:400;text-transform:none}
.cat{margin:0;table-layout:fixed;font-size:7.2pt;line-height:1.08}.cat th{font-size:6.4pt;padding:.4mm 1.2mm}.cat td{padding:.5mm 1.2mm;border-width:.5pt;vertical-align:middle;height:4.15mm}
.cat th:nth-child(1){width:34mm}.cat th:nth-child(2){width:18mm}.cat th:nth-child(4){width:8mm}.cat th:nth-child(5){width:10mm}.cat th:nth-child(6){width:8.5mm}.cat th:nth-child(7){width:38mm}
.mine{table-layout:fixed}.mine td{height:8.4mm}.mine th:nth-child(1){width:46mm}.mine th:nth-child(2){width:26mm}.mine th:nth-child(3){width:17mm}.mine th:nth-child(4){width:15mm}.mine th:nth-child(5){width:34mm}
.mini{display:block;width:100%;height:3mm}
.gammes{columns:3;column-gap:5mm;font-size:7.4pt;line-height:1.15}.gfam h3{font-size:8pt;background:#000;color:#fff;padding:.6mm 1.4mm;margin:1.6mm 0 .8mm;break-after:avoid;line-height:1.15}.gfam:first-child h3{margin-top:0}.gfam{break-after:avoid}
.g{display:flex;gap:1.6mm;padding:.42mm 0;break-inside:avoid;align-items:flex-start}.dots{display:flex;gap:.3mm;flex:none;padding-top:.25mm}.dots i{width:1.45mm;height:2mm;border:.4pt solid #000}.dots .on{background:#000}
.fields{display:grid;grid-template-columns:2fr 1fr 1fr 1.4fr 1.4fr;gap:3mm;margin-bottom:4mm}.fields span{border-bottom:1.5pt solid #000;height:9mm;font-size:8pt;text-transform:uppercase;font-weight:700}.fields.one{display:block}.fields.one span{display:block;height:14mm}
.blank{table-layout:fixed}.blank th{padding:.6mm 1mm;text-align:center}.blank th:first-child{width:17mm}.blank td{height:6.1mm;padding:0;border-width:.5pt}.blank td:nth-child(4n+2){border-left-width:2pt}.blank .z td{border-top-width:1.6pt;border-bottom-width:1.6pt}.blank .l td{height:7mm;border-width:.8pt}
"""
JS = """addEventListener('load',()=>{const t=[];document.querySelectorAll('.page').forEach((p,i)=>{const m=p.querySelector('main')||p.querySelector('.frame');
if(m.scrollHeight>m.clientHeight+1||m.scrollWidth>m.clientWidth+1)t.push('p'+(i+1)+':+'+(m.scrollHeight-m.clientHeight)+'px');
else if(p.querySelector('main')){const l=m.lastElementChild.getBoundingClientRect().bottom,b=m.getBoundingClientRect().bottom;p.dataset.reste=Math.round((b-l)/3.78)}
p.querySelectorAll('.cat td').forEach(d=>{if(d.scrollWidth>d.clientWidth+1)t.push('p'+(i+1)+' coupé: '+d.textContent)})});
document.body.dataset.trop=(t.join(' | ')||'rien')+' ; blanc en mm : '+[...document.querySelectorAll('.page')].map(p=>p.dataset.reste||'-').join(' ')})"""
(W / "manuel.html").write_text(f'<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>Arpège {VERSION} — Manuel</title>'
                               f"<style>{CSS}</style><script>{JS}</script></head><body>{''.join(pages)}</body></html>")
print(len(pages), "pages")
