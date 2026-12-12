# Arpège

**Séquenceur arpégiateur pour macOS** : tu dessines un motif, tu joues une touche, tout le motif suit.

![Arpège en lecture](docs/screenshot.png)

App native SwiftUI pour macOS 13 (Ventura) et plus récent, sur Apple Silicon comme sur Intel. Elle a un son intégré, sort en MIDI et se joue au clavier MIDI, à la souris ou au clavier de l'ordinateur.

## Télécharger

**[Dernière version](https://github.com/obareau/arpege/releases/latest)** : décompresser le zip, glisser **Arpège.app** dans Applications, puis au premier lancement faire clic droit → **Ouvrir**.

## Ce qu'elle fait

- **Motif de 1 à 32 pas** : chaque pas est une note placée entre −12 et +12 demi-tons de la touche jouée. Chaque pas a aussi :
  - sa force de frappe (vélocité) et sa durée ;
  - sa **probabilité** : la chance, de 0 à 100 %, qu'il joue à chaque passage ;
  - son **ratchet** : 1 à 4 notes en rafale dans le pas ;
  - son **lien** vers le pas suivant : **lié** (la note tient jusqu'au pas suivant, sans être rejouée si c'est la même) ou **glissando** (un glissé vers la note suivante, par les notes de la gamme choisie, ou par tous les demi-tons sans gamme).
- **Chaînage de motifs** : une suite comme `A A B C`, jouée en boucle, un passage complet par motif. L'éditeur suit le motif qui joue. Hors chaîne, choisir un motif pendant la lecture le met en attente : il prend le relais à la fin du motif en cours.
- **Export MIDI** : le bouton `⤓ .MID` enregistre un cycle complet en fichier MIDI standard (le motif affiché, ou toute la chaîne si elle est active), dans la tonalité de la dernière touche jouée et au tempo du moment. **Glisser ce bouton** dans Ableton Live le dépose directement comme clip MIDI dans une piste. Cela marche aussi vers Logic, Bitwig ou le Finder.
- **Transposition à la touche** : la dernière touche tenue donne la tonalité. Les noms de notes de la grille changent pour montrer ce qui sonne vraiment. La touche « neutre », Do 3 par défaut, joue le motif tel qu'il est écrit.
- **Deux modes** :
  - **Maintien** : le motif continue quand on lâche la touche.
  - **Touche** : le motif ne joue que tant qu'une touche est enfoncée.
  - Avec l'option **relance**, chaque nouvelle touche fait repartir le motif au pas 1.
- **Réglages de lecture** :
  - tempo, avec un bouton TAP pour le taper ;
  - vitesse des notes : 1/4, 1/8, 1/8T, 1/16, 1/16T, 1/32 ;
  - swing ;
  - **mesure** : 4/4, 3/4, 6/8, 7/8, 15/16, et même 15/6. On choisit un préréglage, ou le nombre de temps et la valeur du temps librement (1 à 32). La grille marque les mesures et les temps, et les mesures composées (6/8, 9/8, 12/8) sont groupées par trois. Un bouton règle la longueur du motif sur une mesure. La mesure s'écrit aussi dans l'export MIDI. Comme un fichier MIDI n'accepte que 2, 4, 8, 16… comme valeur du temps, 15/6 y devient 15/8, sans changer les notes ;
  - sens : avant, arrière, aller-retour, hasard ;
  - répétition du motif sur 1 à 4 octaves.
- **8 motifs** (A à H), pré-remplis : montée, mineur, octaves, Berlin, trance, ritournelle, basse, vide.
- **Outils sur le motif** : décaler, transposer d'un demi-ton, motif au hasard (pentatonique mineure), effacer, copier-coller, revenir au motif d'origine.
- **Son intégré** : 20 timbres General MIDI tirés de la banque fournie avec macOS, avec réverbe et volume.
- **MIDI** :
  - l'app crée un **port virtuel « Arpège »**, visible comme entrée dans Logic, MainStage, Ableton, VCV Rack… ;
  - elle peut aussi sortir directement vers un appareil ;
  - les canaux d'entrée et de sortie se filtrent.
- **Quantification sur une gamme** : 136 gammes en 15 familles, avec recherche :
  - modes grecs ;
  - mineur harmonique, mineur mélodique et majeur harmonique, avec leurs modes ;
  - pentatoniques ;
  - **japonaises** (Hirajōshi, Kumoi, Iwato, In, In-sen, Yo, Ryūkyū, Ritsu, Ryo…) ;
  - chinoises et indonésiennes (Pelog, Slendro) ;
  - indiennes (thaats et rāgas) ;
  - Moyen-Orient (double harmonique, Hijaz, persane…) et Europe de l'Est ;
  - éthiopiennes et autres ;
  - blues et bebop ;
  - symétriques et modes de Messiaen ;
  - accords.

  Toutes sont ramenées à l'accord tempéré, c'est-à-dire aux 12 demi-tons du clavier. Avec une tonique **fixe**, chaque note jouée est ramenée sur la note la plus proche de la gamme, quelle que soit la touche, donc jamais de fausse note. Avec « suit la touche », la touche jouée devient la tonique. Les notes hors gamme sont assombries sur la grille et sur le piano.
- **Horloge MIDI** :
  - **externe** : Arpège suit l'horloge reçue sur l'entrée MIDI (Logic, boîte à rythmes, Digitakt…). Start, Stop et Continue le lancent, l'arrêtent ou le font reprendre, et le tempo reçu s'affiche. Une touche jouée part au prochain pas, calée sur l'horloge ;
  - **interne** : Arpège peut envoyer son horloge (24 impulsions par noire) avec Start et Stop, pour que d'autres machines le suivent.
- **Sauvegarde automatique** dans `~/Library/Application Support/Arpege/arpege.json`.

## Jouer

| Où | Quoi |
|---|---|
| Grille | Un clic pose la note, un second clic sur la même note éteint le pas, un glisser remplit plusieurs pas |
| Bandes VÉL / DURÉE / PROBA / RAFALE | Cliquer ou glisser pour régler chaque pas. Un pas incertain a un contour pointillé sur la grille, et un ratchet découpe sa cellule en autant de frappes |
| Bande LIEN | Un clic fait tourner : aucun lien → lié ⌒ → glissando ⟋. Sur la grille, une courbe relie les notes liées et un pointillé en pente montre le glissando |
| Barre CHAÎNE | « + motif » ajoute un motif à la fin de la chaîne, un clic sur une case le retire, On/Off joue la chaîne ou le motif choisi |
| `⤓ .MID` | Clic : enregistrer en fichier MIDI · glisser : déposer le clip dans Live, Logic ou le Finder |
| Nom du motif | Double-clic pour renommer, Entrée ou Échap pour valider |
| Piano à l'écran | Jouer à la souris (on peut glisser d'une touche à l'autre) |
| Clavier de l'ordi (AZERTY) | `Q S D F G H J K L M` = touches blanches · `Z E T Y U O P` = touches noires |
| | `W` / `X` = octave −/+ · `espace` = lecture/arrêt · `1`…`8` = motifs A…H |

Les touches sont reconnues par leur position physique. Sur un clavier QWERTY, ce sont donc les mêmes emplacements : `A S D F…` et `W E T Y U…`.

Les octaves suivent la convention française : le Do central (MIDI 60) s'appelle Do 3.

## Construire

Les seuls Command Line Tools suffisent, Xcode n'est pas nécessaire :

```bash
bash build_app.sh            # → build/Arpège.app
bash build_app.sh --install  # copie aussi dans ~/Applications
```

L'app est signée « ad hoc », sans notarisation Apple. Au premier lancement d'une copie téléchargée, faire clic droit → **Ouvrir**.

## Organisation du code

| Fichier | Rôle |
|---|---|
| `Sequencer.swift` | Moteur de lecture, qui tourne en tâche de fond à haute priorité et s'appuie sur l'horloge précise de la machine (`mach_absolute_time`) : pas, swing, sens, octaves, fins de notes, liaisons, glissandos, chaîne |
| `ClipExport.swift` | Rendu d'un motif ou de la chaîne en fichier MIDI standard (format 0, 480 tics par noire) |
| `MIDI.swift` | CoreMIDI : entrée, port virtuel, sortie vers un appareil |
| `Synth.swift` | Son intégré : AVAudioUnitSampler, banque General MIDI du système (`gs_instruments.dls`), réverbe |
| `Store.swift` | Motifs, réglages, sauvegarde JSON, clavier de l'ordinateur |
| `Grid.swift` | Grille, bandes de réglage par pas, piano, dessinés avec `Canvas` |
| `ContentView.swift`, `Theme.swift` | Interface et charte (noir, orange `#F97316`, Menlo) |

## Licence

[MIT](LICENSE) — libre d'usage, de modification et de redistribution.
