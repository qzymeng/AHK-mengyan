#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
#UseHook
;@Ahk2Exe-SetMainIcon assets\梦.ico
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
#Include lib\Updates.ahk

Present(g, options) => g.Show(options)

; 仅处理当前账户的登录启动变更，避免第二次初始化设置、托盘和快捷键。
if A_Args.Length && A_Args[1] = "--apply-startup"
    ExitApp(ApplyStartupRequest(A_Args))

; 安装包回归测试在独立目录中运行，不读取用户偏好或启用全局快捷键。
if A_IsCompiled && A_Args.Length && A_Args[1]="--verify-package" {
    try {
        if !VerCompare(FileGetVersion(A_ScriptFullPath), SubStr(AppVersion,2))
            && FileExist(AppIcon) && PlanKeys(Defaults()).Count > 0 {
            TraySetIcon(AppIcon)
            cfg := Defaults()
            RefreshTray()
            ExitApp(0)
        }
    } catch {
        ExitApp(1)
    }
    ExitApp(1)
}

try {
    cfg := ReadSettings(configPath,A_ScriptDir "\数据.ini")
    bindings := PlanKeys(cfg)
    if !FileExist(configPath)
        WriteSettings(cfg,configPath)
    if cfg.Admin
        RequestAdmin()
    InitStyle()
    TraySetIcon(AppIcon)
    RefreshTray()
    StartTrayMonitor()
    ApplyKeys(bindings)
    RegisterDoubles()
    if A_IsCompiled && cfg.CheckUpdates
        SetTimer(ScheduledCheck,-6000)
    if !A_Args.Length || A_Args[1] != "--tray"
        OpenSettings()
} catch as err {
    MsgBox(err.Message "`n" err.What "  " err.Extra "`n" err.Stack, "梦魇 · 启动失败", "Iconx")
    ExitApp(1)
}
