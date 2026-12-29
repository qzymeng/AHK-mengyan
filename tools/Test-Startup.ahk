#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Warn All, StdOut
AppIcon := A_ScriptDir "\..\assets\梦.ico"
#Include %A_ScriptDir%\..\lib\Startup.ahk

; 以管理员身份运行。仅创建禁用的临时任务，不调整用户的实际启动项。
try {
    if !A_IsAdmin
        throw Error("请以管理员身份运行测试，以便注册任何用户登录触发器。")
    TestRegistration()
    FileAppend("PASS specific-user trigger updated to any logon, account retained, disabled test task removed`n", "*")
} catch as failure {
    FileAppend(failure.Message "`n" failure.Stack "`n", "*", "UTF-8")
    ExitApp(1)
}

TestRegistration() {
    folder := TaskFolder()
    name := "Mengyan-Test-" DllCall("GetCurrentProcessId") "-" A_TickCount "-" Random(1, 999999999)
    if CurrentTask(folder, name)
        throw Error("Unexpected test task collision")
    target := {Exe:A_AhkPath, Args:'/validate "' A_ScriptFullPath '"'}
    created := false
    try {
        loop 2 {
            def := StartupTaskDefinition(target)
            def.Settings.Enabled := false
            ; 第一次模拟旧版限定用户的触发器，第二次用新版定义覆盖同一任务。
            if A_Index = 1
                def.Triggers.Item(1).UserId := def.Principal.UserId
            def.RegistrationInfo.Description := "Mengyan smoke " A_Index
            RegisterStartupTask(folder, name, def)
            created := true
            task := CurrentTask(folder, name)
            saved := task.Definition
            if A_Index = 1
                originalUser := saved.Principal.UserId
            if !originalUser || saved.Principal.UserId != originalUser
                || task.Enabled || saved.Principal.LogonType != 3 || saved.Principal.RunLevel != 0
                || saved.Settings.Priority != 4 || saved.Triggers.Count != 1
                || saved.Triggers.Item(1).Type != 9 || !saved.Triggers.Item(1).Enabled
                || saved.RegistrationInfo.Description != "Mengyan smoke " A_Index
                || saved.Actions.Item(1).Path != target.Exe || saved.Actions.Item(1).Arguments != target.Args
                throw Error("Unexpected task definition")
            if (saved.Triggers.Item(1).UserId = "") != (A_Index = 2) || AnyUserLogon(saved) != (A_Index = 2)
                throw Error("Unexpected login user filter after registration " A_Index)
            saved.Triggers.Item(1).Enabled := false
            if AnyUserLogon(saved)
                throw Error("Disabled trigger should require repair")
        }
    } finally {
        if created
            folder.DeleteTask(name, 0)
    }
    if CurrentTask(folder, name)
        throw Error("Test task not removed")
}
