#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
SetWorkingDir(A_ScriptDir)
OnError(Failed)
configPath := A_ScriptDir "\.test\" DllCall("GetCurrentProcessId") ".ini"
recording := true  ; 注册但不响应真实的全局按键。
mainGui := 0
page := 1
listPage := 1
started := "2026-01-01 09:00"
#Include lib\Settings.ahk
#Include lib\Startup.ahk
#Include lib\Shortcuts.ahk
#Include lib\Controls.ahk
#Include lib\Window.ahk
#Include lib\Editor.ahk
#Include lib\Tray.ahk
#Include lib\Updates.ahk

presentations := 0
Present(g, options) {
    global presentations, mainGui
    if mainGui && g.Hwnd = mainGui.Hwnd
        presentations++
    g.Show("Hide " options)
}
Failed(err,*) {
    FileAppend(err.Message "  " err.What "  " err.Extra "`n" err.Stack "`n","*","UTF-8")
    ExitApp(1)
}
Check(value, label) {
    if !value
        throw Error("FAIL: " label)
    FileAppend("OK: " label "`n","*","UTF-8")
}

cfg := Defaults()
Check(ReleaseCheck.ReadTag('{"tag_name":"v2.10.0"}')="v2.10.0" && ReleaseCheck.Newer("v2.10.0","V2.9.9"),"release numeric ordering")
Check(!ReleaseCheck.ReadTag('{"tag_name":"v3.0.0-beta"}') && !ReleaseCheck.Newer("V2.0.0","V2.0.0"),"skip previews and same version")
CheckUpdateSources()
Check(cfg.Apps.Length=4 && cfg.Prefix="!+" && !cfg.Startup && !cfg.Admin,"fresh profile")
Check(ApplyStartupRequest(["--apply-startup","2","invalid\account"]) = 2
    && ApplyStartupRequest(["--apply-startup","3",EnvGet("USERDOMAIN") "\" A_UserName]) = 2,
    "startup helper rejects wrong account and invalid mode")
cfg.Admin := 0
cfg.Startup := 0
cfg.Plain := cfg.Ime := 1
WriteSettings(cfg,configPath)
cfg := ReadSettings(configPath)
Check(cfg.Apps[4].Name="原神" && cfg.Apps[1].Key="#n" && cfg.CopyKey="^g","round trip")
Check(PlanKeys(cfg).Count=16,"bindings")
Check(PrettyKey("^!Space")="Ctrl + Alt + Space","key labels")
bad := Draft()
bad.English := bad.CopyKey
conflict := false
try PlanKeys(bad)
catch as err
    conflict := !!InStr(err.Message,"已用于")
Check(conflict,"conflict")
InitStyle()
TraySetIcon(AppIcon,,true)
RefreshTray()
Check(InStr(A_IconTip,AppVersion) && FileExist(AppIcon),"version and original icon")
if A_Args.Length && A_Args[1]="--tray-test" {
    Check(!TrayRegistered(),"no icon before main instance is ready")
    StartTrayMonitor()
    Check(TrayRegistered(),"tray registered with Explorer")
    ; 仅删除测试进程自己的图标，模拟进程仍在运行但托盘丢失，不重启 Explorer。
    Check(DllCall("shell32\Shell_NotifyIconW","uint",2,"ptr",TrayIconData(),"int")
        && !A_IconHidden && !TrayRegistered(),"simulate missing tray icon")
    Sleep(1500)
    Check(TrayRegistered() && A_IconFile=AppIcon && A_TrayMenu.Default="打开设置",
        "timer restored original tray icon and menu")
    A_IconHidden := true
    PostMessage(DllCall("RegisterWindowMessage","str","TaskbarCreated","uint"),0,0,,A_ScriptHwnd)
    Sleep(1000)
    Check(TrayRegistered(),"taskbar broadcast restored tray icon")
    ExitApp(0)
}
ApplyKeys(PlanKeys(cfg))
RegisterDoubles()
cfg.Launch := cfg.Pairs := 0
ApplyKeys(PlanKeys(cfg))
cfg.Launch := cfg.Pairs := 1
ApplyKeys(PlanKeys(cfg))
Check(true,"tray and hotkey rebind")
ShowPage(1)
windowId := mainGui.Hwnd
rowId := view.rows[1].Key.Hwnd
buttons := ButtonStyles.Count
loop 5 {
    ShowPage(A_Index)
    Check(mainGui.Hwnd=windowId && presentations=1,"same window on page " A_Index)
    Snapshot(mainGui,A_Index)
    if A_Index = 1 {
        EditApp(1)
        for _, c in editor {
            if c.Type="DDL" {
                Check(c.Value=1,"tool picker")
                picker := c
            }
        }
        Snapshot(editor,"edit")
        picker.Choose("记事本")
        nameBox := editor.AddEdit("Hidden")
        pathBox := editor.AddEdit("Hidden")
        ChooseTool(nameBox,pathBox,picker)
        Check(FileExist(pathBox.Value) && nameBox.Value="记事本","tool path")
        CloseWindow(editor)
        editor := 0
        mainGui.Opt("-Disabled")
    }
}
loop 15
    ShowPage(Mod(A_Index,5)+1)
Check(mainGui.Hwnd=windowId && ButtonStyles.Count=buttons && presentations=1,"repeated navigation")
try {
    existing := CurrentTask(TaskFolder())
    FileAppend("Task query: " (existing ? "registered" : "absent") "`n","*")
    FileAppend(StartupStatus(0) "`n","*","UTF-8")
    Check(!CurrentTask(TaskFolder(),"StartMengyan_test_absent"),"task missing")
} catch as err {
    throw err
}
r := KeyRecorder()
r.Held := Map()
r.AllowShift := true
ih := InputHook("L0 T10 I1")
ih.KeyOpt("{All}","NS")
r.Down(ih,0xA2,0x1D)
r.Down(ih,0xA4,0x38)
r.Down(ih,0x20,0x39)
Check(r.Key="^!Space","Ctrl + Alt + Space recorder: " r.Key)
r.Held := Map()
r.Down(ih,0xA1,0x36)
r.Up(ih,0xA1,0x36)
Check(r.Key="RShift","Shift recorder: " r.Key)
r.Held := Map()
r.Down(ih,0xA0,0x2A)
r.Up(ih,0xA0,0x2A)
Check(r.Key="LShift","Shift recorder: " r.Key)
ShowPage(4)
FlipModifier("#")
Check(cfg.Prefix="#!+" && ReadSettings(configPath).Prefix=cfg.Prefix,"save prefix")
ShowPage(1)
FlipApp(1)
Check(!ReadSettings(configPath).Apps[1].Enabled,"per app toggle")
ToggleGroup("Doubles")
Check(!ReadSettings(configPath).Doubles,"doubles switch")
for i in [1,2,3] {
    s := Draft()
    s.Apps.Push({Name:"新增 " i,Path:A_WinDir,Key:"^F" i,Enabled:1})
    Check(CommitSettings(s),"add item " i)
}
TurnPage(1)
Check(listPage=2 && cfg.Apps.Length=7 && view.rows[1].Title.Text="新增 1","pagination")
RowAction(1,FlipApp)
Check(!cfg.Apps[5].Enabled,"row actions use current page")
ShowPage(2)
ResetKeys(2)
Check(mainGui.Hwnd=windowId && view.rows[1].Key.Hwnd=rowId && presentations=1,"in-place settings updates")
Check(cfg.CopyKey="^g" && cfg.PasteKey="^+v","reset clipboard shortcuts")
mainGui.GetClientPos(,,&width,&height)
Check(width=Px(856) && height=Px(552),"DPI")
HideSettings()
Check(!ButtonStyles.Count && !SwitchMotion.Count,"control cleanup")
Scale := 1
listPage := 1
ShowPage(1)
Snapshot(mainGui,"100")
for h, c in mainGui {
    if c.Type="Button" && c.Text="标点输入" {
        DllCall("SendMessage","ptr",h,"uint",0xF5,"ptr",0,"ptr",0)
        break
    }
}
Sleep(100)
Check(page=4,"native navigation click")
if A_Args.Length && A_Args[1]="--offscreen" {
    ; 在屏幕外、不激活窗口，覆盖可见窗口专用的绘制与动效路径。
    mainGui.Opt("+ToolWindow")
    mainGui.Show("NA x-30000 y-30000")
    id := mainGui.Hwnd
    mainGui.GetPos(&x0,&y0,&w0,&h0)
    ShowPage(5)
    Check(view.mode.Value=cfg.Startup+1 && view.mode.Visible,"startup choice")
    ShowPage(1)
    Check(!view.mode.Visible && view.rows[1].Key.Visible,"page visibility")
    ToggleGroup("Launch")
    motionActive := SwitchMotion.Count
    Sleep(280)
    Check(!SwitchMotion.Count && ButtonStyles[view.switches["Launch"].Hwnd].Style="off",
        "switch settled (motion=" motionActive ")")
    TurnPage(1)
    ShowPage(4)
    mainGui.GetPos(&x1,&y1,&w1,&h1)
    Check(mainGui.Hwnd=id && x0=x1 && y0=y1 && w0=w1 && h0=h1
        && DllCall("IsWindowVisible","ptr",id),"visible frame unchanged")
    mainGui.Hide()
}
HideSettings()
FileDelete(configPath)
ExitApp(0)

; 离线提供两种响应，测试不调用凭据管理器或网络。
class MockUpdateCheck extends ReleaseCheck {
    static SendRequest(source) {
        if source="GitHub"
            return MockReply('{"tag_name":"v2.9.0","prerelease":false}')
        return MockReply('{"version":"2.10.0","downloadUrl":"https://mengyan.qzym.top/download/Mengyan-Setup-2.10.0-x64.exe",'
            . '"sha256":"0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"}')
    }
}
class MockReply {
    Status := 200
    ready := true
    __New(body) => this.ResponseText := body
    WaitForResponse(*) => this.ready
    Abort() => this.ready := false
}

CheckUpdateSources() {
    global cfg
    jobs := MockUpdateCheck.BeginRequests(cfg.ServerUpdates)
    Check(jobs.Length=1 && jobs[1].source="GitHub","server opt-in defaults off")
    jobs := MockUpdateCheck.BeginRequests(true)
    jobs[1].request.ready := false
    Check(!MockUpdateCheck.Collect(jobs) && jobs[2].release.version="2.10.0","independent parallel polling")
    jobs[1].request.ready := true
    Check(MockUpdateCheck.Collect(jobs) && MockUpdateCheck.Best(jobs).source="梦魇服务器","newest server release")
    jobs[1].release.version := "2.10.0"
    Check(MockUpdateCheck.Best(jobs).source="GitHub","prefer GitHub on tie")
    jobs := MockUpdateCheck.BeginRequests(true)
    jobs[1].request.Status := 404
    Check(MockUpdateCheck.Collect(jobs) && MockUpdateCheck.Best(jobs).version="2.10.0","GitHub unavailable")
    jobs := MockUpdateCheck.BeginRequests(true)
    jobs[2].started := A_TickCount-25000
    Check(MockUpdateCheck.Collect(jobs) && MockUpdateCheck.Best(jobs).version="2.9.0","server timed out")
    jobs := MockUpdateCheck.BeginRequests(true)
    jobs[1].request.ResponseText := '{"tag_name":"v3.0.0","prerelease":true}'
    jobs[2].request.ResponseText := StrReplace(jobs[2].request.ResponseText,"mengyan.qzym.top","untrusted.invalid")
    Check(MockUpdateCheck.Collect(jobs) && !MockUpdateCheck.Best(jobs),"reject previews and foreign download URLs")
    manifest := A_ScriptDir "\dist\update.json"
    if FileExist(manifest) {
        current := ReleaseCheck.Parse("梦魇服务器",FileRead(manifest,"UTF-8"))
        Check(current && current.version=SubStr(AppVersion,2),"build manifest matches executable")
    }
}

; 仅渲染自身隐藏窗口的客户区。
Snapshot(g,name) {
    g.GetClientPos(,,&w,&h)
    Check(w>0 && h>0,"window " name " " w "x" h)
    dc := DllCall("CreateCompatibleDC","ptr",0,"ptr")
    info := Buffer(40,0)
    NumPut("uint",40,"int",w,"int",h,"ushort",1,"ushort",32,info)
    bmp := DllCall("CreateDIBSection","ptr",dc,"ptr",info,"uint",0,"ptr*",&bits:=0,"ptr",0,"uint",0,"ptr")
    prev := DllCall("SelectObject","ptr",dc,"ptr",bmp,"ptr")
    PaintBox(dc,0,0,w,h,0,0xF4F6FA)
    g.GetPos(&outerX,&outerY)
    g.GetClientPos(&clientX,&clientY)
    DllCall("SetWindowOrgEx","ptr",dc,"int",clientX-outerX,"int",clientY-outerY,"ptr",0)
    DllCall("SendMessage","ptr",g.Hwnd,"uint",0x317,"ptr",dc,"ptr",0x1C)
    DllCall("GdiFlush")
    head := Buffer(14,0)
    NumPut("ushort",0x4D42,"uint",54+w*h*4,"uint",0,"uint",54,head)
    out := FileOpen(A_ScriptDir "\.test\" name ".bmp","w")
    out.RawWrite(head)
    out.RawWrite(info)
    out.RawWrite(bits,w*h*4)
    out.Close()
    DllCall("SelectObject","ptr",dc,"ptr",prev)
    DllCall("DeleteObject","ptr",bmp)
    DllCall("DeleteDC","ptr",dc)
}
