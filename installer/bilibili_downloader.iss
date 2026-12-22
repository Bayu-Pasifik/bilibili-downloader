; Dipanggil oleh tool\package.ps1, yang menyiapkan SourceDir dan AppVersion.
#define AppName "Bilibili Downloader"
#define AppExe "bilibili_downloader.exe"

[Setup]
AppId={{5B0B7C7E-9D0B-4C55-9F1E-2A6C3B8E7D41}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Bayu-Pasifik
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
; Per pengguna: tanpa admin, dan yt-dlp di dalamnya bisa memperbarui diri.
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=BilibiliDownloader-{#AppVersion}-{#Kind}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
; Update dari dalam aplikasi berjalan silent lalu membuka aplikasi lagi.
Filename: "{app}\{#AppExe}"; Flags: nowait; Check: Relaunch

[Code]
function Relaunch: Boolean;
begin
  Result := ExpandConstant('{param:relaunch|0}') = '1';
end;
