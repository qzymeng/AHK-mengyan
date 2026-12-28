; 录制仅在用户点击键位后启动，离开当前窗口、Esc 或超时即停止。
class KeyRecorder {
    static Read(ctrl, allowShift := false) {
        global recording
        if recording
            return ""
        r := KeyRecorder()
        r.AllowShift := allowShift
        r.Key := ""
        r.Invalid := false
        r.Held := Map()
        r.Window := ctrl.Gui.Hwnd
        ih := InputHook("L0 T10 I1")
        ih.KeyOpt("{All}","NS")
        ih.OnKeyDown := ObjBindMethod(r,"Down")
        ih.OnKeyUp := ObjBindMethod(r,"Up")
        guard := (*) => WinActive(r.Window) ? 0 : ih.Stop()
        before := ctrl.Text
        recording := true
        try {
            ctrl.Text := "请按键  ·  Esc 取消"
            ctrl.Redraw()
            ih.Start()
            SetTimer(guard,80)
            ih.Wait()
            if r.Invalid
                Notify("请使用带修饰键的组合键或 F1–F24。")
            return r.Key
        } finally {
            SetTimer(guard,0)
            ih.Stop()
            recording := false
            try {
                ctrl.Text := before
                ctrl.Redraw()
            }
        }
    }
    Down(ih,vk,sc) {
        key := GetKeyName(Format("vk{:02X}sc{:03X}",vk,sc))
        if vk = 27 {
            ih.Stop()
            return
        }
        if RegExMatch(key,"i)^(L|R)?(Control|Ctrl|Alt|Shift|Win)$") {
            this.Held[key] := true
            return
        }
        prefix := ""
        for pair in [["Win","#"],["Control","^"],["Alt","!"],["Shift","+"]]
            for held in this.Held
                if InStr(held,pair[1]) || (pair[1]="Control" && InStr(held,"Ctrl")) {
                    prefix .= pair[2]
                    break
                }
        if (prefix || RegExMatch(key,"^F([1-9]|1\d|2[0-4])$")) && key != ""
            this.Key := prefix (StrLen(key)=1 ? StrLower(key) : key)
        else
            this.Invalid := true
        ih.Stop()
    }
    Up(ih,vk,sc) {
        key := GetKeyName(Format("vk{:02X}sc{:03X}",vk,sc))
        if this.Held.Has(key) {
            if this.AllowShift && this.Held.Count=1 && (key="LShift" || key="RShift")
                this.Key := key
            ih.Stop()
        }
    }
}

RecordField(field,ctrl,*) {
    key := KeyRecorder.Read(ctrl,field="English" || field="Chinese")
    if key != "" {
        s := Draft()
        s.%field% := key
        SaveAndShow(s)
    }
}
RecordApp(index,ctrl,*) {
    key := KeyRecorder.Read(ctrl)
    if key != "" {
        s := Draft()
        a := s.Apps[index].Clone()
        a.Key := key
        s.Apps[index] := a
        SaveAndShow(s)
    }
}

EditApp(index,*) {
    global mainGui, editor, cfg
    if !index && cfg.Apps.Length >= 100 {
        Alert("最多可添加 100 个启动项。")
        return
    }
    a := index ? cfg.Apps[index].Clone() : {Name:"",Path:"",Key:"",Enabled:1}
    title := index ? "编辑启动项" : "添加启动项"
    g := NewWindow(title, "+Owner" mainGui.Hwnd " -MinimizeBox")
    g.OnEvent("Close",CancelEdit)
    g.OnEvent("Escape",CancelEdit)
    LabelAt(g,title,24,16,330,42,16,"182437","F4F6FA",true)
    Panel(g,24,70,486,320)
    LabelAt(g,"常用工具",44,87,112,34)
    items := ["自定义路径"]
    for name in SystemTools()
        items.Push(name)
    tools := g.AddDropDownList(Box(160,89,327,32) " Choose1 R9",items)
    LabelAt(g,"名称",44,143,112,34)
    nameEdit := g.AddEdit(Box(160,142,327,32) " Limit55",a.Name)
    LabelAt(g,"启动路径",44,195,112,34)
    pathEdit := g.AddEdit(Box(160,195,327,32),a.Path)
    tools.OnEvent("Change",ChooseTool.Bind(nameEdit,pathEdit))
    ButtonAt(g,"选择文件",160,237,105,32,BrowseTarget.Bind(nameEdit,pathEdit,false))
    ButtonAt(g,"选择文件夹",275,237,115,32,BrowseTarget.Bind(nameEdit,pathEdit,true))
    LabelAt(g,"快捷键",44,282,112,38)
    ButtonAt(g,a.Key ? PrettyKey(a.Key) : "点击录制组合键",160,282,327,38,RecordEdit.Bind(a),"key")
    LabelAt(g,"启用此项",44,338,112,36)
    SwitchAt(g,154,338,a.Enabled,EditSwitch.Bind(a),"启动项")
    if index
        ButtonAt(g,"删除",24,411,86,38,RemoveItem.Bind(index),"danger",0,0xF4F6FA)
    ButtonAt(g,"取消",307,411,93,38,CancelEdit,"normal",0,0xF4F6FA)
    ButtonAt(g,"保存",412,411,98,38,SaveItem.Bind(index,a,nameEdit,pathEdit),"primary",0,0xF4F6FA)
    editor := g
    mainGui.Opt("+Disabled")
    mainGui.GetPos(&x,&y,&w,&h)
    Present(g,"x" x+Round((w-Px(534))/2) " y" y+Px(25) " w" Px(534) " h" Px(472))
}

ChooseTool(nameEdit,pathEdit,ctrl,*) {
    if ctrl.Value > 1 {
        nameEdit.Value := ctrl.Text
        pathEdit.Value := SystemTools()[ctrl.Text]
    }
}

BrowseTarget(nameEdit,pathEdit,folder,*) {
    global editor
    editor.Opt("+OwnDialogs")
    path := folder ? DirSelect(,0,"选择启动文件夹") : FileSelect(3,,"选择程序、快捷方式或文件")
    if path {
        pathEdit.Value := path
        SplitPath(path,&name,,,&stem)
        nameEdit.Value := folder ? name : stem
    }
}

EditSwitch(a,ctrl,*) {
    global ButtonStyles
    a.Enabled := !a.Enabled
    ctrl.Text := a.Enabled ? "已开启" : "已关闭"
    ButtonStyles[ctrl.Hwnd].Style := a.Enabled ? "on" : "off"
    ctrl.Redraw()
}

RecordEdit(a,ctrl,*) {
    key := KeyRecorder.Read(ctrl)
    if key != "" {
        a.Key := key
        ctrl.Text := PrettyKey(key)
        ctrl.Redraw()
    }
}

SaveItem(index,a,nameEdit,pathEdit,*) {
    global listPage
    a.Name := Trim(nameEdit.Value)
    a.Path := Trim(pathEdit.Value,' "')
    if !a.Name || !FileExist(a.Path) || InStr(a.Path,"*") || InStr(a.Path,"?") {
        Alert("请填写名称，并选择一个存在的文件或文件夹。")
        return
    }
    if !a.Key {
        Alert("请先录制一个组合键或功能键。")
        return
    }
    s := Draft()
    if index
        s.Apps[index] := a
    else
        s.Apps.Push(a)
    if CommitSettings(s) {
        if !index
            listPage := Ceil(s.Apps.Length/4)
        CancelEdit()
        ShowPage()
    }
}

RemoveItem(index,*) {
    global editor
    editor.Opt("+OwnDialogs")
    s := Draft()
    item := s.Apps.RemoveAt(index)
    if MsgBox("移除「" item.Name "」的启动快捷键？原文件将保留。","删除启动项","YesNo Default2 Icon?") = "Yes"
        && CommitSettings(s) {
        CancelEdit()
        ShowPage()
    }
}

CancelEdit(*) {
    global editor,mainGui
    mainGui.Opt("-Disabled")
    CloseWindow(editor)
    editor := 0
    WinActivate(mainGui.Hwnd)
}
