GroupNames() {
    return Map("Launch","快捷启动","Plain","无格式复制粘贴","Ime","中英文切换","Pairs","中文标点","Doubles","连续标点替换")
}

RefreshTray() {
    global cfg, started, AppVersion
    A_IconTip := "梦魇 " AppVersion "  ·  " (A_IsAdmin ? "管理员" : "普通权限") "`n启动于 " started
    t := A_TrayMenu
    t.Delete()
    t.Add("打开设置",OpenSettings)
    t.SetIcon("打开设置",A_ScriptDir "\assets\settings.ico")
    t.Default := "打开设置"
    t.ClickCount := 2
    t.Add()
    names := GroupNames()
    for prop in ["Launch","Plain","Ime","Pairs","Doubles"] {
        label := names[prop]
        t.Add(label,ToggleGroup.Bind(prop))
        if cfg.%prop%
            t.Check(label)
    }
    t.Add()
    t.Add("检查更新",CheckNow)
    t.Add("安装版自动检查更新",ToggleUpdates)
    if cfg.CheckUpdates
        t.Check("安装版自动检查更新")
    t.Add("同时检查 mengyan.qzym.top",ToggleServerUpdates)
    if cfg.ServerUpdates
        t.Check("同时检查 mengyan.qzym.top")
    t.Add()
    t.Add("重新加载",(*) => Reload())
    t.SetIcon("重新加载",A_ScriptDir "\assets\reload.ico")
    t.Add("退出梦魇",(*) => ExitApp())
    t.SetIcon("退出梦魇",A_ScriptDir "\assets\exit.ico")
}

ToggleGroup(prop, *) {
    global mainGui, page
    s := Draft()
    s.%prop% := !s.%prop%
    if !CommitSettings(s)
        return false
    if mainGui && page = Map("Launch",1,"Plain",2,"Ime",3,"Pairs",4,"Doubles",4,"Admin",5)[prop]
        RefreshPage()
    return true
}

Alert(message) {
    MsgBox(message,"梦魇","Icon!")
}
Notify(message) {
    ToolTip(message)
    SetTimer(HideTip,-1800)
}
HideTip() {
    ToolTip()
}
