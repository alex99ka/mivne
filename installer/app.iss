; Windows installer. Built by tool/build_windows.sh (or by hand with
; `iscc /DAppVersion=1.2.3 installer\app.iss`). Saved as UTF-8 *with BOM*:
; Inno Setup reads Hebrew only from a BOM file; keep it when editing.
; Per-user install: no administrator prompt, an uninstaller in Settings > Apps.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#define AppName "מבנה המחשב"
#define AppExe "mivne.exe"
; Both ids are also in lib/study/reminder.dart, the first one in main.cpp.
#define ModelId "com.alex99ka.mivne"
#define ToastId "51CE0F39-4D9C-492A-9C15-FA365129B6B4"

[Setup]
; Never change AppId: it is how an update recognises the installed copy.
; A new app generates its own once (python -c "import uuid;print(uuid.uuid4())").
AppId={{037ED43F-6E72-4F46-BAD4-85B6C6FB530E}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=alex99ka
DefaultDirName={localappdata}\Programs\Mivne
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
; The updater looks for "-setup-" and ".exe" (lib/core/update.dart, assetFor).
OutputBaseFilename=mivne-setup-{#AppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; An update closes the running app instead of failing on a locked file.
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "he"; MessagesFile: "compiler:Languages\Hebrew.isl"

[Tasks]
Name: "desktopicon"; Description: "קיצור דרך בשולחן העבודה"

[Files]
; The Flutter release bundle, with the Visual C++ runtime copied in by the
; workflow so the app starts on a PC that never installed it.
Source: "..\build\windows\x64\runner\Release\*"; Excludes: "*.lib,*.exp"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; AppUserModelID: "{#ModelId}"; AppUserModelToastActivatorCLSID: "{#ToastId}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; AppUserModelID: "{#ModelId}"; Tasks: desktopicon

[Registry]
; Clicking a reminder opens the app when it is closed. The second key is
; written by the app itself.
Root: HKCU; Subkey: "Software\Classes\CLSID\{{{#ToastId}}\LocalServer32"; ValueType: string; ValueData: """{app}\{#AppExe}"""
Root: HKCU; Subkey: "Software\Classes\CLSID\{{{#ToastId}}"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\{#ModelId}"; Flags: dontcreatekey uninsdeletekey

[Run]
; Not skipifsilent: the updater's "update now" runs this with /SILENT and the
; new version should open when done. Closing the window with an update ready
; runs it with /VERYSILENT /nolaunch=1: closed on purpose, so not reopened.
Filename: "{app}\{#AppExe}"; Description: "פתיחת {#AppName}"; Flags: nowait postinstall; Check: Launch

[Code]
function Launch: Boolean;
begin
  Result := ExpandConstant('{param:nolaunch|0}') <> '1';
end;
