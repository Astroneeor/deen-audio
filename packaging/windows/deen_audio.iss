; Inno Setup script for Deen Audio (Windows x64).
; Built in CI by .github/workflows/release.yml:
;   iscc /DAppVersion=0.1.0 /DSourceDir=<repo>\build\windows\x64\runner\Release /DOutputDir=<repo>\dist packaging\windows\deen_audio.iss
; Packages only the Flutter release output folder (SourceDir).
; The installer is UNSIGNED (TODO: code signing).

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif

[Setup]
; Fixed GUID so upgrades replace the previous install. Do not change.
AppId={{6B1E2F5A-8C3D-4E7B-9A21-D3E0C4B5F801}
AppName=Deen Audio
AppVersion={#AppVersion}
AppPublisher=Deen Audio
AppPublisherURL=https://github.com/Astroneeor/deen-audio
DefaultDirName={autopf}\Deen Audio
DefaultGroupName=Deen Audio
DisableProgramGroupPage=yes
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=deen-audio-{#AppVersion}-windows-x64-setup
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\deen_audio.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
LicenseFile=..\..\LICENSE

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Deen Audio"; Filename: "{app}\deen_audio.exe"
Name: "{autodesktop}\Deen Audio"; Filename: "{app}\deen_audio.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\deen_audio.exe"; Description: "{cm:LaunchProgram,Deen Audio}"; Flags: nowait postinstall skipifsilent
