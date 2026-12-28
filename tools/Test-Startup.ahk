#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Warn All, StdOut
AppIcon := A_ScriptDir "\..\assets\梦.ico"
#Include %A_ScriptDir%\..\lib\Startup.ahk

; 单独运行的集成测试。仅创建禁用的临时任务，不调整用户的实际启动项。
try {
    TestRegistration()
    FileAppend("PASS disabled test task created, updated and removed`n", "*")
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
    def := StartupTaskDefinition(target)
    def.Settings.Enabled := false
    created := false
    try {
        loop 2 {
            def.RegistrationInfo.Description := "Mengyan smoke " A_Index
            RegisterStartupTask(folder, name, def)
            created := true
            task := CurrentTask(folder, name)
            saved := task.Definition
            if task.Enabled || saved.Principal.LogonType != 3 || saved.Principal.RunLevel != 0
                || saved.Settings.Priority != 4 || saved.Triggers.Item(1).Type != 9
                || !saved.Triggers.Item(1).UserId || saved.RegistrationInfo.Description != "Mengyan smoke " A_Index
                || saved.Actions.Item(1).Path != target.Exe || saved.Actions.Item(1).Arguments != target.Args
                throw Error("Unexpected task definition")
        }
    } finally {
        if created
            folder.DeleteTask(name, 0)
    }
    if CurrentTask(folder, name)
        throw Error("Test task not removed")
}
