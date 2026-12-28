; 保留原生 Button 的 Tab、空格、焦点和辅助功能语义，用 WM_DRAWITEM 绘制外观。
ButtonStyles := Map()
HoverButton := 0
SwitchMotion := Map()
Scale := A_ScreenDPI / 96
IconFont := FileExist(A_WinDir "\Fonts\SegoeIcons.ttf") ? "Segoe Fluent Icons" : "Segoe MDL2 Assets"

InitStyle() {
    global Scale
    MonitorGetWorkArea(,&left,&top,&right,&bottom)
    Scale := Min(Scale,(right-left-24)/856,(bottom-top-64)/552)
    OnMessage(0x2B,DrawButton)
    OnMessage(0x200,TrackButton)
    OnMessage(0x2A3,LeaveButton)
}

Px(n) {
    global Scale
    return Round(n*Scale)
}
Box(x,y,w,h) {
    return " x" Px(x) " y" Px(y) " w" (Px(x+w)-Px(x)) " h" (Px(y+h)-Px(y))
}

NewWindow(title, opts := "") {
    g := Gui("-DPIScale -MaximizeBox " opts, title)
    g.BackColor := "F4F6FA"
    g.MarginX := g.MarginY := 0
    FontFor(g)
    ; Win11 窗口圆角、标题栏颜色。
    try DllCall("dwmapi\DwmSetWindowAttribute","ptr",g.Hwnd,"int",33,"int*",2,"int",4)
    try DllCall("dwmapi\DwmSetWindowAttribute","ptr",g.Hwnd,"int",35,"int*",0xFAF6F4,"int",4)
    return g
}

FontFor(ctrl, size := 10, bold := false, family := "Microsoft YaHei UI") {
    ctrl.SetFont("s" Max(5,Round(size * Px(96)/A_ScreenDPI)) (bold ? " w600" : " w400"),family)
}

LabelAt(g, txt, x,y,w,h, size := 10, color := "202A3D", bg := "FFFFFF", bold := false, extra := "") {
    c := g.AddText(Box(x,y,w,h) " +0x4280 c" color " Background" bg " " extra,txt)
    FontFor(c,size,bold)
    return c
}

Panel(g,x,y,w,h,bg := "FFFFFF",radius := 9) {
    c := g.AddText(Box(x,y,w,h) " Disabled Background" bg)
    if radius
        WinSetRegion("0-0 W" Px(w) " H" Px(h) " R" Px(radius*2) "-" Px(radius*2),c)
    return c
}

Glyph(g,code,x,y,fg := "1265B5",bg := "FFFFFF",size := 15) {
    global IconFont
    c := LabelAt(g,Chr(code),x,y,36,36,size,fg,bg,false,"Center")
    FontFor(c,size,false,IconFont)
    return c
}

ButtonAt(g,txt,x,y,w,h,fn,style := "normal",symbol := 0,bg := 0xFFFFFF) {
    global ButtonStyles
    c := g.AddButton(Box(x,y,w,h) " -Theme",txt)
    flags := DllCall("GetWindowLong","ptr",c.Hwnd,"int",-16,"uint")
    DllCall("SetWindowLong","ptr",c.Hwnd,"int",-16,"uint",(flags & ~0xF) | 0xB)
    ButtonStyles[c.Hwnd] := {Style:style,Symbol:symbol,Bg:bg}
    c.OnEvent("Click",fn)
    return c
}

SwitchAt(g,x,y,state,fn,name,bg := 0xFFFFFF) {
    global ButtonStyles
    btn := ButtonAt(g,name (state ? " 已开启" : " 已关闭"),x,y,54,36,fn,state ? "on" : "off",0,bg)
    ButtonStyles[btn.Hwnd].Name := name
    return btn
}

SetLabel(ctrl,text) {
    if ctrl.Text !== text
        ctrl.Text := text
}

SetButtonStyle(ctrl,style) {
    global ButtonStyles
    b := ButtonStyles[ctrl.Hwnd]
    if b.Style != style {
        b.Style := style
        ctrl.Redraw()
    }
}

; 只移动滑块，不操作窗口尺寸。遵循系统的客户端动画设置。
UpdateSwitch(ctrl,state,name,animate := true) {
    global ButtonStyles, SwitchMotion
    h := ctrl.Hwnd
    b := ButtonStyles[h]
    target := state ? "on" : "off"
    b.Name := name
    if !animate && SwitchMotion.Has(h)
        SwitchMotion.Delete(h)
    if b.Style != target && animate && DllCall("IsWindowVisible","ptr",h)
        && DllCall("SystemParametersInfo","uint",0x1042,"uint",0,"int*",&enabled:=0,"uint",0) && enabled {
        from := SwitchMotion.Has(h) ? SwitchMotion[h].pos : (b.Style="on")
        SwitchMotion[h] := {start:A_TickCount,from:from,pos:from,to:!!state}
        SetTimer(AnimateSwitches,16)
    }
    SetButtonStyle(ctrl,target)
    SetLabel(ctrl,name (state ? " 已开启" : " 已关闭"))
}

AnimateSwitches() {
    global SwitchMotion
    for h, motion in SwitchMotion {
        t := Min(1,(A_TickCount-motion.start)/140)
        motion.pos := motion.to + (motion.from-motion.to)*(1-t)**3
        if t >= 1
            SwitchMotion.Delete(h)
        DllCall("InvalidateRect","ptr",h,"ptr",0,"int",0)
    }
    if !SwitchMotion.Count
        SetTimer(AnimateSwitches,0)
}

CloseWindow(g) {
    global ButtonStyles, SwitchMotion, HoverButton
    for h, c in g {
        if h = HoverButton
            HoverButton := 0
        if SwitchMotion.Has(h)
            SwitchMotion.Delete(h)
        if ButtonStyles.Has(h)
            ButtonStyles.Delete(h)
    }
    g.Destroy()
}

TrackButton(w,l,msg,h) {
    global ButtonStyles,HoverButton
    if h = HoverButton || !ButtonStyles.Has(h)
        return
    HoverButton := h
    tracking := Buffer(A_PtrSize=8 ? 24 : 16,0)
    NumPut("uint",tracking.Size,"uint",2,"ptr",h,tracking)
    DllCall("TrackMouseEvent","ptr",tracking)
    DllCall("InvalidateRect","ptr",h,"ptr",0,"int",0)
}
LeaveButton(w,l,msg,h) {
    global HoverButton
    if h = HoverButton {
        HoverButton := 0
        DllCall("InvalidateRect","ptr",h,"ptr",0,"int",0)
    }
}

Bgr(rgb) => ((rgb & 255)<<16) | (rgb & 0xff00) | (rgb>>16 & 255)

PaintBox(dc,x,y,w,h,r,fill,edge := -1) {
    brush := DllCall("CreateSolidBrush","uint",Bgr(fill),"ptr")
    pen := DllCall("CreatePen","int",0,"int",1,"uint",Bgr(edge=-1 ? fill : edge),"ptr")
    oldBrush := DllCall("SelectObject","ptr",dc,"ptr",brush,"ptr")
    oldPen := DllCall("SelectObject","ptr",dc,"ptr",pen,"ptr")
    DllCall("RoundRect","ptr",dc,"int",x,"int",y,"int",x+w,"int",y+h,"int",r,"int",r)
    DllCall("SelectObject","ptr",dc,"ptr",oldBrush)
    DllCall("SelectObject","ptr",dc,"ptr",oldPen)
    DllCall("DeleteObject","ptr",brush)
    DllCall("DeleteObject","ptr",pen)
}

PaintText(dc,text,x,w,h,color,size := 14,icon := false,left := false) {
    global IconFont
    static fonts := Map()
    id := Px(size) "-" icon
    if !fonts.Has(id)
        fonts[id] := DllCall("CreateFontW","int",-Px(size),"int",0,"int",0,"int",0,"int",400,
            "uint",0,"uint",0,"uint",0,"uint",1,"uint",0,"uint",0,"uint",5,"uint",0,
            "str",icon ? IconFont : "Microsoft YaHei UI","ptr")
    old := DllCall("SelectObject","ptr",dc,"ptr",fonts[id],"ptr")
    DllCall("SetTextColor","ptr",dc,"uint",Bgr(color))
    DllCall("SetBkMode","ptr",dc,"int",1)
    rect := Buffer(16,0)
    NumPut("int",x,"int",0,"int",x+w,"int",h,rect)
    DllCall("DrawTextW","ptr",dc,"str",text,"int",-1,"ptr",rect,"uint",0x8824 | !left)
    DllCall("SelectObject","ptr",dc,"ptr",old)
}

DrawButton(wParam,p,*) {
    global ButtonStyles,HoverButton,SwitchMotion
    if NumGet(p,"uint") != 4
        return
    offset := A_PtrSize = 8 ? 24 : 20
    h := NumGet(p,offset,"ptr")
    if !ButtonStyles.Has(h)
        return
    b := ButtonStyles[h]
    dc := NumGet(p,offset+A_PtrSize,"ptr")
    rect := offset+2*A_PtrSize
    width := NumGet(p,rect+8,"int"), height := NumGet(p,rect+12,"int")
    st := NumGet(p,16,"uint")
    hover := h=HoverButton || st&1
    kind := b.Style
    txt := GuiCtrlFromHwnd(h).Text
    PaintBox(dc,0,0,width,height,0,b.Bg)
    if kind = "on" || kind = "off" {
        on := kind = "on"
        fill := on ? (hover ? 0x0057A6 : 0x0067C0) : (hover ? 0xE3E8F0 : 0xF1F3F7)
        PaintBox(dc,Px(6),Px(7),Px(42),Px(22),Px(22),fill,on ? fill : 0x808895)
        pos := SwitchMotion.Has(h) ? SwitchMotion[h].pos : on
        PaintBox(dc,Px(10+20*pos),Px(11),Px(14),Px(14),Px(14),on ? 0xffffff : 0x566170)
    } else if kind = "nav" || kind = "selected" {
        selected := kind = "selected"
        PaintBox(dc,0,0,width,height,Px(12),selected ? 0xDDEAF9 : (hover ? 0xE3E9F1 : b.Bg))
        if selected
            PaintBox(dc,0,Px(11),Px(4),height-Px(22),Px(4),0x0067C0)
        PaintText(dc,Chr(b.Symbol),Px(8),Px(36),height,selected ? 0x0067C0 : 0x374357,18,true)
        PaintText(dc,txt,Px(48),width-Px(50),height,0x172337,14,false,true)
    } else {
        fill := hover ? 0xF1F5F9 : 0xFFFFFF
        edge := 0xD4DAE3
        color := 0x202A3D
        switch kind {
            case "primary":
                color := 0xffffff
                fill := edge := hover ? 0x00559F : 0x0067C0
            case "key":
                fill := hover ? 0xDBEBFC : 0xF1F6FE
                color := 0x09559A
                edge := 0xD4E4F7
            case "danger":
                color := 0xB42332
            case "icon", "link":
                fill := edge := hover ? 0xE3EBF6 : b.Bg
                color := kind = "link" ? 0x0067C0 : 0x43536B
        }
        PaintBox(dc,0,0,width,height,Px(12),fill,edge)
        if b.Symbol
            PaintText(dc,Chr(b.Symbol),0,width,height,color,16,true)
        else
            PaintText(dc,txt,0,width,height,color,kind = "key" ? 13 : 14)
    }
    if st & 16 && !(st & 0x200)
        DllCall("DrawFocusRect","ptr",dc,"ptr",p+rect)
    return true
}
