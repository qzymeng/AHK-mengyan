Symbols() {
    return Map("9","（）", ",","《》", "'","“”", "[","【】", "1","！", ";","：", "/","？")
}

PrettyKey(key) {
    result := ""
    for i, mark in ["#","^","!","+"]
        if InStr(key, mark)
            result .= ["Win","Ctrl","Alt","Shift"][i] " + "
    bare := LTrim(key, "#^!+")
    if bare = ""
        return RTrim(result, " +")
    if bare = "LShift" || bare = "RShift"
        return (bare = "LShift" ? "左" : "右") " Shift"
    return result (StrLen(bare) = 1 ? StrUpper(bare) : bare)
}

PlanKeys(s) {
    if !RegExMatch(s.Prefix, "^(?=.)#?\^?!?\+?$")
        throw Error("请选择至少一个标点修饰键。")
    if !RegExMatch(s.Startup, "^[012]$")
        throw Error("自启动选项无效。")
    plan := Map()
    plan.CaseSense := false
    ; 只为启用的动作占用键位，重新开启分组时再次校验。
    for a in s.Apps {
        if !Trim(a.Name) || !Trim(a.Path) || RegExMatch(a.Name a.Path, '[\r\n"]')
            throw Error("请填写有效的名称和路径。")
        AddBinding(plan,a.Key,a.Name,LaunchItem.Bind(a),s.Launch && a.Enabled)
    }
    AddBinding(plan,s.CopyKey,"纯文本复制",CopyPlain,s.Plain)
    AddBinding(plan,s.PasteKey,"纯文本粘贴",PastePlain,s.Plain)
    AddBinding(plan,s.English,"切到英文",SetLanguage.Bind(0),s.Ime,true)
    AddBinding(plan,s.Chinese,"切到中文",SetLanguage.Bind(1),s.Ime,true)
    AddBinding(plan,s.ToggleKey,"切换输入法功能开关",ToggleIme,true)
    for key, chars in Symbols()
        AddBinding(plan,s.Prefix key,"标点 " chars,InsertSymbol.Bind(chars),s.Pairs)
    return plan
}

AddBinding(plan, key, name, action, enabled, allowShift := false) {
    bare := LTrim(key,"#^!+")
    mods := SubStr(key,1,StrLen(key)-StrLen(bare))
    tap := key = "LShift" || key = "RShift"
    if !RegExMatch(mods,"^#?\^?!?\+?$") || !GetKeyVK(bare)
        || RegExMatch(bare,"i)^(L|R)?(Win|Control|Ctrl|Alt|Shift)$") && !(tap && allowShift)
        || (!mods && !tap && !RegExMatch(bare,"i)^F([1-9]|1\d|2[0-4])$"))
        throw Error(name " 的快捷键无效，请使用组合键或 F1–F24。")
    id := mods ":" GetKeyVK(bare)
    if !enabled
        return
    if plan.Has(id)
        throw Error(PrettyKey(key) " 已用于「" plan[id].Name "」，请为「" name "」选择其他按键。")
    plan[id] := {Key:key, Name:name, Action:action, Tap:tap}
}

; 先卸下旧绑定；如果系统拒绝某个按键则恢复整组。
ApplyKeys(plan) {
    static active := Map()
    next := Map()
    for _, b in plan {
        if b.Tap {
            next["~" b.Key] := TapDown.Bind(b.Key)
            next["~" b.Key " Up"] := TapUp.Bind(b.Key,b.Action)
        } else
            next["$" b.Key] := b.Action
    }
    HotIf(KeysAllowed)
    try {
        for key in active
            Hotkey(key,"Off")
        for key, action in next
            Hotkey(key, action, "On")
    } catch as err {
        for key in next
            try Hotkey(key,"Off")
        for key, action in active
            Hotkey(key,action,"On")
        throw Error("快捷键注册失败。 " err.Message " " err.Extra)
    } finally {
        HotIf()
    }
    active := next
}

KeysAllowed(*) {
    global recording, editor
    return !recording && !(editor && WinActive(editor.Hwnd))
}

TapTimes := Map()
TapDown(key, *) {
    global TapTimes
    TapTimes[key] := A_TickCount
}
TapUp(key, action, *) {
    global TapTimes
    if TapTimes.Has(key) && A_TickCount - TapTimes.Delete(key) < 500 && A_PriorKey = key
        action.Call()
}

LaunchItem(a, *) {
    if !FileExist(a.Path) {
        Alert("找不到「" a.Name "」。请在快捷启动中重新选择路径。`n`n" a.Path)
        return
    }
    SplitPath(a.Path,, &dir)
    try Run('"' a.Path '"',dir)
    catch as err
        Alert("无法启动「" a.Name "」。`n" err.Message)
}

CopyPlain(*) {
    previous := ClipboardAll()
    A_Clipboard := ""
    Send("^c")
    if ClipWait(1.2) {
        A_Clipboard := A_Clipboard
    } else {
        A_Clipboard := previous
        Notify("没有复制到文字，已保留之前的剪贴板。")
    }
}

PastePlain(*) {
    if A_Clipboard = "" {
        Notify("剪贴板中没有文字。")
        return
    }
    A_Clipboard := A_Clipboard
    Send("^v")
}

ToggleIme(*) {
    global cfg
    if ToggleGroup("Ime")
        Notify("中英文切换已" (cfg.Ime ? "开启" : "关闭"))
}

; 取前台线程焦点控件的 IME 窗口，限制跨进程消息的等待时间。
ImeStatus(value := -1) {
    info := Buffer(24 + 6*A_PtrSize, 0)
    NumPut("UInt",info.Size,info)
    focus := DllCall("GetGUIThreadInfo","UInt",0,"Ptr",info)
        ? NumGet(info,8 + A_PtrSize,"Ptr") : 0
    if !focus
        focus := WinExist("A")
    ime := DllCall("imm32\ImmGetDefaultIMEWnd","Ptr",focus,"Ptr")
    if !ime
        return -1
    ; IME 默认窗口通常隐藏，直接按句柄发送 WM_IME_CONTROL。
    ok := DllCall("SendMessageTimeoutW","ptr",ime,"uint",0x283,"uptr",value=-1 ? 5 : 6,
        "ptr",value=1,"uint",2,"uint",200,"uptr*",&status:=0,"ptr")
    return ok ? status : -1
}

SetLanguage(chinese, *) {
    SetCapsLockState("Off")
    if !chinese && WinExist("ahk_class SoPY_Comp")
        Send("{Enter}")
    if chinese
        Sleep(50)
    if ImeStatus(chinese) = -1
        Notify("当前窗口未响应输入法切换。")
}

InsertSymbol(chars, *) {
    SendText(chars)
    if StrLen(chars) = 2
        Send("{Left}")
}

; 英文、组词及录制期间不触发热字串，原始按键原样通过。
AllowDoubles(*) {
    global cfg
    return KeysAllowed() && cfg.Doubles && !WinExist("ahk_class SoPY_Comp") && ImeStatus() = 1
}

RegisterDoubles() {
    HotIf(AllowDoubles)
    try {
        for ch in [",",".","\",";"]
            Hotstring(":*?Z:" ch ch, InsertSymbol.Bind(ch))
    } finally {
        HotIf()
    }
}
