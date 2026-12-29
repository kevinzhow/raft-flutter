; Inno Setup script for the Rafft per-user installer, the only archive form
; WinSparkle can run. Compiled by tool/windows_installer.py, which supplies:
;   /DSourceDir=<staged bundle>  /DOutputDir=<dir>  /DOutputName=<file stem>
;   /DAppVersion=<x.y.z[-pre]>   /DNumericVersion=<x.y.z.build>
; Per-user install (no administrator prompt) so silent updates need no UAC.
; unins000.exe next to raft_flutter.exe is how the app recognises an installed
; build (portable ZIP builds never auto-update; see docs/auto-update.md).

#ifndef SourceDir
  #error SourceDir is required
#endif
#ifndef AppVersion
  #error AppVersion is required
#endif

[Setup]
; Never change AppId: it links every future update to the same installation.
AppId={{9A4A1E4B-DA33-4784-95CA-15E0D360C3B2}
AppName=Rafft
AppVersion={#AppVersion}
AppPublisher=app.raft
DefaultDirName={autopf}\Rafft
DefaultGroupName=Rafft
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename={#OutputName}
VersionInfoVersion={#NumericVersion}
VersionInfoProductName=Rafft
SetupIconFile={#SourceDir}\raft.ico
UninstallDisplayIcon={app}\raft_flutter.exe
Compression=lzma2
SolidCompression=yes
CloseApplications=yes
RestartApplications=no
DisableProgramGroupPage=yes
WizardStyle=modern

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{autoprograms}\Rafft"; Filename: "{app}\raft_flutter.exe"; AppUserModelID: "app.raft.raft_flutter"

[Run]
; Runs after silent updates too (no skipifsilent), which relaunches the app that
; WinSparkle closed before starting this installer.
Filename: "{app}\raft_flutter.exe"; Description: "Launch Rafft"; Flags: nowait postinstall

[Code]
// Setup's own CloseApplications closes a window and then needs the process gone.
// Versions up to 1.71.2+3 can stay behind after that on some PCs: no window, one
// thread, raft_flutter.exe still in use, and Setup rolls back. (runner/main.cpp
// ends the process properly since.) So first ask the app to quit the way its
// tray menu does, wait, and end such a leftover. A running app always has many
// threads, so one thread, seen twice, means a leftover. Only the copy in the
// folder being updated is touched, never a portable one elsewhere. If the app
// does not quit, Setup's own check still follows.
const
  QuitWaitMs = 20000;
  PollMs = 500;

function FindWindowEx(Parent, After: HWND; ClassName: String; Title: LongWord): HWND;
  external 'FindWindowExW@user32.dll stdcall';
function GetWindowThreadProcessId(Window: HWND; var ProcessId: LongWord): LongWord;
  external 'GetWindowThreadProcessId@user32.dll stdcall';

function InstalledProcesses: Variant;
var
  Locator, Services: Variant;
  Path: String;
begin
  Path := ExpandConstant('{app}\raft_flutter.exe');
  StringChangeEx(Path, '\', '\\', True);
  Locator := CreateOleObject('WbemScripting.SWbemLocator');
  Services := Locator.ConnectServer('.', 'root\CIMV2');
  Result := Services.ExecQuery(
    'SELECT * FROM Win32_Process WHERE ExecutablePath = "' + Path + '"');
end;

procedure RequestQuit(ProcessId: LongWord);
var
  Window: HWND;
  Owner: LongWord;
begin
  Window := FindWindowEx(0, 0, 'FLUTTER_RUNNER_WIN32_WINDOW', 0);
  while Window <> 0 do begin
    Owner := 0;
    GetWindowThreadProcessId(Window, Owner);
    if Owner = ProcessId then
      // kRaftExplicitQuitMessage in packages/raft_updater.
      PostMessage(Window, RegisterWindowMessage('Raft.QuitApplication'), 0, 0);
    Window := FindWindowEx(0, Window, 'FLUTTER_RUNNER_WIN32_WINDOW', 0);
  end;
end;

procedure CloseInstalledApp;
var
  Processes, Process: Variant;
  Waited, I, Leftovers, SeenBefore: Integer;
  ProcessId: LongWord;
begin
  Waited := 0;
  SeenBefore := 0;
  while Waited <= QuitWaitMs do begin
    Processes := InstalledProcesses;
    if Processes.Count = 0 then Exit;
    Leftovers := 0;
    for I := 0 to Processes.Count - 1 do begin
      Process := Processes.ItemIndex(I);
      ProcessId := Process.ProcessId;
      if Process.ThreadCount = 1 then begin
        Leftovers := Leftovers + 1;
        if SeenBefore > 0 then begin
          Log(Format('Ending leftover process %d', [ProcessId]));
          Process.Terminate(0);
        end;
      end else if Waited = 0 then begin
        Log(Format('Asking process %d to quit', [ProcessId]));
        RequestQuit(ProcessId);
      end;
    end;
    SeenBefore := Leftovers;
    Sleep(PollMs);
    Waited := Waited + PollMs;
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  try
    CloseInstalledApp;
  except
    Log('Closing the installed app failed: ' + GetExceptionMessage);
  end;
end;

// The app was called Raft before it was Rafft. Remove its old Start Menu entry,
// but only when it opens this installation: the official Raft app may own it.
procedure RemoveFormerShortcut;
var
  Path: String;
  Shell, Shortcut: Variant;
begin
  Path := ExpandConstant('{autoprograms}\Raft.lnk');
  if not FileExists(Path) then Exit;
  Shell := CreateOleObject('WScript.Shell');
  Shortcut := Shell.CreateShortcut(Path);
  if CompareText(Shortcut.TargetPath,
      ExpandConstant('{app}\raft_flutter.exe')) = 0 then
    DeleteFile(Path);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep <> ssPostInstall then Exit;
  try
    RemoveFormerShortcut;
  except
    Log('Former shortcut check failed: ' + GetExceptionMessage);
  end;
end;
