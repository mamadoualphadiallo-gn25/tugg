# Bulletin Scolaire

Application de bureau Flutter destinée à gérer les élèves, les notes et les bulletins d’une classe. L’interface reprend les repères du modèle fourni : en-tête de la République de Guinée, couleurs du drapeau, nom de l’établissement et tableau de notes rose.

## Fonctions

- Import d’un classeur Excel au format .xlsx avec les inscriptions, les paramètres, les matières, les coefficients et toutes les notes mensuelles.
- Lecture des onglets « Inscription », « Parametre » et des mois d’octobre à juin, même si les noms de feuilles ne comportent pas d’accents.
- Fusion avec les données déjà saisies ou remplacement complet, au choix.
- Gestion des élèves, des matières, des coefficients et des notes sur 20.
- Calcul des moyennes pondérées mensuelles, des moyennes trimestrielles et annuelles, des rangs, appréciations et mentions.
- Génération et impression de bulletins PDF A4.
- Sauvegarde automatique locale et export/restauration d’une sauvegarde JSON.
- Interface de bureau adaptée aux fenêtres larges et compactes.

Les onglets trimestriels, « Note Finale », « Classement » et « Fiche élève » sont des vues calculées dans l’application à partir des notes mensuelles. Les valeurs de formule ne sont pas importées comme des notes brutes. L’onglet « Guide » n’est pas utilisé comme source de données.

## Données et confidentialité

Les données sont sauvegardées localement dans le dossier de données de l’application Windows. Aucun compte ou serveur distant n’est nécessaire. Pensez à exporter régulièrement une sauvegarde JSON depuis le bouton situé en haut de la fenêtre.

## Construire l’application Windows

Le workflow GitHub Actions ajoute le support Windows Flutter, compile l’application puis publie deux fichiers : un installateur BulletinScolaire-Setup.exe et une archive portable BulletinScolaire-Windows.zip.

Pour compiler depuis un poste avec Flutter et Visual Studio configurés :

    flutter create --platforms=windows .
    flutter pub get
    flutter build windows --release

Une compilation Windows doit être faite sur Windows. Les fichiers de compilation apparaissent dans build/windows/x64/runner/Release.

## Utiliser le classeur

1. Lancez l’application puis cliquez sur « Importer Excel ».
2. Sélectionnez le classeur scolaire au format .xlsx.
3. Choisissez « Remplacer les données » pour repartir du classeur, ou « Fusionner » pour compléter la classe actuelle.
4. Vérifiez l’établissement, l’année, la classe et les coefficients dans « Établissement et paramètres ».
5. Choisissez une période et une matière dans « Notes » pour saisir ou corriger les notes.
6. Imprimez un bulletin individuel depuis « Élèves » ou « Bulletins ».
