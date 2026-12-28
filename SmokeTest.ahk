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

Present(g, options) => g.Show("Hide " options)
Failed(err,*) {
    FileAppend(err.Message "  " err.What "  " err.Extra "`n" err.Stack "`n","*","UTF-8")
    ExitApp(1)
}
Check(value, label) {
    if !value
        throw Error("FAIL: " label)
    FileAppend("OK: " label "`n","*","UTF-8")
}

cfg := Defaults(A_ScriptDir "\数据.ini")
Check(cfg.Apps.Length=4 && cfg.Prefix="!+" && cfg.Apps[3].Path=IniRead("数据.ini","路径","msedgeexe"),"legacy")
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
TraySetIcon(A_ScriptDir "\assets\moon.ico",,true)
RefreshTray()
ApplyKeys(PlanKeys(cfg))
RegisterDoubles()
cfg.Launch := cfg.Pairs := 0
ApplyKeys(PlanKeys(cfg))
cfg.Launch := cfg.Pairs := 1
ApplyKeys(PlanKeys(cfg))
Check(true,"tray and hotkey rebind")
loop 5 {
    ShowPage(A_Index)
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
HideSettings()
Check(!ButtonStyles.Count,"control cleanup")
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
FlipModifier("#")
Check(cfg.Prefix="#!+" && ReadSettings(configPath).Prefix=cfg.Prefix,"save prefix")
FlipApp(1)
Check(!ReadSettings(configPath).Apps[1].Enabled,"per app toggle")
ToggleGroup("Doubles")
Check(!ReadSettings(configPath).Doubles,"doubles switch")
for i in [1,2,3] {
    s := Draft()
    s.Apps.Push({Name:"新增 " i,Path:A_WinDir,Key:"^F" i,Enabled:1})
    Check(CommitSettings(s),"add item " i)
}
listPage := 2
ShowPage(1)
Check(listPage=2 && cfg.Apps.Length=7,"pagination")
ResetKeys(2)
Check(cfg.CopyKey="^g" && cfg.PasteKey="^+v","reset clipboard shortcuts")
mainGui.GetClientPos(,,&width,&height)
Check(width=Px(856) && height=Px(552),"DPI")
HideSettings()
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
HideSettings()
FileDelete(configPath)
ExitApp(0)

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
