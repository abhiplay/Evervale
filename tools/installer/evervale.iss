; The Windows installer of Evervale. Build the game into build/windows first (see docs/TECHNICAL_BASELINE.md), then compile this with Inno Setup.
#define Version "0.1.6"

[Setup]
AppId={{6E0E6B1C-3D5B-4F0C-9A57-5C1B8E7D2A41}
AppName=Evervale
AppVersion={#Version}
AppVerName=Evervale {#Version} (test build)
VersionInfoVersion={#Version}
DefaultDirName={autopf}\Evervale
DefaultGroupName=Evervale
DisableProgramGroupPage=yes
DisableWelcomePage=no
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\build
OutputBaseFilename=Evervale-Setup
SetupIconFile=evervale.ico
UninstallDisplayIcon={app}\Evervale.exe
UninstallDisplayName=Evervale
WizardStyle=modern
WizardImageFile=side.png
WizardSmallImageFile=small.png
; The pictures inside are packed already: a stronger setting only makes it slower
Compression=lzma2/fast
SolidCompression=no
LZMAUseSeparateProcess=yes
LZMANumBlockThreads=4
CloseApplications=yes

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\..\build\windows\Evervale.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\build\windows\Evervale.pck"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Evervale"; Filename: "{app}\Evervale.exe"
Name: "{autodesktop}\Evervale"; Filename: "{app}\Evervale.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Evervale.exe"; Description: "{cm:LaunchProgram,Evervale}"; Flags: nowait postinstall skipifsilent
