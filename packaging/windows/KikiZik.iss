[Setup]
AppId=KikiZik
AppName=KikiZik
AppVersion={#AppVersion}
DefaultDirName={localappdata}\Programs\KikiZik
DefaultGroupName=KikiZik
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=KikiZik-Windows-x64-Setup
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\kikizik.exe
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Files]
Source: "{#BundleDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\KikiZik"; Filename: "{app}\kikizik.exe"

[Run]
Filename: "{app}\kikizik.exe"; Description: "{cm:LaunchProgram,KikiZik}"; Flags: nowait postinstall skipifsilent
