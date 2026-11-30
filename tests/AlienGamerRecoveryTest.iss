#define TestVersion "1.9.3"

[Setup]
AppId=AlienGamerMode-RecoveryTest
AppName=AlienGamer Mode - Recovery Test
AppVersion={#TestVersion}
DefaultDirName={localappdata}\AlienGamerModeRecoveryTest\App
DisableProgramGroupPage=yes
UsePreviousAppDir=no
PrivilegesRequired=lowest
Uninstallable=no
OutputDir=..\build\recovery-test
OutputBaseFilename=AlienGamerMode-Recovery-Test-Setup
VersionInfoVersion={#TestVersion}.0
VersionInfoDescription=Isolated AlienGamer Mode recovery test
Compression=lzma2
SolidCompression=yes

[Files]
Source: "..\src\AlienGamerModeAgent.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\src\AlienGamer.*.psm1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\src\native\AlienGamerTheme.cs"; DestDir: "{app}\native"; Flags: ignoreversion
Source: "..\src\native\AlienGamerProcessHost.cs"; DestDir: "{app}\native"; Flags: ignoreversion
Source: "..\src\locales\*.json"; DestDir: "{app}\locales"; Flags: ignoreversion
Source: "..\assets\AlienGamerMode.ico"; DestDir: "{app}\assets"; Flags: ignoreversion
Source: "Launch-RecoveryTest.vbs"; DestDir: "{app}"; Flags: ignoreversion
Source: "Launch-RecoveryTest.ps1"; DestDir: "{app}"; Flags: ignoreversion

[INI]
Filename: "{app}\recovery-test.ini"; Section: "RecoveryTest"; Key: "Mode"; String: "Isolated"

[Code]
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    if not SaveStringToFile(ExpandConstant('{app}\product-version.txt'), '{#TestVersion}', False) then
      RaiseException('Could not write the test version marker.');
end;
