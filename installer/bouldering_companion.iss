; Inno Setup script for Bouldering Companion.
; Produces a standard Setup.exe installer — no code-signing certificate,
; no admin elevation, no PowerShell required to install.
;
; Build: flutter build windows --release   (must run first)
; Then:  iscc installer\bouldering_companion.iss
; Output: installer\output\BoulderingCompanion-Setup-<version>.exe

#define MyAppName "Bouldering Companion"
#define MyAppVersion "1.2.0"
#define MyAppPublisher "brattynn"
#define MyAppExeName "bouldering_companion.exe"
#define MyReleaseDir "..\build\windows\x64\runner\Release"

[Setup]
AppId={{B5E1E1B0-6C9C-4B0E-9C3A-BOULDERCOMPANION}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
; No admin rights required — installs to the current user's own Program
; Files-equivalent folder, so there's no UAC prompt at all.
PrivilegesRequired=lowest
OutputDir=output
OutputBaseFilename=BoulderingCompanion-Setup-{#MyAppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\{#MyAppExeName}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Additional shortcuts:"

[Files]
Source: "{#MyReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Launch {#MyAppName}"; Flags: nowait postinstall skipifsilent
