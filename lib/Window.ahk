editor := 0
view := 0

; 仅从启动流程或托盘打开窗口。设置变更不激活或还原窗口。
OpenSettings(*) {
    global mainGui, editor, page
    if editor {
        WinActivate(editor.Hwnd)
        return
    }
    if mainGui {
        if WinGetMinMax(mainGui.Hwnd) = -1
            WinRestore(mainGui.Hwnd)
        WinActivate(mainGui.Hwnd)
        return
    }
    ShowPage(page)
}

BuildSettings() {
    global mainGui, view, cfg, AppIcon, AppVersion
    names := ["快捷启动","纯文本复制粘贴","中英文切换","标点输入","常规设置"]
    icons := [0xE8A7,0xE8C8,0xE775,0xE8D2,0xE713]
    desc := ["为常用应用、文件和文件夹设置全局快捷键。","复制或粘贴时只保留文本内容。","为当前输入法指定英文和中文模式。","自定义中文标点组合键和连续输入规则。","管理权限、登录启动方式与程序信息。"]
    g := NewWindow("梦魇 · 设置")
    g.OnEvent("Close",HideSettings)
    g.OnEvent("Escape",HideSettings)
    view := {nav:[], pages:[], active:0, switches:Map(), states:Map(), keys:Map(),
        mods:Map(), symbols:Map(), rows:[]}
    Panel(g,0,0,194,552,"EDF1F7",0)
    g.AddPicture(Box(23,26,42,42) " BackgroundEDF1F7",AppIcon)
    LabelAt(g,"梦魇",76,21,98,32,15,"172337","EDF1F7",true)
    LabelAt(g,"快捷键管理",77,52,102,18,9,"556479","EDF1F7")
    for i, name in names
        view.nav.Push(ButtonAt(g,name,12,100+48*(i-1),170,42,ShowPage.Bind(i),"nav",icons[i],0xEDF1F7))
    Panel(g,22,477,150,1,"D7DFEB",0)
    Glyph(g,0xE73E,12,495,"137654","EDF1F7",12)
    LabelAt(g,"运行中",46,497,54,32,10,"31465B","EDF1F7")
    VersionBadge(g,104,501,AppVersion)
    ; 只创建一次每个页面的控件。每组保存自身控件引用，切页仅修改可见性。
    known := Map()
    for h,c in g
        known[h] := true
    loop names.Length {
        p := A_Index
        LabelAt(g,names[p],222,24,420,40,19,"182437","F4F6FA",true)
        LabelAt(g,desc[p],223,67,540,22,10,"536278","F4F6FA")
        if p <= 3 {
            field := ["Launch","Plain","Ime"][p]
            view.states[field] := LabelAt(g,"",720,30,53,36,10,"44546A","F4F6FA")
            view.switches[field] := SwitchAt(g,775,30,cfg.%field%,ToggleGroup.Bind(field),names[p],0xF4F6FA)
        }
        switch p {
            case 1: LaunchPage(g)
            case 2,3: KeysPage(g,p)
            case 4: SymbolsPage(g)
            case 5: SystemPage(g)
        }
        group := []
        for h,c in g {
            if !known.Has(h) {
                known[h] := true
                group.Push(c)
                c.Visible := false
            }
        }
        view.pages.Push(group)
    }
    mainGui := g
}

VersionBadge(g,x,y,version) {
    Panel(g,x,y,68,24,"DDEAF9",6)
    LabelAt(g,version,x+4,y+1,60,22,9,"09559A","DDEAF9",true,"Center")
}

ShowPage(which, *) {
    global page, view, mainGui, editor
    if editor || (mainGui && view.active = which)
        return
    opening := !mainGui
    if opening
        BuildSettings()
    page := which
    RefreshPage(true)
    if opening
        Present(mainGui,"w" Px(856) " h" Px(552))
}

; 仅切页或替换整批启动项时合并绘制。隐藏窗口不发 WM_SETREDRAW，
; 因为 Windows 收到恢复绘制的消息时可能会把它重新显示出来。
RefreshPage(batch := false) {
    global mainGui, view, page, cfg, ButtonStyles
    if !mainGui
        return
    h := mainGui.Hwnd
    changing := view.active != page
    freeze := batch && DllCall("IsWindowVisible","ptr",h)
    if freeze
        DllCall("SendMessage","ptr",h,"uint",0xB,"ptr",0,"ptr",0)
    try {
        if changing {
            if view.active {
                for c in view.pages[view.active]
                    c.Visible := false
                SetButtonStyle(view.nav[view.active],"nav")
            }
            for c in view.pages[page]
                c.Visible := true
            SetButtonStyle(view.nav[page],"selected")
            view.active := page
        }
        props := [["Launch"],["Plain"],["Ime"],["Pairs","Doubles"],["Admin"]]
        for field in props[page] {
            btn := view.switches[field]
            UpdateSwitch(btn,cfg.%field%,ButtonStyles[btn.Hwnd].Name,!changing)
            if view.states.Has(field)
                SetLabel(view.states[field],cfg.%field% ? "已开启" : "已关闭")
        }
        switch page {
            case 1: UpdateLaunch(batch)
            case 2,3:
                for field in (page=2 ? ["CopyKey","PasteKey"] : ["English","Chinese","ToggleKey"])
                    SetLabel(view.keys[field],PrettyKey(cfg.%field%))
            case 4:
                for mark,btn in view.mods
                    SetButtonStyle(btn,InStr(cfg.Prefix,mark) ? "primary" : "normal")
                for key,label in view.symbols
                    SetLabel(label,PrettyKey(cfg.Prefix) " + " key)
            case 5:
                if view.mode.Value != cfg.Startup+1
                    view.mode.Choose(cfg.Startup+1)
                status := StartupStatus(cfg.Startup)
                view.status.Opt("c" (status="与系统设置一致" ? "146849" : "994200"))
                SetLabel(view.status,status)
        }
    } finally {
        if freeze {
            DllCall("SendMessage","ptr",h,"uint",0xB,"ptr",1,"ptr",0)
            DllCall("RedrawWindow","ptr",h,"ptr",0,"ptr",0,"uint",0x185)
        }
    }
}

HideSettings(*) {
    global mainGui, view
    if mainGui
        CloseWindow(mainGui)
    mainGui := view := 0
}

LaunchPage(g) {
    global view
    view.empty := [Panel(g,222,112,606,320),Glyph(g,0xE8A7,505,205),
        LabelAt(g,"尚未添加启动项",262,251,526,40,13,"34415A","FFFFFF",true,"Center")]
    loop 4 {
        slot := A_Index
        y := 109+86*(slot-1)
        row := {Back:Panel(g,222,y,606,78)}
        row.Icon := g.AddPicture(Box(239,y+23,32,32) " BackgroundFFFFFF")
        row.Fallback := Glyph(g,0xE8A5,236,y+21)
        row.Title := LabelAt(g,"",285,y+11,228,26,11,"192940","FFFFFF",true)
        row.Path := LabelAt(g,"",285,y+40,228,23,9,"526279")
        row.Key := ButtonAt(g,"",519,y+21,154,36,RowAction.Bind(slot,RecordApp),"key")
        row.Enabled := SwitchAt(g,691,y+21,false,RowAction.Bind(slot,FlipApp),"启动项")
        row.Edit := ButtonAt(g,"编辑",766,y+20,42,38,RowAction.Bind(slot,EditApp),"icon",0xE70F)
        view.rows.Push(row)
    }
    view.count := LabelAt(g,"",224,467,80,36,10,"536278","F4F6FA")
    view.prev := ButtonAt(g,"上一页",303,467,36,36,TurnPage.Bind(-1),"icon",0xE76B,0xF4F6FA)
    view.number := LabelAt(g,"",344,467,62,36,10,"38465E","F4F6FA",false,"Center")
    view.next := ButtonAt(g,"下一页",411,467,36,36,TurnPage.Bind(1),"icon",0xE76C,0xF4F6FA)
    ButtonAt(g,"＋  添加启动项",682,465,146,40,EditApp.Bind(0),"primary",0,0xF4F6FA)
    LabelAt(g,"点击蓝色键位可直接录制新快捷键。",224,507,420,22,9,"56667C","F4F6FA")
}

RowAction(slot,action,args*) {
    global listPage
    action.Call((listPage-1)*4+slot,args*)
}

UpdateLaunch(batch) {
    global cfg, view, listPage
    count := cfg.Apps.Length
    last := Max(1,Ceil(count/4))
    listPage := Min(last,Max(1,listPage))
    if batch {
        for c in view.empty
            c.Visible := !count
        view.prev.Visible := listPage > 1
        view.next.Visible := listPage < last
        view.number.Visible := last > 1
        SetLabel(view.number,listPage " / " last)
        SetLabel(view.count,"共 " count " 项")
    }
    for slot,row in view.rows {
        i := (listPage-1)*4 + slot
        if batch {
            for _,c in row.OwnProps()
                c.Visible := i <= count
        }
        if i > count
            continue
        a := cfg.Apps[i]
        if batch {
            ok := FileExist(a.Path)
            isDir := InStr(ok,"D")
            loaded := false
            if ok && !isDir && a.Path ~= "i)\.(exe|ico)$" {
                try {
                    row.Icon.Value := "*Icon1 *w" Px(32) " *h" Px(32) " " a.Path
                    loaded := true
                }
            }
            row.Icon.Visible := loaded
            row.Fallback.Visible := !loaded
            SetLabel(row.Fallback,Chr(isDir ? 0xE8B7 : 0xE8A5))
            SetLabel(row.Title,a.Name)
            row.Path.Opt("c" (ok ? "526279" : "AE3B23"))
            SetLabel(row.Path,ok ? a.Path : "路径失效 · 请编辑启动项")
            SetLabel(row.Edit,"编辑 " a.Name)
        }
        SetLabel(row.Key,PrettyKey(a.Key))
        UpdateSwitch(row.Enabled,a.Enabled,a.Name,!batch)
    }
}

TurnPage(delta,*) {
    global listPage
    listPage += delta
    RefreshPage(true)
}

FlipApp(i,*) {
    s := Draft()
    a := s.Apps[i].Clone()
    a.Enabled := !a.Enabled
    s.Apps[i] := a
    SaveAndShow(s)
}

SaveAndShow(s, repair := false) {
    if CommitSettings(s,repair)
        RefreshPage()
}

KeysPage(g,p) {
    global cfg,view
    items := p = 2 ? [
        ["CopyKey","复制为纯文本","复制选中内容并移除格式",0xE8C8],
        ["PasteKey","粘贴为纯文本","清除剪贴板格式后粘贴",0xE77F]]
        : [["English","切到英文","默认单击左 Shift",0xE765],
        ["Chinese","切到中文","默认单击右 Shift",0xE775],
        ["ToggleKey","快捷开关","即使本组关闭，也能用它重新开启",0xE7E8]]
    for i, item in items {
        y := 109+(i-1)*94
        Panel(g,222,y,606,86)
        Glyph(g,item[4],238,y+25)
        LabelAt(g,item[2],288,y+15,290,27,11,"202A3D","FFFFFF",true)
        LabelAt(g,item[3],288,y+44,306,25,10,"526279")
        key := item[1]
        view.keys[key] := ButtonAt(g,PrettyKey(cfg.%key%),601,y+24,205,38,RecordField.Bind(key),"key")
    }
    y := 109+items.Length*94
    Panel(g,222,y,606,78,"E7F0FC")
    Glyph(g,0xE946,236,y+21,"195896","E7F0FC")
    LabelAt(g,"点击蓝色键位录制，按 Esc 取消。",282,y+12,520,26,10,"28456B","E7F0FC")
    text := p = 2 ? "粘贴会改变剪贴板内容。复制超时会尝试恢复之前的内容。" : "单独轻按 Shift 须在 500 毫秒内松开。组合键不会触发轻按。"
    LabelAt(g,text,282,y+39,526,26,10,"28456B","E7F0FC")
    ButtonAt(g,"恢复默认键位",680,483,148,38,ResetKeys.Bind(p),"normal",0,0xF4F6FA)
}

ResetKeys(p,*) {
    s := Draft()
    original := Defaults()
    for field in (p = 2 ? ["CopyKey","PasteKey"] : ["English","Chinese","ToggleKey"])
        s.%field% := original.%field%
    SaveAndShow(s)
}

SymbolsPage(g) {
    global cfg,view
    Panel(g,222,109,606,287)
    LabelAt(g,"中文标点快捷键",244,121,276,34,11,"202A3D","FFFFFF",true)
    view.switches["Pairs"] := SwitchAt(g,760,120,cfg.Pairs,ToggleGroup.Bind("Pairs"),"中文标点快捷键")
    LabelAt(g,"组合前缀",244,169,98,36)
    for i, mark in ["#","^","!","+"] {
        view.mods[mark] := ButtonAt(g,PrettyKey(mark),348+(i-1)*94,169,86,36,FlipModifier.Bind(mark),
            InStr(cfg.Prefix,mark) ? "primary" : "normal")
    }
    Panel(g,242,222,566,1,"E3E8F0",0)
    index := 0
    for key, chars in Symbols() {
        x := 244+Mod(index,2)*284, y := 232+Floor(index/2)*38
        view.symbols[key] := LabelAt(g,PrettyKey(cfg.Prefix) " + " key,x,y,210,33,10,"475972")
        LabelAt(g,chars,x+214,y,59,33,13,"09559A","FFFFFF",true)
        index++
    }
    Panel(g,222,408,606,108)
    LabelAt(g,"连续标点替换",244,418,344,31,11,"202A3D","FFFFFF",true)
    view.switches["Doubles"] := SwitchAt(g,760,416,cfg.Doubles,ToggleGroup.Bind("Doubles"),"连续标点替换")
    LabelAt(g,"中文模式下连按两次，输入一个半角符号。搜狗组词时暂停。",244,451,550,25,10,"536278")
    LabelAt(g,",,  →  ,               ..  →  .               \\  →  \               `;`;  →  `;",244,477,548,28,11,"09559A")
}

FlipModifier(mod,*) {
    s := Draft()
    prefix := ""
    for m in ["#","^","!","+"]
        if (!!InStr(s.Prefix,m)) != (mod = m)
            prefix .= m
    s.Prefix := prefix
    SaveAndShow(s)
}

SystemPage(g) {
    global cfg,started,view,AppVersion,AppIcon
    Panel(g,222,109,606,86)
    Glyph(g,0xEA18,237,134)
    LabelAt(g,"管理员权限启动",286,121,416,29,11,"202A3D","FFFFFF",true)
    LabelAt(g,"当前为" (A_IsAdmin ? "管理员权限" : "普通权限") "，更改将在下次启动时生效。",286,151,446,25,10,"526279")
    view.switches["Admin"] := SwitchAt(g,760,134,cfg.Admin,ToggleGroup.Bind("Admin"),"管理员权限启动")
    Panel(g,222,205,606,162)
    Glyph(g,0xE823,237,224)
    LabelAt(g,"登录时启动",286,224,164,35,11,"202A3D","FFFFFF",true)
    view.mode := g.AddDropDownList(Box(555,225,250,32) " Choose" (cfg.Startup+1) " R3",["关闭","普通  ·  启动文件夹","高优先级  ·  计划任务"])
    view.mode.OnEvent("Change",ChangeStartup)
    LabelAt(g,"高优先级任务在任何用户登录时触发，设置时需要管理员权限。",286,267,531,26,10,"526279")
    view.status := LabelAt(g,"",286,305,365,36,10,"146849")
    ButtonAt(g,"重新应用",685,304,118,38,RepairStartup)
    Panel(g,222,378,606,132)
    g.AddPicture(Box(244,405,48,48) " BackgroundFFFFFF",AppIcon)
    LabelAt(g,"梦魇",310,399,48,32,13,"182437","FFFFFF",true)
    VersionBadge(g,361,403,AppVersion)
    LabelAt(g,"AutoHotkey " A_AhkVersion,446,403,205,24,10,"526279")
    blog := g.AddLink(Box(310,436,365,24) " BackgroundFFFFFF c526279",
        '作者  轻舟逸梦    ·    博客  <a href="https://qzym.top">qzym.top</a>')
    FontFor(blog,10)
    LabelAt(g,"本次启动于 " started,310,462,380,24,10,"526279")
    ButtonAt(g,"检查更新",686,401,116,36,CheckNow,"key")
    ButtonAt(g,"配置目录",686,448,116,36,OpenConfig)
}

OpenConfig(*) {
    global configPath
    SplitPath(configPath,,&folder)
    Run('explorer.exe "' folder '"')
}

RepairStartup(*) {
    SaveAndShow(Draft(),true)
}
ChangeStartup(ctrl,*) {
    global cfg
    s := Draft()
    s.Startup := ctrl.Value-1
    if !CommitSettings(s)
        ctrl.Choose(cfg.Startup+1)
    else
        RefreshPage()
}
