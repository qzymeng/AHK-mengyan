; Inno Setup 6.7。保留旧版 AppId 和注册表视图，便于原地升级。
#ifndef ReleaseVersion
  #error Use tools/Build.ps1
#endif
#define ProductId "D62B94D5-0822-4830-B8E5-03C1A198F4D2"
#define Exe "梦魇.exe"

[Setup]
AppId={{{#ProductId}}
AppName=梦魇
AppVersion={#ReleaseVersion}
AppVerName=梦魇 V{#ReleaseVersion}
AppPublisher=轻舟逸梦
AppPublisherURL=https://qzym.top
VersionInfoCompany=轻舟逸梦
AppUpdatesURL=https://github.com/qzymeng/AHK-mengyan/releases
VersionInfoVersion={#ReleaseVersion}.0
VersionInfoProductName=梦魇
VersionInfoDescription=梦魇 V{#ReleaseVersion} 安装程序
DefaultDirName={autopf64}\梦魇
DefaultGroupName=梦魇
UsePreviousAppDir=yes
UsePreviousPrivileges=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
MinVersion=10.0
WizardStyle=modern
DisableProgramGroupPage=yes
DisableDirPage=auto
SetupIconFile=..\assets\梦.ico
UninstallDisplayIcon={app}\{#Exe}
OutputDir=..\dist
OutputBaseFilename=Mengyan-Setup-{#ReleaseVersion}-x64
Compression=lzma2
SolidCompression=yes
CloseApplications=yes
RestartApplications=no
SetupMutex=Mengyan.Setup.{#ProductId}

[Languages]
Name: "zhcn"; MessagesFile: "..\.test\ChineseSimplified.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\.test\package\{#Exe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\assets\*.ico"; DestDir: "{app}\assets"; Flags: ignoreversion

[Icons]
Name: "{group}\梦魇"; Filename: "{app}\{#Exe}"
Name: "{autodesktop}\梦魇"; Filename: "{app}\{#Exe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#Exe}"; Description: "启动梦魇"; Flags: nowait postinstall skipifsilent runasoriginaluser

[Code]
const
  QueryAndWait = $00101000;  { SYNCHRONIZE | PROCESS_QUERY_LIMITED_INFORMATION }
  WM_CLOSE = $0010;
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{' + '{#ProductId}' + '}_is1';
var
  PreviousVersion, PreviousDir, LegacyExe: String;

function LegacyTaskPath: String;
var
  Service, Task, Action: Variant;
  Path: String;
begin
  Result := '';
  try
    Service := CreateOleObject('Schedule.Service');
    Service.Connect();
    Task := Service.GetFolder('\').GetTask('StartMengyan');
    if Task.Definition.RegistrationInfo.Description <> '梦魇自启动' then Exit;
    Action := Task.Definition.Actions.Item(1);
    Path := RemoveQuotes(Action.Path);
    if (CompareText(ExtractFileName(Path), '{#Exe}') = 0) and FileExists(Path) then
      Result := Path;
  except
    Log('No accessible legacy startup task.');
  end;
end;

function VersionDecision(const Old: String): Integer;
var
  Installed, Target: Int64;
begin
  Result := -1;
  if StrToVersion(Old, Installed) and StrToVersion('{#ReleaseVersion}', Target) then
    Result := ComparePackedVersion(Installed, Target);
end;

function InitializeSetup: Boolean;
var
  Root: Integer;
begin
  Result := True;
  Root := HKA;
  Log('Checking uninstall record ' + UninstallKey);
  if RegQueryStringValue(Root, UninstallKey, 'DisplayVersion', PreviousVersion) then begin
    RegQueryStringValue(Root, UninstallKey, 'InstallLocation', PreviousDir);
    Log('Mengyan detected ' + PreviousVersion + ' in ' + PreviousDir);
    if VersionDecision(PreviousVersion) > 0 then begin
      SuppressibleMsgBox('已安装更高版本 V' + PreviousVersion + '，安装已停止。', mbError, MB_OK, IDOK);
      Result := False;
    end;
  end else begin
    LegacyExe := LegacyTaskPath;
    if LegacyExe <> '' then Log('Legacy task points to ' + LegacyExe);
  end;
end;

function NextScriptWindow(Parent, AfterWindow: HWND; ClassName: String; Title: Integer): HWND;
  external 'FindWindowExW@user32.dll stdcall';
function WindowProcess(Wnd: HWND; var PID: DWORD): DWORD;
  external 'GetWindowThreadProcessId@user32.dll stdcall';
function OpenProcess(Access: DWORD; Inherit: BOOL; PID: DWORD): THandle;
  external 'OpenProcess@kernel32.dll stdcall';
function QueryImage(Process: THandle; Flags: DWORD; Path: String; var Size: DWORD): Integer;
  external 'QueryFullProcessImageNameW@kernel32.dll stdcall';
function WaitForSingleObject(Handle: THandle; Timeout: DWORD): DWORD;
  external 'WaitForSingleObject@kernel32.dll stdcall';
function CloseHandle(Handle: THandle): BOOL;
  external 'CloseHandle@kernel32.dll stdcall';

function CloseRunningCopy(const Target: String): Boolean;
var
  Wnd: HWND;
  PID, Size: DWORD;
  Process: THandle;
  Path: String;
begin
  Result := True;
  { 设置窗口只会隐藏。向 AHK 隐藏主窗口请求正常退出，限定为将被覆盖的 EXE。 }
  Wnd := NextScriptWindow(0, 0, 'AutoHotkey', 0);
  while Wnd <> 0 do begin
    if WindowProcess(Wnd, PID) <> 0 then begin
      Process := OpenProcess(QueryAndWait, False, PID);
      if Process <> 0 then begin
        try
          Size := 32768;
          SetLength(Path, Size);
          if (QueryImage(Process, 0, Path, Size) <> 0) and
             (CompareText(Copy(Path, 1, Size), Target) = 0) then begin
            Log('Requesting Mengyan exit before replacement: ' + Target);
            PostMessage(Wnd, WM_CLOSE, 0, 0);
            Result := WaitForSingleObject(Process, 5000) = 0;
            Exit;
          end;
        finally
          CloseHandle(Process);
        end;
      end;
    end;
    Wnd := NextScriptWindow(0, Wnd, 'AutoHotkey', 0);
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Target, Found: String;
begin
  Result := '';
  Target := ExpandConstant('{app}\{#Exe}');
  if not FileExists(Target) then Exit;
  if GetVersionNumbersString(Target, Found) and (VersionDecision(Found) > 0) then
    Result := '目标目录已存在更高版本的梦魇，不能覆盖。'
  else if not CloseRunningCopy(Target) then
    Result := '梦魇未能自动退出。请右键托盘图标选择「退出梦魇」，然后重试。';
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo,
  MemoTypeInfo, MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
var
  Intro: String;
begin
  Intro := '全新安装梦魇 V{#ReleaseVersion}';
  if PreviousVersion <> '' then begin
    if VersionDecision(PreviousVersion) = 0 then
      Intro := '修复已安装的梦魇 V{#ReleaseVersion}'
    else
      Intro := '升级梦魇 V' + PreviousVersion + ' → V{#ReleaseVersion}';
  end else if LegacyExe <> '' then
    Intro := '检测到旧版登录任务，原程序位于' + NewLine + LegacyExe + NewLine +
      '旧程序未登记为安装版。请退出旧程序，安装后在「常规设置」中确认是否切换自启动。';
  if FileExists(ExpandConstant('{app}\{#Exe}')) then
    Intro := Intro + NewLine + '开始安装时会自动退出此目录中运行的梦魇，请先保存修改。';
  Result := Intro + NewLine + '保留用户的快捷键与设置。' + NewLine + NewLine + MemoDirInfo;
  if MemoTasksInfo <> '' then Result := Result + NewLine + NewLine + MemoTasksInfo;
end;
