editor := 0
ShowPage(which := 0, *) {
    global mainGui, page, editor, cfg
    if editor {
        WinActivate(editor.Hwnd)
        return
    }
    if which
        page := which
    prev := mainGui
    pos := ""
    if prev && WinExist(prev.Hwnd) {
        if WinGetMinMax(prev.Hwnd) = -1
            WinRestore(prev.Hwnd)
        prev.GetPos(&x,&y)
        pos := "x" x " y" y
    }
    names := ["快捷启动","纯文本复制粘贴","中英文切换","标点输入","常规设置"]
    icons := [0xE8A7,0xE8C8,0xE775,0xE8D2,0xE713]
    desc := ["为常用应用、文件和文件夹设置全局快捷键。","复制或粘贴时只保留文本内容。","为当前输入法指定英文和中文模式。","自定义中文标点组合键和连续输入规则。","管理权限、登录启动方式与程序信息。"]
    g := NewWindow("梦魇  ·  设置")
    g.OnEvent("Close",HideSettings)
    g.OnEvent("Escape",HideSettings)
    Panel(g,0,0,194,552,"EDF1F7",0)
    g.AddPicture(Box(23,26,42,42),A_ScriptDir "\assets\moon.ico")
    LabelAt(g,"梦魇",76,21,98,32,15,"172337","EDF1F7",true)
    LabelAt(g,"快捷键管理",77,52,102,18,9,"556479","EDF1F7")
    for i, name in names
        ButtonAt(g,name,12,100+48*(i-1),170,42,ShowPage.Bind(i),page=i ? "selected" : "nav",icons[i],0xEDF1F7)
    Panel(g,22,469,150,1,"D7DFEB",0)
    Glyph(g,0xE73E,14,482,"137654","EDF1F7",12)
    LabelAt(g,"后台运行中",50,483,132,32,10,"31465B","EDF1F7")
    LabelAt(g,"梦魇  2.0.0",26,514,149,22,9,"596A7F","EDF1F7")
    LabelAt(g,names[page],222,24,420,40,19,"182437","F4F6FA",true)
    LabelAt(g,desc[page],223,67,540,22,10,"536278","F4F6FA")
    if page <= 3 {
        field := ["Launch","Plain","Ime"][page]
        LabelAt(g,cfg.%field% ? "已开启" : "已关闭",720,30,53,36,10,"44546A","F4F6FA")
        SwitchAt(g,775,30,cfg.%field%,ToggleGroup.Bind(field),names[page],0xF4F6FA)
    }
    switch page {
        case 1: LaunchPage(g)
        case 2,3: KeysPage(g,page)
        case 4: SymbolsPage(g)
        case 5: SystemPage(g)
    }
    mainGui := g
    Present(g,pos " w" Px(856) " h" Px(552))
    if prev
        CloseWindow(prev)
}

HideSettings(*) {
    global mainGui
    if mainGui
        CloseWindow(mainGui)
    mainGui := 0
}

LaunchPage(g) {
    global cfg, listPage
    count := cfg.Apps.Length
    last := Max(1,Ceil(count/4))
    listPage := Min(last,Max(1,listPage))
    if !count {
        Panel(g,222,112,606,320)
        Glyph(g,0xE8A7,505,205)
        LabelAt(g,"尚未添加启动项",262,251,526,40,13,"34415A","FFFFFF",true,"Center")
    }
    loop Min(4,count-(listPage-1)*4) {
        i := (listPage-1)*4 + A_Index
        a := cfg.Apps[i]
        y := 109+86*(A_Index-1)
        Panel(g,222,y,606,78)
        ok := FileExist(a.Path)
        SplitPath(a.Path,&file)
        icon := InStr(ok,"D") ? 0xE8B7 : 0xE8A5
        if !ok || InStr(ok,"D") || !(file ~= "i)\.(exe|ico)$")
            Glyph(g,icon,236,y+21)
        else {
            try g.AddPicture(Box(239,y+23,32,32) " Icon1 BackgroundFFFFFF",a.Path)
            catch
                Glyph(g,icon,236,y+21)
        }
        LabelAt(g,a.Name,285,y+11,228,26,11,"192940","FFFFFF",true)
        LabelAt(g,ok ? a.Path : "路径失效 · 请编辑启动项",285,y+40,228,23,9,ok ? "526279" : "AE3B23")
        ButtonAt(g,PrettyKey(a.Key),519,y+21,154,36,RecordApp.Bind(i),"key")
        SwitchAt(g,691,y+21,a.Enabled,FlipApp.Bind(i),a.Name)
        ButtonAt(g,"编辑 " a.Name,766,y+20,42,38,EditApp.Bind(i),"icon",0xE70F)
    }
    LabelAt(g,"共 " count " 项",224,467,80,36,10,"536278","F4F6FA")
    if last > 1 {
        if listPage > 1
            ButtonAt(g,"上一页",303,467,36,36,TurnPage.Bind(-1),"icon",0xE76B,0xF4F6FA)
        LabelAt(g,listPage " / " last,344,467,62,36,10,"38465E","F4F6FA",false,"Center")
        if listPage < last
            ButtonAt(g,"下一页",411,467,36,36,TurnPage.Bind(1),"icon",0xE76C,0xF4F6FA)
    }
    ButtonAt(g,"＋  添加启动项",682,465,146,40,EditApp.Bind(0),"primary",0,0xF4F6FA)
    LabelAt(g,"点击蓝色键位可直接录制新快捷键。",224,507,420,22,9,"56667C","F4F6FA")
}

TurnPage(delta,*) {
    global listPage
    listPage += delta
    ShowPage()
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
        ShowPage()
}

KeysPage(g,p) {
    global cfg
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
        ButtonAt(g,PrettyKey(cfg.%key%),601,y+24,205,38,RecordField.Bind(key),"key")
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
    global cfg
    Panel(g,222,109,606,287)
    LabelAt(g,"中文标点快捷键",244,121,276,34,11,"202A3D","FFFFFF",true)
    SwitchAt(g,760,120,cfg.Pairs,ToggleGroup.Bind("Pairs"),"中文标点快捷键")
    LabelAt(g,"组合前缀",244,169,98,36)
    for i, mark in ["#","^","!","+"] {
        ButtonAt(g,PrettyKey(mark),348+(i-1)*94,169,86,36,FlipModifier.Bind(mark),
            InStr(cfg.Prefix,mark) ? "primary" : "normal")
    }
    Panel(g,242,222,566,1,"E3E8F0",0)
    index := 0
    for key, chars in Symbols() {
        x := 244+Mod(index,2)*284, y := 232+Floor(index/2)*38
        LabelAt(g,PrettyKey(cfg.Prefix) " + " key,x,y,210,33,10,"475972")
        LabelAt(g,chars,x+214,y,59,33,13,"09559A","FFFFFF",true)
        index++
    }
    Panel(g,222,408,606,108)
    LabelAt(g,"连续标点替换",244,418,344,31,11,"202A3D","FFFFFF",true)
    SwitchAt(g,760,416,cfg.Doubles,ToggleGroup.Bind("Doubles"),"连续标点替换")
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
    global cfg,started
    Panel(g,222,109,606,86)
    Glyph(g,0xEA18,237,134)
    LabelAt(g,"管理员权限启动",286,121,416,29,11,"202A3D","FFFFFF",true)
    LabelAt(g,"当前为" (A_IsAdmin ? "管理员权限" : "普通权限") "，更改将在下次启动时生效。",286,151,446,25,10,"526279")
    SwitchAt(g,760,134,cfg.Admin,ToggleGroup.Bind("Admin"),"管理员权限启动")
    Panel(g,222,205,606,162)
    Glyph(g,0xE823,237,224)
    LabelAt(g,"登录时启动",286,224,164,35,11,"202A3D","FFFFFF",true)
    mode := g.AddDropDownList(Box(555,225,250,32) " Choose" (cfg.Startup+1) " R3",["关闭","普通  ·  启动文件夹","高优先级  ·  计划任务"])
    mode.OnEvent("Change",ChangeStartup)
    LabelAt(g,"高优先级使用登录计划任务。更改时可能需要管理员权限。",286,267,531,26,10,"526279")
    status := StartupStatus(cfg.Startup)
    LabelAt(g,status,286,305,365,36,10,status = "与系统设置一致" ? "146849" : "994200")
    ButtonAt(g,"重新应用",685,304,118,38,RepairStartup)
    Panel(g,222,378,606,132)
    g.AddPicture(Box(244,405,48,48),A_ScriptDir "\assets\moon.ico")
    LabelAt(g,"梦魇   2.0.0",310,399,260,32,13,"182437","FFFFFF",true)
    LabelAt(g,"AutoHotkey  " A_AhkVersion "    ·    作者  梦魇",310,433,375,24,10,"526279")
    LabelAt(g,"本次启动于 " started,310,462,380,24,10,"526279")
    ButtonAt(g,"配置目录",686,421,116,38,OpenConfig)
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
        ShowPage()
}
