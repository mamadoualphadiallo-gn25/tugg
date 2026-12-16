#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif
#ifndef PublishDir
  #define PublishDir "..\artifacts\portable"
#endif
#ifndef OutputDir
  #define OutputDir "..\artifacts\installer"
#endif

[Setup]
AppId={{B78D672E-8B96-4B4B-99B4-0D9416D6A813}
AppName=Bulletin Scolaire
AppVersion={#AppVersion}
AppPublisher=Bulletin Scolaire
DefaultDirName={localappdata}\Programs\BulletinScolaire
DefaultGroupName=Bulletin Scolaire
UninstallDisplayIcon={app}\BulletinScolaire.exe
SetupIconFile=..\src\BulletinScolaire\Assets\BulletinScolaire.ico
OutputDir={#OutputDir}
OutputBaseFilename=BulletinScolaire-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
DisableProgramGroupPage=yes
CloseApplications=yes
RestartApplications=no

[Tasks]
Name: "desktopicon"; Description: "Créer un raccourci sur le bureau"; GroupDescription: "Raccourcis supplémentaires :"; Flags: unchecked

[Files]
Source: "{#PublishDir}\BulletinScolaire.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Bulletin Scolaire"; Filename: "{app}\BulletinScolaire.exe"
Name: "{autodesktop}\Bulletin Scolaire"; Filename: "{app}\BulletinScolaire.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\BulletinScolaire.exe"; Description: "Lancer Bulletin Scolaire"; Flags: postinstall nowait skipifsilent
