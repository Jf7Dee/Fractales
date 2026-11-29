# Notes de version

Les grandes lignes de chaque version publiée sur GitHub, la plus récente en premier.

## Prochaine version (non publiée)

**Répartir une vidéo entre plusieurs machines**

- « Répartir… » estime la difficulté de toute la vidéo, puis propose une plage d'images par machine selon sa vitesse.
  Les plages s'ajustent à la main, et `repartition.txt` les garde dans le dossier des morceaux.
- « Reprendre des morceaux… » : chaque machine calcule sa plage dans une copie du dossier. Elle se reconnaît à son
  nom Windows, et les morceaux déjà présents ne sont pas recalculés.
- Chaque morceau porte l'empreinte du rendu qui l'a produit, vérifiée à l'assemblage. Un dossier d'un autre rendu
  est refusé, jamais effacé.
- Journal par machine. À l'assemblage, le `.log` final récapitule la plage, le temps et les sessions de chaque
  machine, le temps de calcul total et la durée réelle (les machines en parallèle).
- Le journal nomme le scénario sur toutes les machines. Sur la machine qui a réparti, la reprise retrouve le
  `.fscn` : plus de demande d'enregistrement en quittant.
- Calibration : `repartition.txt` garde le temps estimé de chaque plage. À l'assemblage, le récapitulatif compare
  estimé et réel et donne la vitesse mesurée de chaque machine, à reprendre dans « Répartir… » la fois suivante.

## 0.5.0.5 (21 novembre 2026)

- Vidéo : temps restant juste à l'entrée en perturbation (profil au palier de la vraie image, rythme des 150
  dernières images).
- À propos : version et ABI du noyau Rust, gravées dans la DLL.

## 0.5.0.4 (19 novembre 2026)

**Vitesse en zoom profond**

- BLA (approximation bilinéaire) : des sauts d'itérations en perturbation, en Delphi et en Rust (ABI 5), activés
  pour les vidéos.
- Lissage adaptatif : seuls les pixels qui en ont besoin sont suréchantillonnés, en deux passes.
- Multibrot : puissance entière par multiplications (Delphi et Rust, SIMD).

**Vidéo**

- La palette et les effets sont enregistrés dans le scénario `.fscn`, avec une bande de palette dans la fenêtre et
  « Remplacer les couleurs par celles de la vue ».
- Journal de génération : un `.log` à côté de la vidéo, une entrée par session.
- Survol calculé depuis l'étape la plus proche (le centre était faux en zoom profond).
- À l'ouverture d'un lieu, la liste des palettes retrouve la palette identique.

## 0.5.0.3 (15 novembre 2026)

**Génération de vidéos**

- Scénario d'étapes (survol ou passage, durée, pause, arrêt), rendu des images et encodage par FFmpeg.
- Trajets enchaînés aux étapes de passage, avec profil de vitesse, arrondi des passages et vitesse régulière en
  latéral.
- Encodage par morceaux de 50 images : un rendu interrompu reprend où il s'était arrêté, et le programme propose de
  le reprendre au démarrage.
- Aperçu à revoir, estimation de la durée, priorité réduite pendant le calcul.
- Fenêtre non modale avec menus : nouveau, ouvrir, enregistrer ; dossiers séparés pour les scénarios et les vidéos.
- Voir une étape dans la fenêtre principale, la remplacer par la vue ; limite d'itérations par scénario.
- Proposition d'enregistrer un scénario modifié avant de le perdre.

## 0.5.0.1 et 0.5.0.2 (début novembre 2026)

- Mise à jour automatique : vérification au démarrage, téléchargement vérifié par empreintes, échange des fichiers
  et retour arrière en cas d'échec.
- Fenêtre À propos avec recherche de mise à jour.
- Effets ajustés : épaisseur des contours limitée à 14 %, modelé à 50 % (25 % par défaut), lumière de 0 à 180°.
- Projet compatible avec Delphi CE 13 en plus de Delphi 2010.

## 0.5 (fin octobre 2026)

Première version publiée.

**Exploration**

- Formules : Mandelbrot, Multibrot, Julia (avec aperçu), Burning Ship, Tricorn, et leurs paramètres réglables.
- Navigation : zoom à la molette ou sur une zone, déplacement, historique, retour au départ, favoris, gestes sur
  tablette, plein écran.
- Zoom profond jusqu'à 1e-300 par perturbation et haute précision.
- Deux moteurs au choix : Delphi (Extended) ou Rust (DLL, SIMD).

**Couleurs**

- Palettes en dégradés, éditeur avec aperçu en direct, import `.map`, réglages sans recalcul.
- Effets : bandes, contours et relief, enregistrés dans les lieux.

**Fichiers et rendu**

- Lieux `.frac`, export PNG qui contient son lieu, rendu haute résolution par bandes avec suréchantillonnage.
- Séance conservée d'une ouverture à l'autre, et « Réinitialiser tout ».
