/*
AutoHotkey 版本: 1.1.33.02
操作系统:    10.0.19044
作者:        梦魇
脚本说明：   个人使用脚本
*/
#NoEnv
#IfWinActive
#SingleInstance Force ;脚本已经运行时 跳过对话框并自动替换旧实例
SetWorkingDir %A_ScriptDir%
SetBatchLines -1
#UseHook

timeInterval := 500
;脚本启动时间
activateTime := A_YYYY "-" A_MM "-" A_DD " " A_Hour ":" A_Min ":" A_Sec
;脚本版本
Version:="V1.0.2"
;功能
Function1:="全局"
Function2:="1.快捷启动：记事本(Win+N)、计算器(Win+J)、浏览器(Ctrl+Alt+1)、原神(Ctrl+Alt+2)"
Function3:="2.复制并清除格式(Ctrl+G)、清除格式并粘贴(Ctrl+Shift+V)"
Function4:="3.固定切换中英文(左Shift英文、右Shift中文)"
Function5:="设置"

Autograph1:="梦魇 " Version
jcgly:=A_IsAdmin ? " 管理员" : "非管理员"


ToolTip --------`n   启动`n--------`n%jcgly%
sleep 2000
ToolTip

FileReadLine myicon, 数据.txt, 1
FileReadLine msedgeexe, 数据.txt, 5
FileReadLine YuanShenexe, 数据.txt, 6
Menu Tray, Icon, %myicon%

Menu, tixt, Add, 作者:by梦魇, txt
Menu, tixt, Add, 版本: %Version%, txt
Menu, tixt, Add, 脚本启动时间: %activateTime%, txt

Menu, tixt1, Add, %Function1%, txt
Menu, tixt1, Add, %Function2%, txt
Menu, tixt1, Add, %Function3%, txt
Menu, tixt1, Add, %Function4%, txt
Menu, tixt1, Add, %Function5%, Settings

Menu, tixt2, Add, %jcgly%, txt

Menu, Tray, Tip, % Autograph1
Menu, Tray, Add, 信息, :tixt
Menu, Tray, Add, 功能, :tixt1
Menu, Tray, Add, 查看是否以管理员身份运行, :tixt2
Menu, Tray, Add, 退出, exitc
Menu, Tray, NoStandard
Menu, tray, Icon, 1&, %myicon%
Menu, tixt1, Icon, 1&, %myicon%

refresh()

return

;------------------------------------------------------------------
exitc:
  ExitApp
Return
txt:
Return

Settings:
    Gui MinGui:New
    Gui Font, s9, Segoe UI
    Gui Add, CheckBox, x24 y10 w120 h23 vcb1, 快捷启动
    Gui Add, CheckBox, x24 y35 w120 h23 vcb2, 无格式复制粘贴
    Gui Add, CheckBox, x24 y60 w120 h23 vcb3, 中英文切换
    
    FileReadLine cb1, 数据.txt, 2
    FileReadLine cb2, 数据.txt, 3
    FileReadLine cb3, 数据.txt, 4
    
    GuiControl,, cb1, %cb1%
    GuiControl,, cb2, %cb2%
    GuiControl,, cb3, %cb3%
    
    Gui Add, Button, x7 y102 w80 h23 gok, 确定
    Gui Add, Button, x149 y102 w80 h23 gCancel, 取消

    Gui Show, AutoSize, 设置
Return

Cancel:
    WinClose 设置
Return

ok:
    GuiControlGet cb1
    GuiControlGet cb2
    GuiControlGet cb3
    ModifyingText("数据.txt", cb1, 2)
    ModifyingText("数据.txt", cb2, 3)
    ModifyingText("数据.txt", cb3, 4)
    refresh()
    WinClose 设置
Return


;------------------------------------------------------------------
computer:
    Run calc.exe
return

Notepad:
    Run, notepads
return

Browser:
    ; Run, D:\应用程序\联想\联想浏览器\SLBrowser\SLBrowser.exe
    Run, %msedgeexe%
return

Genshin:
    Run, %YuanShenexe%
    ToolTip 正在启动原神…………
    sleep 5000
    ToolTip
return

;------------------------------------------------------------------
;获取数据(文件路径)
GetData(FilePath){
    Array := Object()
    Loop, Read, %FilePath%
    {
        Head := StrSplit(A_LoopReadLine, ":")
        Array.Insert(SubStr(A_LoopReadLine, 1, StrLen(Head[1])), SubStr(A_LoopReadLine, StrLen(Head[1])+2))
    }
    return Array
}


;设置数据文件(文件路径, 键, 值)
SetData(FilePath, Key, Value){
    Array := GetData(FilePath)
    Array[key] := Value
    data := ""
    for index, element in Array
    {
        data .= index . ":" . element . "`n"
    }
    data := RTrim(data, "`n")
    if FileExist(FilePath)
    {
        FileDelete %FilePath%
        if ErrorLevel
        {
            MsgBox 覆盖数据失败！！！
            return
        }
    }
    FileAppend %data%, %FilePath%, UTF-8
}


ModifyingText(FileName, LineTxt, int:=0){
    txt:=""
    NewLine:=""
    Loop, Read, %FileName%
    {
        if(int < 1){
            FileAppend %LineTxt%, %FileName%, UTF-8
            Break
        }
        if(A_Index = int){
            txt := txt LineTxt "`n"
        }
        Else{
            txt := txt A_LoopReadLine "`n"
        }
    }
    txt := RTrim(txt, "`n")
    if FileExist(FileName)
    {
        FileDelete %FileName%
        if ErrorLevel
        {
            MsgBox 覆盖数据失败！！！
            return
        }
    }
    FileAppend %txt%, %FileName%, UTF-8
}

refresh(){
    FileReadLine cb1, 数据.txt, 2
    FileReadLine cb2, 数据.txt, 3
    FileReadLine cb3, 数据.txt, 4
    
    Hotkey, #j, computer
    Hotkey, #n, Notepad
    Hotkey, ^!1, Browser
    Hotkey, ^!2, Genshin
    
    Hotkey, ^g, copy
    Hotkey, ^+v, affix
    
    if(cb1 = 0){
        Hotkey, #j, off
        Hotkey, #n, off
        Hotkey, ^!1, off
        Hotkey, ^!2, off
        Menu, tixt1, Disable, 2&
    }
    Else{
        Hotkey, #j, on
        Hotkey, #n, on
        Hotkey, ^!1, on
        Hotkey, ^!2, on
        Menu, tixt1, Enable, 2&
    }
    if(cb2 = 0){
        Hotkey, ^g, off
        Hotkey, ^+v, off
        Menu, tixt1, Disable, 3&
    }
    Else{
        Hotkey, ^g, on
        Hotkey, ^+v, on
        Menu, tixt1, Enable, 3&
    }
    if(cb3 = 0){
        Menu, tixt1, Disable, 4&
    }
    Else{
        Menu, tixt1, Enable, 4&
    }
}


;------------------------------------------------------------------
;复制并清除格式ctrl+g
copy:
  ;复制选定文本到剪贴板
  Send, ^c
  ;清除剪贴板中的格式
  Clipboard := Clipboard
return

;清除格式并粘贴ctrl+shift+v
affix:
  ;清除剪贴板中的格式
  Clipboard := Clipboard
  ;粘贴文本到目标应用
  SendInput, ^v
return
;------------------------------------------------------------------
~XButton1 & ~XButton2::Reload

; 左Shift强制切换到英文输入法，右Shift强制切换到中文输入法

; 英文模式
~LShift:: 
return
~LShift up::
    FileReadLine cb3, 数据.txt, 4
	if (A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "LShift" && cb3 = 1) {
		if ( GetKeyState("CapsLock", "T") ) {
			SetCapsLockState,Off
		}
		
		if ( WinExist("ahk_class SoPY_Comp") ) {
			Send {Enter}
		}
		
		IME_SET(0)
	}
	
return

; 切换到搜狗输入法，设置中文模式
~$RShift:: 
return
~$RShift up:: 
    FileReadLine cb3, 数据.txt, 4
	if ( A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "RShift" && cb3 = 1) {
		if ( GetKeyState("CapsLock", "T") ) {
			SetCapsLockState,Off
		}
		
		sleep 50
		
		IME_SET(1)
		
		;send ^ ;这里发送下 ctrl，因为我设置了搜狗的切换为该键，利用搜狗再做一次切换，解决一些软件下无法切换到中文
	}

return

#include 强制切换中英文\IME.ahk
#include 强制切换中英文\replace_punctuation.ahk