; 两种方式都显式指定当前解释器，避免 .ahk 关联到 v1。
StartupCommand() {
    return {Exe:A_IsCompiled ? A_ScriptFullPath : A_AhkPath,
        Args:(A_IsCompiled ? "" : '"' A_ScriptFullPath '" ') "--tray", Link:A_Startup "\梦魇.lnk"}
}

RequestAdmin() {
    if A_IsAdmin
        return
    args := A_Args.Length && A_Args[1] = "--tray" ? " --tray" : ""
    cmd := A_IsCompiled ? '"' A_ScriptFullPath '"' : '"' A_AhkPath '" /restart "' A_ScriptFullPath '"'
    try {
        Run("*RunAs " cmd args)
        ExitApp()
    } catch {
        MsgBox("未取得管理员权限，本次将以普通权限运行。","梦魇","Iconi")
    }
}

TaskFolder() {
    service := ComObject("Schedule.Service")
    service.Connect()
    return service.GetFolder("\")
}

CurrentTask(folder, name := "StartMengyan") {
    try return folder.GetTask(name)
    catch as err {
        if !InStr(err.Message,"0x80070002") && !(HasProp(err,"Number") && (err.Number & 0xffffffff) = 0x80070002)
            throw err
        return 0
    }
}

LegacyTask(task) {
    if !task
        return false
    appPath := Trim(task.Definition.Actions.Item(1).Path,'"')
    return task.Definition.RegistrationInfo.Description = "梦魇自启动"
        && RegExMatch(appPath,"i)\\梦魇( V1\.\d+\.\d+)?\.(ahk|exe)$")
}

AnyUserLogon(def) {
    if def.Triggers.Count != 1
        return false
    trigger := def.Triggers.Item(1)
    return trigger.Type = 9 && trigger.Enabled && trigger.UserId = ""
}

StartupStatus(mode) {
    target := StartupCommand()
    mismatch := "系统启动项与当前配置不一致"
    try {
        task := CurrentTask(TaskFolder())
        if LegacyTask(task)
            return "检测到旧版梦魇的登录任务"
        link := FileExist(target.Link)
        if FileExist(A_Startup "\梦魇 V1.1.1.ahk.lnk")
            return "检测到旧版梦魇的启动快捷方式"
        matches := false
        if mode = 1 {
            if link && !task {
                FileGetShortcut(target.Link, &exe,, &args)
                matches := exe = target.Exe && args = target.Args
            }
        } else if !mode {
            matches := !task && !link
        } else if task && task.Enabled && !link {
            def := task.Definition
            action := def.Actions.Item(1)
            matches := action.Path = target.Exe && action.Arguments = target.Args
            if matches && !AnyUserLogon(def)
                return "请点「重新应用」改为任何用户登录时触发"
        }
        return matches ? "与系统设置一致" : mismatch
    } catch {
        return "无法读取系统启动项，请检查权限"
    }
}

ConfirmStartupChange(mode) {
    task := CurrentTask(TaskFolder())
    if !LegacyTask(task)
        return true
    path := task.Definition.Actions.Item(1).Path
    action := ["关闭梦魇自启动","改用 V2 启动快捷方式","改用 V2 计划任务"][mode+1]
    return MsgBox("已存在旧版登录任务 StartMengyan。`n" path "`n`n移除旧任务并" action "？",
        "梦魇 · 更改登录启动项","YesNo Default2 Icon?") = "Yes"
}

StartupTaskDefinition(target) {
    svc := ComObject("Schedule.Service")
    svc.Connect()
    def := svc.NewTask(0)
    def.RegistrationInfo.Description := "梦魇 · 登录时启动"
    user := EnvGet("USERDOMAIN") "\" A_UserName
    def.Principal.UserId := user
    def.Principal.LogonType := 3  ; TASK_LOGON_INTERACTIVE_TOKEN
    def.Principal.RunLevel := 0
    def.Settings.Priority := 4
    def.Settings.DisallowStartIfOnBatteries := false
    def.Settings.StopIfGoingOnBatteries := false
    def.Settings.ExecutionTimeLimit := "PT0S"
    ; 触发器不限定用户。运行账户仍由 Principal 指定。
    def.Triggers.Create(9)  ; TASK_TRIGGER_LOGON
    action := def.Actions.Create(0)
    action.Path := target.Exe
    action.Arguments := target.Args
    action.WorkingDirectory := A_ScriptDir
    return def
}

RegisterStartupTask(folder, name, def) {
    ; 使用当前交互会话，密码参数必须传 VT_EMPTY。空字符串会触发 0x8007052E。
    return folder.RegisterTaskDefinition(name, def, 6, def.Principal.UserId, ComValue(0, 0), 3)
}

; 和 V1 一样，管理登录任务需管理员权限。/force 让短时进程与主程序并存。
RequestStartupChange(mode) {
    cmd := '"' A_AhkPath '" /force '
    if !A_IsCompiled
        cmd .= '"' A_ScriptFullPath '" '
    account := EnvGet("USERDOMAIN") "\" A_UserName
    try code := RunWait('*RunAs ' cmd '--apply-startup ' mode ' "' account '"')
    catch as err {
        if HasProp(err,"Number") && err.Number = 1223
            throw Error("已取消管理员授权，登录启动设置未更改。")
        throw err
    }
    if code = 2
        throw Error("请使用当前账户的管理员权限更改登录任务。")
    if code
        throw Error("未能更改登录任务，请检查任务计划程序中的 StartMengyan。")
}

ApplyStartupRequest(args) {
    if !A_IsAdmin || args.Length != 3 || !RegExMatch(args[2],"^[012]$")
        || args[3] != (EnvGet("USERDOMAIN") "\" A_UserName)
        return 2
    try SyncStartup(Integer(args[2]))
    catch
        return 1
    return 0
}

SyncStartup(mode) {
    global AppIcon
    target := StartupCommand()
    folder := TaskFolder()
    task := CurrentTask(folder)
    if task && !LegacyTask(task) {
        existing := task.Definition.Actions.Item(1)
        if existing.Path != target.Exe || existing.Arguments != target.Args
            throw Error("已有其他路径的 StartMengyan 任务，请先在任务计划程序中核对。")
    }
    hadLink := FileExist(target.Link)
    if hadLink {
        FileGetShortcut(target.Link,&exe,,&args)
        if exe != target.Exe || args != target.Args
            throw Error("启动目录已有其他同名快捷方式，请先核对。")
    }
    if !A_IsAdmin && (mode = 2 || task)
        return RequestStartupChange(mode)
    if mode = 2 {
        RegisterStartupTask(folder, "StartMengyan", StartupTaskDefinition(target))
    } else {
        if mode = 1
            FileCreateShortcut(target.Exe,target.Link,A_ScriptDir,target.Args,"梦魇",AppIcon)
        if task {
            try folder.DeleteTask("StartMengyan",0)
            catch as err {
                if mode = 1 && !hadLink
                    FileDelete(target.Link)
                throw err
            }
        }
    }
    if mode != 1 && FileExist(target.Link)
        FileDelete(target.Link)
    oldLink := A_Startup "\梦魇 V1.1.1.ahk.lnk"
    if FileExist(oldLink) {
        FileGetShortcut(oldLink, &oldTarget)
        if oldTarget = A_ScriptDir "\梦魇 V1.1.1.ahk"
            FileDelete(oldLink)
    }
}
