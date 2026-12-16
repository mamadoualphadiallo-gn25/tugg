# Bulletin Scolaire

Application de bureau Windows pour gérer une classe, saisir les notes par période et imprimer un bulletin mensuel inspiré du modèle fourni.

Le dépôt GitHub d'origine était vide. Cette version démarre donc une application neuve à partir du classeur de notes fourni et de la maquette du bulletin. Elle ne remplace pas de fonctionnalités préexistantes.

## Fonctions

- Inscription et suivi des élèves avec matricule, nom, prénom, sexe et état civil.
- Gestion des matières et des coefficients.
- Saisie des notes sur 20 par élève, matière et mois.
- Moyennes pondérées, moyennes trimestrielles et annuelles, rangs ex æquo et mentions.
- Import du classeur Excel scolaire avec les onglets « Parametre », « Inscription » et les onglets mensuels.
- Export des élèves et des notes vers Excel.
- Sauvegarde et restauration au format JSON.
- Aperçu et impression du bulletin : en-tête de l'établissement, identité de l'élève, tableau des matières, moyenne, rang, appréciation, mention et signatures.
- Données enregistrées localement. Aucun compte ou serveur distant n'est requis.

Les matières initiales reprennent celles de l'image de référence : Géographie, Mathématique, Biologie, Rédaction, Histoire, Physique, ECM, Chimie et Dictée et Questions.

## Données locales

Le fichier de travail est enregistré dans :

    %LOCALAPPDATA%\BulletinScolaire\school-data.json

Les sauvegardes JSON et les exports Excel sont enregistrés à l'emplacement choisi par l'utilisateur. La désinstallation retire l'application et ses raccourcis, mais conserve le fichier de données local.

## Installer

Téléchargez BulletinScolaire-Setup.exe depuis l'onglet Releases ou depuis les artefacts de la compilation GitHub Actions. Lancez l'installateur et suivez les étapes. L'application autonome inclut le runtime .NET et ne demande pas d'installer Node.js ou Python.

La version publiée cible Windows x64. Consultez les exigences de .NET 10 pour vérifier la compatibilité avec la version de Windows utilisée.

## Utilisation

1. Importez le classeur .xlsx fourni ou ajoutez les élèves manuellement.
2. Vérifiez l'établissement, l'année scolaire, la classe, les matières et leurs coefficients.
3. Dans Saisie des notes, choisissez le mois et la matière, renseignez les notes puis enregistrez.
4. Dans le tableau de bord, choisissez une période pour consulter les moyennes et le classement.
5. Sélectionnez un élève et choisissez Imprimer le bulletin.
6. Dans la fenêtre d'impression, sélectionnez une imprimante ou Microsoft Print to PDF pour enregistrer un PDF.
7. Utilisez Sauvegarder pour créer une copie JSON avant toute restauration ou migration.

Les cellules vides ne sont pas comptées dans une moyenne ; la note 0 est une note valide.

## Import Excel

L'importateur lit les onglets mensuels reconnus (septembre à juin), l'onglet Inscription (matricule, nom, prénom, sexe, date et lieu de naissance) et les matières/coefficient de Parametre. Les notes trimestrielles et la note finale sont recalculées à partir des mois importés. Les données importées sont fusionnées avec les données locales ; un élève ayant le même matricule est mis à jour.

Le classeur importé doit être un fichier .xlsx. L'import ne modifie pas le classeur original.

## Compiler localement

Sur Windows avec le SDK .NET 10 :

    dotnet restore tests/BulletinScolaire.Tests/BulletinScolaire.Tests.csproj
    dotnet test tests/BulletinScolaire.Tests/BulletinScolaire.Tests.csproj --configuration Release
    dotnet publish src/BulletinScolaire/BulletinScolaire.csproj --configuration Release --runtime win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:IncludeAllContentForSelfExtract=true --output artifacts/portable

Le fichier portable est produit dans artifacts/portable/BulletinScolaire.exe.

Pour créer l'installateur, installez Inno Setup puis compilez installer/BulletinScolaire.iss avec ISCC.exe. La sortie est artifacts/installer/BulletinScolaire-Setup.exe.

## Compilation GitHub Actions

Le workflow .github/workflows/build-windows.yml restaure les dépendances, exécute les tests, publie l'application autonome et construit l'installateur sur Windows. Les pushes et pull requests déclenchent la compilation ; les deux exécutables sont joints comme artefacts téléchargeables.

Pour publier une Release GitHub avec les exécutables, créez et poussez un tag de version commençant par v, par exemple v1.0.0. La Release reçoit le programme portable et l'installateur.

## Mise à jour et désinstallation

Pour mettre à jour, installez la nouvelle version par-dessus l'ancienne. Les données restent dans %LOCALAPPDATA%\BulletinScolaire. Pour désinstaller, utilisez Paramètres Windows → Applications → Bulletin Scolaire. Sauvegardez vos données avant une réinstallation si vous changez d'ordinateur.

## Résolution des problèmes

- Aucun élève n'apparaît après l'import : vérifiez la présence de l'onglet Inscription et des lignes d'élèves à partir de la ligne 6.
- Une matière manque : vérifiez qu'elle figure dans Parametre ou dans les colonnes des onglets mensuels.
- Une note n'est pas comptée : vérifiez que la cellule contient une valeur numérique de 0 à 20. Une cellule vide est ignorée.
- Pour enregistrer un PDF, choisissez Microsoft Print to PDF dans la boîte d'impression Windows.
- Si les données locales sont illisibles, restaurez une sauvegarde JSON valide depuis le bouton Restaurer.
