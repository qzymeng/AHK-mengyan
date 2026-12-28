#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook
;@Ahk2Exe-SetMainIcon assets\moon.ico
Persistent()
SetWorkingDir(A_ScriptDir)
configPath := A_AppData "\Mengyan\settings.ini"
recording := false
mainGui := 0
page := 1
listPage := 1
started := FormatTime(, "yyyy-MM-dd HH:mm")
#Include lib\Settings.ahk
#Include lib\Startup.ahk
#Include lib\Shortcuts.ahk
#Include lib\Controls.ahk
#Include lib\Window.ahk
#Include lib\Editor.ahk
#Include lib\Tray.ahk

Present(g, options) => g.Show(options)

try {
    cfg := ReadSettings(configPath,A_ScriptDir "\数据.ini")
    bindings := PlanKeys(cfg)
    if !FileExist(configPath)
        WriteSettings(cfg,configPath)
    if cfg.Admin
        RequestAdmin()
    InitStyle()
    TraySetIcon(A_ScriptDir "\assets\moon.ico")
    RefreshTray()
    ApplyKeys(bindings)
    RegisterDoubles()
    if !A_Args.Length || A_Args[1] != "--tray"
        ShowPage(1)
} catch as err {
    MsgBox(err.Message "`n" err.What "  " err.Extra "`n" err.Stack, "梦魇 · 启动失败", "Iconx")
    ExitApp(1)
}
