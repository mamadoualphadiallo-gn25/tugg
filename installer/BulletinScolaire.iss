#define AppVersion GetEnv("APP_VERSION")
#define PublishDir GetEnv("PUBLISH_DIR")
#define OutputDir GetEnv("OUTPUT_DIR")

[Setup]
AppId={{9B869378-6C78-44AB-ACAF-6A728D436041}
AppName=Bulletin Scolaire
AppVersion={#AppVersion}
AppPublisher=Complexe Scolaire Nialy International de Guinée
DefaultDirName={autopf}\BulletinScolaire
DefaultGroupName=Bulletin Scolaire
OutputDir={#OutputDir}
OutputBaseFilename=BulletinScolaire-Setup
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=admin
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName=Bulletin Scolaire

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "desktopicon"; Description: "Créer une icône sur le bureau"; GroupDescription: "Raccourcis :"; Flags: unchecked

[Files]
Source: "{#PublishDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Bulletin Scolaire"; Filename: "{app}\bulletin_scolaire.exe"
Name: "{autodesktop}\Bulletin Scolaire"; Filename: "{app}\bulletin_scolaire.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\bulletin_scolaire.exe"; Description: "Lancer Bulletin Scolaire"; Flags: nowait postinstall skipifsilent
