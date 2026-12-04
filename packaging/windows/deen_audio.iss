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
; Installs for the current user without an administrator prompt
; ({autopf} is then %LOCALAPPDATA%\Programs). "Install for all users" stays
; available from the dialog, and an upgrade keeps the mode of the existing
; install (v0.1.0 defaulted to all users).
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
; The Flutter engine needs Windows 10 (1809) or later.
MinVersion=10.0.17763
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; The app normally keeps running in the tray after its window is closed.
; The runner holds these mutexes (windows/runner/single_instance.h), so
; setup and uninstall can tell and ask the user to quit it first.
AppMutex=DeenAudio.SingleInstance,Global\DeenAudio.SingleInstance
; v0.1.0 has no mutex, so for that upgrade the Restart Manager has to close
; the app. A plain close request only hides the window to the tray, hence
; "force". The app is started again by [Run], not by the Restart Manager.
CloseApplications=force
RestartApplications=no
OutputDir={#OutputDir}
OutputBaseFilename=deen-audio-{#AppVersion}-windows-x64-setup
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\deen_audio.exe
UninstallDisplayName=Deen Audio
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
LicenseFile=..\..\LICENSE

[Messages]
SetupAppRunningError=Deen Audio is still running. It may be hidden in the system tray, next to the clock (click the ^ arrow to see every icon).%n%nRight-click its icon and choose "Quit Deen Audio", then click OK to continue, or Cancel to exit.
UninstallAppRunningError=Deen Audio is still running. It may be hidden in the system tray, next to the clock (click the ^ arrow to see every icon).%n%nRight-click its icon and choose "Quit Deen Audio", then click OK to continue, or Cancel to exit.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Deen Audio"; Filename: "{app}\deen_audio.exe"
Name: "{autodesktop}\Deen Audio"; Filename: "{app}\deen_audio.exe"; Tasks: desktopicon

[Registry]
; Written by the app the first time it shows a notification (toast
; registration for the id DeenAudio.DeenAudio). Setup never creates them; it
; only removes them on uninstall, so "Deen Audio" does not linger in the
; Windows notification settings.
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\DeenAudio.DeenAudio"; Flags: dontcreatekey uninsdeletekey
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\PushNotifications\Backup\DeenAudio.DeenAudio"; Flags: dontcreatekey uninsdeletekey

[Run]
Filename: "{app}\deen_audio.exe"; Description: "{cm:LaunchProgram,Deen Audio}"; Flags: nowait postinstall skipifsilent

[Code]
// Uninstall removes the program only. The user's data (database, bookmarks,
// settings, downloaded recitations) lives in %APPDATA%\Deen Audio\Deen Audio
// (CompanyName\ProductName in windows\runner\Runner.rc) and is kept, so a
// reinstall picks it up again. Say so, with the folder, instead of leaving
// it there silently.
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  DataDir: String;
begin
  if (CurUninstallStep = usPostUninstall) and not UninstallSilent then
  begin
    DataDir := ExpandConstant('{userappdata}\Deen Audio\Deen Audio');
    if DirExists(DataDir) then
      MsgBox('Deen Audio was removed.' + #13#10 + #13#10 +
        'Your data was kept: bookmarks, settings and downloaded recitations are still in' + #13#10 +
        DataDir + #13#10 + #13#10 +
        'Delete that folder if you no longer want them. If you install Deen Audio again, it will use them.',
        mbInformation, MB_OK);
  end;
end;
