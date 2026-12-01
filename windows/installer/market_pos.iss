; Inno Setup Script for Fresh Mini-Market Offline POS (Windows Desktop)
; Build release binary first: flutter build windows --release

#define MyAppName "Fresh Mini-Market POS"
#define MyAppVersion "1.0.0"
#define MyAppExeName "flutter_cashier.exe"

[Setup]
AppId={{7A1E6C90-4D32-4F55-9D1C-5E48D9A2F011}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
DefaultDirName={autopf}\FreshMiniMarketPOS
DefaultGroupName={#MyAppName}
OutputDir=..\..\build\windows\installer
OutputBaseFilename=FreshMiniMarketPOS_Setup_{#MyAppVersion}
Compression=lzma
SolidCompression=yes
WizardStyle=modern
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
