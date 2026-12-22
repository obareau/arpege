# Arpège

**Séquenceur arpégiateur pour macOS** : tu dessines un motif, tu joues une touche, tout le motif suit.

**304 motifs prêts à jouer en 19 styles**, un mode accord à 24 ordres de jeu, et tes propres motifs dans la bibliothèque.

![Arpège en lecture](docs/screenshot.png)

La **grande grille** : un clic replie les réglages, les notes prennent toute la place.

![Grande grille : les réglages des pas repliés](docs/grande-grille.png)

App native SwiftUI pour macOS 12.3 (Monterey) et plus récent, sur Apple Silicon comme sur Intel. Elle a un son intégré, sort en MIDI et se joue au clavier MIDI, à la souris ou au clavier de l'ordinateur.

## Télécharger

**[Dernière version](https://github.com/obareau/arpege/releases/latest)** : décompresser le zip, glisser **Arpège.app** dans Applications, puis autoriser le premier lancement :

- **macOS 12 à 14** : clic droit sur l'app → **Ouvrir** ;
- **macOS 15 et plus récent** : ouvrir l'app une fois, puis Réglages Système → Confidentialité et sécurité → **Ouvrir quand même**.

## Manuel

**[Le manuel d'Arpège en PDF](docs/Arpege-manuel.pdf)** (24 pages, à lire ou à imprimer) : prise en main, chaque fonction pas à pas, dépannage, mémo des raccourcis, catalogue des 304 motifs et des 136 gammes, grille vierge à remplir au crayon.

## 304 motifs prêts à jouer

![La bibliothèque : 304 motifs en 19 styles](docs/bibliotheque.png)

Arpège n'arrive pas vide. Le bouton **BIBLIOTHÈQUE** ouvre **304 motifs écrits à la main, 16 dans chacun des 19 styles**, de la disco de Munich au dub techno, en passant par l'école de Berlin, l'acid, le krautrock, le minimalisme, la chiptune et l'univers Robōtariis.

Un clic, et le motif joue : notes, rythme, tempo, division, timbre, tout est réglé. Tu touches une note du clavier, il suit.

| Style | L'esprit | Les motifs |
|---|---|---|
| **Classiques** | Les motifs de départ et les arpèges de toujours | Montée · Mineur · Octaves · Berlin · Trance · Ritournelle · Basse · Vide · Descente · Suspendu · Pédale · Gamme majeure · Pentatonique · Zigzag · Basse d'Alberti · Appel et réponse |
| **Disco de Munich** | Basses en octaves qui galopent, à la Giorgio Moroder | Munich 77 · Amour électrique · Basse galopante · Boule à facettes · Nuit sur la piste · Séquenceur Moog · Hi-NRG · Disco cosmique · Sueur et paillettes · Piste lumineuse · Cordes au plafond · Minuit pile · Talons compensés · Néons de l'Isar · Marathon de danse · Retour de flamme |
| **Robots de Düsseldorf** | Mécanique, sec, minimal, à la Kraftwerk | Autoroute · Calculette · Homme-machine · Rail d'acier · Ondes courtes · Salle des calculs · Mannequin · Néon · Télégraphe · Vélodrome · Rayon X · Escalator · Commutateur · Feu tricolore · Distributeur · Quai numéro trois |
| **École de Berlin** | Longues séquences hypnotiques, Tangerine Dream, Klaus Schulze | Nuit de Berlin · Spirale · Sablier · Moog modulaire · Dérive · Horizon · Cristal noir · Câbles · Aéroport désaffecté · Phaseur · Chœurs sur bande · Transistor · Nuit blanche · Longue vague · Tour de contrôle · Séquence qui mue |
| **Ambient sombre** | Lent, lié, glissé, plein de vide | Crypte · Brume · Abysse · Cathédrale vide · Lune noire · Signal perdu · Cendres · Rituel · Nappe phréatique · Souffle · Ossuaire · Marée basse · Veilleuse · Couloir · Éclipse · Neige de cendre |
| **Trance** | Arpèges euphoriques, contretemps, montées | Lever de soleil · Euphorie · Contretemps · Hymne · Supersaw · Goa · Pluie d'étoiles · Montée du drop · Grand large · Décollage · Cathédrale de lasers · Bras levés · Basse roulante · Trance corrosive · Dernier morceau · Aube sur Ibiza |
| **Electro** | Electro-funk de Detroit, EBM, syncopes et rafales | Planète funk · Basse de Detroit · Robot-funk · EBM · Aquatique · Vocodeur · Breakdance · Industrie · Boîte à rythmes · Cyborg · Métro fantôme · Court-circuit · Smurf · Miami · Pas glissé · Ordre et cadence |
| **Acid** | Glissandos et accents façon 303 | Acide n°1 · Squelch · Chicago · Résonance · Spirale acide · 303 nocturne · Rave 89 · Bouillon · Acide n°2 · Sourire jaune · Filtre qui s'ouvre · Tuyau percé · Citron vert · Machine argentée · Triolet corrosif · Lendemain de rave |
| **Cosmique** | Synthés de l'espace, à la Jean-Michel Jarre et Vangelis | Orbite · Laser · Planétarium · Aurore boréale · Station spatiale · Pulsar · Nébuleuse · Comète · Vent solaire · Anneaux de Saturne · Voile de photons · Sonde lointaine · Module lunaire · Trou noir · Constellation · Grand orgue stellaire |
| **Italo disco** | Basses en octaves, mélodies chantantes, Milan et la Riviera | Ligne italo · Riviera · Cœur de vinyle · Nuit à Milan · Mélodie en vitrine · Doubles croches · Après minuit · Lumières de la ville · Vespa · Adriatique · Glace à l'italienne · Discothèque Paradiso · Parasol · Téléphone rose · Dernier slow · Basse de Turin |
| **Synthwave** | Les années 80 revues de nuit : néon, cassette, autoroute violette | Néon rouge · Coucher de soleil rétro · Course de nuit · Cassette · VHS · Détective · Grille laser · Générique 1986 · Autoroute violette · Arcade fermée · Moteur V8 · Plage en hiver · Cabine téléphonique · Chrome · Poursuite · Générique de fin |
| **Motorik** | Le battement krautrock qui avance sans jamais s'arrêter | Route motorik · Ligne d'horizon · Ville nouvelle · Harmonie · Grappe · Forêt noire · Kosmische · Tunnel · Kilomètre zéro · Bitume · Essuie-glaces · Ruhr · Ligne blanche · Autorail · Pont suspendu · Plein phare |
| **Minimalisme** | Boucles courtes et longueurs impaires, à la Reich, Glass et Riley | Phase · Orgue en triolets · Motifs en do · Cinq contre quatre · Sept contre huit · Pulsation · Additif · Bourdon · Deux marteaux · Gamelan imaginaire · Soustractif · Vitres · Main gauche · Neuf temps · Canon · Mailloches |
| **Techno hypnotique** | Une idée, répétée jusqu'à la transe, sous les stroboscopes | Hangar · Boucle infinie · Stroboscope · Sous-sol · Fer · Béton · Heure de pointe · Aube grise · Courant alternatif · Ventilateur · Porte coupe-feu · Transe noire · Sept heures du matin · Presse hydraulique · Pupilles · Mur du son |
| **Modulaire** | Côte ouest et Eurorack : hasard, triggers, glissés de tension | Côte ouest · Huit pas · Horloge divisée · Échantillonneur-bloqueur · Cloches de métal · Cascade de triggers · LFO sur la hauteur · Patch du café · Bruit filtré · Fibonacci · Porte logique · Enveloppe lente · Tension de commande · Registre à décalage · Câble mal branché · Quantificateur |
| **Chiptune** | Consoles 8 bits : arpèges éclair et carrés qui piquent | Niveau 1 · Boss final · Bonus · Donjon · Accord éclair · Écran titre · Plateformes · Partie terminée · Grotte sous-marine · Vaisseau pixel · Potion · Château de pixels · Chrono · Niveau de glace · Pièces d'or · Sauvegarde |
| **Dub techno** | Accords courts, échos, et beaucoup d'air entre les notes | Bassin d'écho · Profondeur · Brume de quai · Station dub · Gouttes · Chaleur · Fréquence fantôme · Contretemps seul · Accord noyé · Ferry de nuit · Buée · Écho à trois temps · Vinyle usé · Marée haute · Quartier portuaire · Lanterne |
| **Polymétrie** | Des bandes de longueurs différentes : ça tourne sans se répéter | Cinq contre seize · Trois horloges · Mélodie qui glisse · Planètes · Métier à tisser · Moteur bancal · Visites rares · Engrenages · Semaine boiteuse · Gamelan désaccordé · Rafale vagabonde · Hasard réglé · Cloches du dimanche · Basse et son ombre · Quatre roues · Treize à table |
| **Robōtariis** | Usines endormies, signaux perdus, gammes japonaises | Signal Robōtariis · Usine endormie · Rouille et néons · Hirajōshi mécanique · Radio pirate · Pas de géant · Circuit imprimé · Dernière transmission · Veilleur de nuit · Fonderie · Chant des turbines · Jardin d'antennes · Androïde mélancolique · Balise 47 · Marché aux pièces · Réveil des machines |

**Ce qu'ils ont dans le ventre** : chaque motif se sert de ce qu'un pas sait faire. Accents et notes douces, notes liées, glissandos façon 303, rafales, notes qui ne jouent qu'une fois sur deux ou sur quatre. Certains ont des longueurs impaires (3, 5, 7, 9, 11, 13, 15 pas) qui se décalent sur la mesure à chaque tour.

**Pour s'en servir** :

- Un clic charge le motif dans l'emplacement affiché. En lecture, on l'entend tout de suite, et on peut passer d'un motif à l'autre sans fermer la fenêtre.
- Chaque motif a un aperçu, une description, sa longueur, sa division, son tempo et son timbre.
- **Avec tempo, division, timbre** (Oui/Non) : le style règle aussi le tempo, la division, le sens, les octaves, le swing et le timbre. Avec Non, seules les notes sont chargées. La gamme, la mesure et le MIDI ne bougent jamais.
- **Annuler** remet le motif et les réglages d'avant.
- Les motifs marchent aussi en **mode accord** : leur rythme et leurs accents égrènent l'accord que tu tiens.
- Une fois chargé, un motif est à toi : modifie-le, enchaîne-le avec d'autres, exporte-le en MIDI.

### Tes propres motifs

Dans la bibliothèque, **＋ Enregistrer le motif** range le motif affiché parmi tes motifs :

- un **nom**, un **style** à toi (« Live du samedi », « Intros »…) et une **description** ;
- **avec ses réglages** (tempo, division, sens, octaves, swing, timbre) ou **notes seules** ;
- tes styles apparaissent en haut de la bibliothèque, sous **MES MOTIFS**, avec un aperçu de chaque motif ;
- **Modifier** change le nom, le style ou la description ; **← Motif** remplace un motif perso par le motif affiché ; **Supprimer** demande confirmation ;
- **Renommer le style** renomme tout un style d'un coup.

**Partager** : « Exporter ce style » ou « Tout exporter » écrit un fichier `.json`. « Importer » ajoute les motifs d'un ou plusieurs fichiers, les tiens ou ceux de quelqu'un d'autre. Un motif déjà présent n'est pas importé deux fois.

Les motifs perso sont rangés à part, dans `~/Library/Application Support/Arpege/motifs-perso.json` : mettre l'app à jour ne les touche pas.

## Ce qu'elle fait

### Un motif, transposé par la touche

- **Motif de 1 à 32 pas** : chaque pas est une note placée entre −12 et +12 demi-tons de la touche jouée.
- **Transposition à la touche** : la dernière touche tenue donne la tonalité. Les noms de notes de la grille changent pour montrer ce qui sonne vraiment. La touche « neutre », Do 3 par défaut, joue le motif tel qu'il est écrit.
- **Deux modes** :
  - **Maintien** : le motif continue quand on lâche la touche.
  - **Touche** : le motif ne joue que tant qu'une touche est enfoncée.
  - Avec l'option **relance**, chaque nouvelle touche fait repartir le motif au pas 1.
- **Réglages de lecture** : tempo (avec TAP), division (1/4, 1/8, 1/8T, 1/16, 1/16T, 1/32), swing, sens (avant, arrière, aller-retour, hasard), répétition sur 1 à 4 octaves.
- **8 emplacements de motifs** (A à H), à remplir depuis la [bibliothèque de 304 motifs](#304-motifs-prêts-à-jouer).
- **Outils sur le motif** : décaler, transposer d'un demi-ton, motif au hasard, effacer, copier-coller, revenir au motif d'origine.

### Polymétrie, tours et Fill

![Un motif de 16 pas avec des accents sur 5 et des durées sur 7](docs/polymetrie.png)

Trois façons de faire vivre un motif sans le réécrire. Pour les entendre tout de suite, charge un motif du style **Polymétrie** dans la bibliothèque.

- **Polymétrie** : les bandes vélocité, durée, proba et rafale peuvent tourner chacune sur leur propre longueur. Clique sur le petit **=** à gauche d'une bande et choisis un nombre de pas, de 1 à 32. Des accents sur 5 pas contre 16 notes ne retombent en place qu'au bout de 80 pas. **= motif** raccroche la bande.
- **Tours** : la bande **TOUR** dit quand un pas joue. **2:4** = au 2e tour sur 4, **1:2** = un tour sur deux, jusqu'au 8e tour sur 8. En lecture, le numéro du tour s'affiche et les pas qui attendent leur tour s'effacent.
- **FILL** : tiens le bouton, ou la touche **V**, et le motif s'emballe en rafales et en sauts d'octave. Relâche, il reprend exactement où il en serait. Pour composer ton propre Fill, donne à des pas la condition **Pendant le Fill** ; **Sauf Fill** fait l'inverse.

L'export MIDI suit les longueurs et les tours : le clip dure le temps que tout retombe en place, 64 passages au plus. Le Fill, lui, se joue en direct et n'est pas exporté.

### Muter et Euclide

- **MUTER** fait varier le motif par petites touches : à chaque clic, 1 à 3 pas changent. Une note glisse vers une voisine du motif (octave, quarte, quinte), un accent se déplace, un silence se met à jouer ou un pas se tait, une rafale ou un pas incertain apparaît. Chaque clic part de la variante en cours, on peut donc faire dériver un motif de clic en clic. Ce qui a changé s'affiche à côté du bouton.
- **↶** revient à la variante d'avant, autant de fois qu'il y a eu de mutations. Le compteur dit combien sont en réserve. Si tu retouches le motif à la main, la variante est gardée telle quelle.
- **Euclide** répartit des coups aussi régulièrement que possible sur des pas : E(3,8) donne le tresillo, E(5,16) un motif de bossa, E(7,16) une figure techno. Tu règles les **coups**, les **pas** et la **rotation**. Le rythme s'affiche en cercle et s'entend en direct pendant la lecture.
  - **Mélodie** pose les notes du motif, dans l'ordre, sur les coups.
  - **Tonique** met tous les coups sur la touche jouée.
  - **Montée** fait grimper les coups sur l'accord : 0, 3, 7, 12.
  - **Annuler** rend le motif d'avant ; **Garder**, ou un clic ailleurs, garde le rythme.

### Mode accord

![Mode accord : Do Mi Sol égrené, grille en degrés](docs/accord.png)

Dans le panneau JEU, **mode : Accord**. Arpège égrène alors l'accord tenu au lieu de transposer le motif.

**24 ordres de jeu**, avec un exemple pour chacun dans le menu :

| Famille | Ordres |
|---|---|
| Classiques | montée, descente, montée-descente, montée-descente avec les bouts doublés, descente-montée (simple ou bouts doublés), ordre joué, accord plaqué |
| Convergent, pouce, auriculaire | convergent, divergent, convergent puis divergent, pouce (montée ou montée-descente), auriculaire (montée ou montée-descente) |
| Hasards | hasard, hasard sans redite (toutes les notes passent avant de revenir), hasard figé (un ordre tiré puis répété), marche au hasard (toujours une note voisine) |
| En plus | escalier (1 2 3, 2 3 4…), une sur deux, rebond d'octave, renversements (la basse passe en haut à chaque tour), gratté (égrené comme une guitare, vers le haut puis vers le bas) |

**La grille reste active**. Le motif donne le rythme, les accents, la durée, la probabilité, les rafales, les liaisons et les glissandos. Trois façons de l'utiliser :

- **Rythme** : chaque pas allumé joue la note suivante de l'accord ;
- **Décalé** : pareil, et la hauteur du pas s'ajoute à la note (+12 = une octave au-dessus, +7 = une quinte) ;
- **Degrés** : chaque pas choisit une note de l'accord. La grille affiche alors 1, 2, 3… et les octaves (↑1, ↓1).

**Réglages** :
- octaves (1 à 4), au-dessus, au-dessous ou des deux côtés ;
- chaque note répétée 1 à 4 fois ;
- en maintien, l'accord reste après qu'on a lâché les touches ;
- une gamme à tonique fixe ramène l'accord dans la gamme.

Au clavier MIDI ou au clavier de l'ordinateur, on tient l'accord. **À la souris**, en maintien, chaque clic sur le piano ajoute la note à l'accord ou l'en retire. L'accord s'affiche en haut et s'allume sur le piano. L'export MIDI suit le mode accord, sur un tour complet de l'accord.

### Chaque pas a sa vie

![Chaîne de motifs, numéros de pas, notes liées et glissandos](docs/chaine-liens.png)

Sous la grille, une bande par réglage :

- **VÉL** et **DURÉE** : force de frappe et longueur de la note ;
- **PROBA** : la chance, de 0 à 100 %, que le pas joue à chaque passage. Un pas incertain a un contour pointillé ;
- **RAFALE** (ratchet) : 1 à 4 notes en rafale dans le pas, sa cellule est découpée en autant de frappes ;
- **LIEN** vers le pas suivant :
  - **lié** ⌒ : la note tient jusqu'au pas suivant, sans être rejouée si c'est la même, et s'enchaîne sans coupure sinon ;
  - **glissando** ⟋ : un glissé vers la note suivante, comme à la harpe, par les notes de la gamme choisie, ou par tous les demi-tons sans gamme.

Au-dessus de la grille, une **touche par pas** : claire, le pas joue ; sombre, il se tait. Un clic l'allume ou l'éteint, un glisser en change plusieurs. Elle porte le numéro du pas, en gras sur les temps, avec un voyant orange sur les débuts de mesure. En lecture, la touche du pas joué s'enfonce et s'allume.

La grille se lit comme une partition : papier clair, une touche de piano par ligne, un temps sur deux ombré, le nom de la note écrit dedans ou juste à côté. Les lignes hors de la gamme sont grisées et le pas en cours passe au noir. Le bouton **⤢**, à gauche des touches, replie les réglages et donne toute la hauteur aux notes : pratique dans une petite fenêtre.

### Enchaîner les motifs

La barre **CHAÎNE** joue une suite de motifs en boucle, comme `A A B E` dans la capture ci-dessus. Chaque motif joue un passage complet avant le suivant.

- La case qui joue s'allume, et l'éditeur suit le motif en cours.
- « + motif » ajoute un motif à la fin, un clic sur une case la retire, On/Off joue la chaîne ou le motif choisi.
- Hors chaîne, choisir un motif pendant la lecture le met en attente (« … ») : il prend le relais à la fin du motif en cours.

### Toutes les mesures

![Choix de la mesure, ici 6/8](docs/mesure.png)

- 24 mesures toutes prêtes, de 2/4 à 12/8, plus les impaires (5/16, 7/16, 11/16, 13/16, 15/16) et les irrationnelles (15/6, 7/6, 5/6, 4/3…).
- Ou n'importe quelle mesure : le nombre de temps et la valeur du temps vont de 1 à 32.
- La grille marque les mesures et les temps. Les mesures composées (6/8, 9/8, 12/8) sont groupées par trois. Quand un temps ne tombe pas pile sur un pas, comme en 15/6, la barre se place sur le pas le plus proche.
- **Motif = 1 mesure** règle la longueur du motif sur une mesure entière.

La mesure ne change pas les notes jouées : elle découpe la grille et s'écrit dans l'export MIDI.

### Export MIDI et Ableton Live

Le bouton `⤓ .MID` exporte un cycle complet : le motif affiché, ou toute la chaîne si elle est active. L'export reprend la tonalité de la dernière touche jouée, le tempo et la mesure.

- **Clic** : enregistrer un fichier MIDI standard.
- **Glisser le bouton** dans Ableton Live : il devient directement un clip MIDI dans la piste. Cela marche aussi vers Logic, Bitwig ou le Finder.

L'export reprend les liaisons, glissandos, ratchets, gamme, swing et octaves. La probabilité n'est pas tirée au sort : tous les pas allumés sont écrits. Un fichier MIDI n'accepte que 2, 4, 8, 16… comme valeur du temps : 15/6 y devient 15/8, sans changer les notes.

### Quantification sur une gamme

136 gammes en 15 familles, avec recherche :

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

### Son, MIDI et horloge

- **Son intégré** : 20 timbres General MIDI tirés de la banque fournie avec macOS, avec réverbe et volume.
- **Deux vumètres à aiguille**, toujours visibles en haut à droite. **SON** mesure le vrai niveau du synthé interne, en crête, avant le réglage de volume. **MIDI** montre la vélocité de chaque note envoyée : il bouge aussi quand le synthé est muet.
- **Trois potards** : swing, volume, réverbe. On tourne en glissant vers le haut ou le bas ; un double-clic remet la valeur d'origine.
- **MIDI** :
  - l'app crée un **port virtuel « Arpège »**, visible comme entrée dans Logic, MainStage, Ableton, VCV Rack… ;
  - elle peut aussi sortir directement vers un appareil ;
  - les canaux d'entrée et de sortie se filtrent.
- **Horloge MIDI** :
  - **externe** : Arpège suit l'horloge reçue sur l'entrée MIDI (Logic, boîte à rythmes, Digitakt…). Start, Stop et Continue le lancent, l'arrêtent ou le font reprendre, et le tempo reçu s'affiche. Une touche jouée part au prochain pas, calée sur l'horloge ;
  - **interne** : Arpège peut envoyer son horloge (24 impulsions par noire) avec Start et Stop, pour que d'autres machines le suivent.
- **Sauvegarde automatique** dans `~/Library/Application Support/Arpege/arpege.json`. Les réglages et motifs des anciennes versions sont repris tels quels.

## Jouer

| Où | Quoi |
|---|---|
| Bouton ⤢, à gauche des touches des pas | Grande grille : replie les réglages des pas, les lignes gagnent leur place. Un second clic les remet |
| Grille | Un clic pose la note, un second clic sur la même note éteint le pas, un glisser remplit plusieurs pas |
| Touches des pas | Un clic allume ou éteint le pas, un glisser en change plusieurs. La note écrite est gardée |
| Potards SWING / VOLUME / RÉVERBE | Glisser vers le haut ou le bas, double-clic pour la valeur d'origine |
| Emplacements A à H | Chaque touche montre les vraies notes du motif. Voyant allumé : il joue ; voyant qui clignote : il attend la fin du motif en cours |
| Bandes VÉL / DURÉE / PROBA / RAFALE | Cliquer ou glisser pour régler chaque pas. Un pas incertain a un contour pointillé sur la grille, et un ratchet découpe sa cellule en autant de frappes |
| Panneau JEU, mode Accord | Ordre, grille (Rythme, Décalé, Degrés), côté des octaves, répétition |
| Piano, mode accord + maintien | Un clic ajoute ou retire une note de l'accord ; « Vider l'accord » repart de zéro |
| Bibliothèque, MES MOTIFS | Enregistrer le motif affiché, modifier, remplacer, supprimer, importer, exporter |
| Bande LIEN | Un clic fait tourner : aucun lien → lié ⌒ → glissando ⟋. Sur la grille, une courbe relie les notes liées et un pointillé en pente montre le glissando |
| Bouton MESURE | Préréglages, ou temps et valeur libres ; « Motif = 1 mesure » |
| BIBLIOTHÈQUE | Un clic sur un motif le charge ; « Annuler » revient en arrière |
| Barre CHAÎNE | « + motif » ajoute un motif à la fin de la chaîne, un clic sur une case le retire, On/Off joue la chaîne ou le motif choisi |
| `⤓ .MID` | Clic : enregistrer en fichier MIDI · glisser : déposer le clip dans Live, Logic ou le Finder |
| Nom du motif | Double-clic pour renommer, Entrée ou Échap pour valider |
| Piano à l'écran | Jouer à la souris (on peut glisser d'une touche à l'autre) |
| Clavier de l'ordi (AZERTY) | `Q S D F G H J K L M` = touches blanches · `Z E T Y U O P` = touches noires |
| | `W` / `X` = octave −/+ · `espace` = lecture/arrêt · `V` tenu = Fill · `1`…`8` = motifs A…H |

Les touches sont reconnues par leur position physique. Sur un clavier QWERTY, ce sont donc les mêmes emplacements : `A S D F…` et `W E T Y U…`.

Les octaves suivent la convention française : le Do central (MIDI 60) s'appelle Do 3.

## Versions

| Version | Nouveautés |
|---|---|
| 1.14 | La grille claire : papier ivoire, touches de piano, notes nommées, temps ombrés ; bouton « grande grille » |
| 1.13 | La machine dessinée : une touche lumineuse par pas, emplacements avec le dessin du motif, faders, potards, vumètres qui suivent le vrai son et les vraies notes, clavier en relief |
| 1.12 | La bibliothèque double : 16 motifs par style, 304 en tout |
| 1.11 | Polymétrie, pas conditionnels et Fill, avec 8 motifs polymétriques (152 en tout) ; la barre d'outils tient dans une petite fenêtre |
| 1.10.1 | Tourne dès macOS 12.3 (Monterey) au lieu de macOS 13 |
| 1.10 | Muter : variantes du motif en un clic, avec retour arrière · Générateur euclidien |
| 1.9 | 64 nouveaux motifs en 8 styles : 144 en tout |
| 1.8 | Motifs perso dans la bibliothèque : enregistrer, ranger, partager |
| 1.7 | Mode accord : 24 ordres de jeu, grille en rythme, décalé ou degrés |
| 1.6 | Bibliothèque de 80 motifs en 10 styles |
| 1.5 | Mesure réglable (3/4, 6/8, 15/16, 15/6…) |
| 1.4 | Chaînage de motifs, notes liées, glissandos, numéros de pas, export MIDI avec glisser-déposer vers Ableton Live |
| 1.3 | Probabilité et ratchets par pas |
| 1.2 | Quantification sur 136 gammes |
| 1.1 | Synchro horloge MIDI, entrée et sortie |
| 1.0 | Première version |

## Feuille de route

### Bibliothèque

- **Encore plus de motifs**, dans de nouveaux styles.

## Construire

Les seuls Command Line Tools suffisent, Xcode n'est pas nécessaire :

```bash
bash build_app.sh            # → build/Arpège.app
bash build_app.sh --install  # copie aussi dans ~/Applications
```

Le script compile Apple Silicon et Intel séparément, puis assemble les deux en une app universelle qui vise macOS 12.3 ; le commentaire en tête de `build_app.sh` explique pourquoi.

L'app est signée « ad hoc », sans notarisation Apple. Pour le premier lancement d'une copie téléchargée, voir [Télécharger](#télécharger).

`bash scripts/manuel/faire_manuel.sh` refait le manuel PDF à partir de l'app : captures, motifs et gammes sont repris du code. Il demande `ffmpeg`, `python3` et Google Chrome.

## Organisation du code

| Fichier | Rôle |
|---|---|
| `Sequencer.swift` | Moteur de lecture, qui tourne en tâche de fond à haute priorité et s'appuie sur l'horloge précise de la machine (`mach_absolute_time`) : pas, swing, sens, octaves, fins de notes, liaisons, glissandos, chaîne |
| `Chord.swift` | Mode accord : les 24 ordres et le moteur qui égrène l'accord |
| `Groove.swift`, `GrooveViews.swift` | Polymétrie, tours et Fill : les règles, communes à la lecture et à l'export, puis les contrôles |
| `Mutate.swift`, `MutateViews.swift` | Muter et Euclide : la logique, testable seule, puis les boutons et le panneau |
| `UserPresets.swift` | Motifs perso : format du fichier, import et fusion |
| `Library.swift`, `LibraryMore.swift`, `LibraryPicker.swift` | Les 304 motifs (une ligne de texte par motif) et la fenêtre de la bibliothèque |
| `ClipExport.swift` | Rendu d'un motif ou de la chaîne en fichier MIDI standard (format 0, 480 tics par noire) |
| `MIDI.swift` | CoreMIDI : entrée, port virtuel, sortie vers un appareil |
| `Synth.swift` | Son intégré : AVAudioUnitSampler, banque General MIDI du système (`gs_instruments.dls`), réverbe |
| `Machine.swift`, `Meter.swift` | Les pièces dessinées (touches, potards, vumètres, écran, mémoires) et le calcul des aiguilles |
| `Store.swift` | Motifs, réglages, sauvegarde JSON, clavier de l'ordinateur |
| `Grid.swift` | Grille, bandes de réglage par pas, piano, dessinés avec `Canvas` |
| `ContentView.swift`, `Theme.swift` | Interface et charte (noir, orange `#F97316`, Menlo) |

## Licence

[MIT](LICENSE) — libre d'usage, de modification et de redistribution.
