AppVersion := "V2.0.2"
AppIcon := A_ScriptDir "\assets\梦.ico"

; 每次提交都在副本上校验，旧版 INI 只读。
Defaults(legacy := "") {
    edge := EnvGet("ProgramFiles(x86)") "\Microsoft\Edge\Application\msedge.exe"
    game := "D:\Program Files\Genshin Impact\Genshin Impact Game\YuanShen.exe"
    s := {Launch:1, Plain:0, Ime:0, Pairs:1, Doubles:1, Admin:0, Startup:0,
        CopyKey:"^g", PasteKey:"^+v", English:"LShift", Chinese:"RShift",
        ToggleKey:"^!Space", Prefix:"!+", CheckUpdates:1, ServerUpdates:0, Apps:[]}
    if FileExist(legacy) {
        for prop, name in Map("Launch","快捷启动","Plain","无格式复制粘贴","Ime","中英文切换")
            s.%prop% := IniRead(legacy,"功能",name,s.%prop%) = 1
        s.Admin := IniRead(legacy,"设置","管理员启动",0) = 1
        s.Startup := IniRead(legacy,"设置","自启动",0)
        edge := IniRead(legacy,"路径","msedgeexe",edge)
        game := IniRead(legacy,"路径","YuanShenexe",IniRead(legacy,"路径","YuanShen.exe",game))
    }
    s.Apps := [
        {Name:"记事本", Path:A_WinDir "\System32\notepad.exe", Key:"#n", Enabled:1},
        {Name:"计算器", Path:A_WinDir "\System32\calc.exe", Key:"#j", Enabled:1},
        {Name:"Microsoft Edge", Path:edge, Key:"^!1", Enabled:1},
        {Name:"原神", Path:game, Key:"^!2", Enabled:1}
    ]
    return s
}

ReadSettings(path, legacy := "") {
    if !FileExist(path)
        return Defaults(legacy)
    s := Defaults()
    for k, v in s.OwnProps()
        if k != "Apps"
            s.%k% := IniRead(path,"Settings",k,v)
    count := Integer(IniRead(path,"Settings","Count"))
    if count < 0 || count > 100
        throw Error("启动项数量无效。")
    s.Apps := []
    loop count {
        section := "App" A_Index
        a := {}
        for k in ["Name","Path","Key","Enabled"]
            a.%k% := IniRead(path,section,k)
        s.Apps.Push(a)
    }
    return s
}

WriteSettings(s, path) {
    SplitPath(path,, &folder)
    DirCreate(folder)
    tmp := path "." DllCall("GetCurrentProcessId") ".tmp"
    try {
        f := FileOpen(tmp, "w", "UTF-16")
        f.WriteLine("[Settings]")
        for k, v in s.OwnProps()
            if k != "Apps"
                f.WriteLine(k "=" v)
        f.WriteLine("Count=" s.Apps.Length)
        for i, a in s.Apps {
            f.WriteLine("[App" i "]")
            for k, v in a.OwnProps()
                f.WriteLine(k "=" v)
        }
        f.Close()
        FileMove(tmp, path, true)
    } finally {
        if IsSet(f)
            f.Close()
        if FileExist(tmp)
            FileDelete(tmp)
    }
}

SystemTools() {
    sys := A_WinDir "\System32\"
    return Map("记事本",sys "notepad.exe", "计算器",sys "calc.exe",
        "文件资源管理器", A_WinDir "\explorer.exe", "任务管理器",sys "Taskmgr.exe",
        "控制面板",sys "control.exe", "画图",sys "mspaint.exe",
        "截图工具",sys "SnippingTool.exe", "命令提示符",sys "cmd.exe",
        "Windows PowerShell",sys "WindowsPowerShell\v1.0\powershell.exe",
        "注册表编辑器",A_WinDir "\regedit.exe", "字符映射表",sys "charmap.exe",
        "放大镜",sys "Magnify.exe", "屏幕键盘",sys "osk.exe",
        "系统信息",sys "msinfo32.exe", "远程桌面连接",sys "mstsc.exe")
}

; 所有变更经此入口提交。UI 不直接改动当前生效的配置。
Draft() {
    global cfg
    s := cfg.Clone()
    s.Apps := cfg.Apps.Clone()
    return s
}

CommitSettings(s, repair := false) {
    global cfg, configPath
    old := cfg
    changeStartup := repair || s.Startup != old.Startup
    try {
        bindings := PlanKeys(s)
        if changeStartup && !ConfirmStartupChange(s.Startup)
            return false
        ApplyKeys(bindings)
        try {
            WriteSettings(s, configPath)
            if changeStartup
                SyncStartup(s.Startup)
        } catch as err {
            ApplyKeys(PlanKeys(old))
            WriteSettings(old, configPath)
            throw err
        }
    } catch as err {
        Alert(err.Message)
        return false
    }
    cfg := s
    RefreshTray()
    return true
}
