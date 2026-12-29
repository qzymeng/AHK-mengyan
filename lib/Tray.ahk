; A_IconHidden 仅表示运行时的状态。用空字段 NIM_MODIFY 查询当前脚本的
; AutoHotkey v2 图标是否仍在通知区域，不改变图标内容或系统的折叠设置。
TrayIconData() {
    data := Buffer(A_PtrSize = 8 ? 976 : 956, 0)  ; NOTIFYICONDATAW
    NumPut("uint",data.Size,data,0)
    NumPut("ptr",A_ScriptHwnd,"uint",0x404,data,A_PtrSize)  ; AHK_NOTIFYICON
    return data
}

TrayRegistered() {
    return DllCall("shell32\Shell_NotifyIconW","uint",1,"ptr",TrayIconData(),"int")
}

StartTrayMonitor() {
    msg := DllCall("RegisterWindowMessage","str","TaskbarCreated","uint")
    if msg
        OnMessage(msg,TaskbarCreated)
    EnsureTray()
}

TaskbarCreated(*) {
    ; 先让 AutoHotkey 自己处理系统广播，稍后核对注册状态。
    SetTimer(EnsureTray,-500)
}

EnsureTray() {
    static delay := 1000
    ready := WinExist("ahk_class Shell_TrayWnd")
    if !ready || !TrayRegistered() {
        if ready {
            ; 首次注册失败时只换图标无效，需要重新请求添加。
            A_IconHidden := true
            A_IconHidden := false
        }
        delay := Min(delay,5000)
    }
    ; 登录初期多核对几次，稳定后每分钟兜底检查一次，兼顾管理员进程漏收广播。
    SetTimer(EnsureTray,-delay)
    delay := Min(delay*3,60000)
}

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
