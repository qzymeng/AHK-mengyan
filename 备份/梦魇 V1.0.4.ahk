/*
AutoHotkey 版本: 1.1.33.02
操作系统:    10.0.19044
作者:        梦魇
脚本说明：   个人使用脚本

更新日志：
V1.0.4:
1.将设置界面功能集成在图标右键菜单。
2.增加右键菜单图标。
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
Version:="V1.0.4"
;功能
Function0:="全局"
Function1:="1.快捷启动：记事本(Win+N)、计算器(Win+J)、浏览器(Ctrl+Alt+1)、原神(Ctrl+Alt+2)"
Function2:="2.复制并清除格式(Ctrl+G)、清除格式并粘贴(Ctrl+Shift+V)"
Function3:="3.固定切换中英文(左Shift英文、右Shift中文)"

Autograph1:="梦魇 " Version
jcgly:=A_IsAdmin ? " 管理员" : "非管理员"


ToolTip --------`n   启动`n--------`n%jcgly%

data := GetData("数据.txt")
Menu Tray, Icon, img\梦.ico

Menu, tixt, Add, 作者:by梦魇, txt
Menu, tixt, Add, 版本: %Version%, txt
Menu, tixt, Add, 脚本启动时间: %activateTime%, txt

Menu, tixt1, Add, %Function0%, txt
Menu, tixt1, Add, %Function1%, Features1
Menu, tixt1, Add, %Function2%, Features2
Menu, tixt1, Add, %Function3%, Features3

Menu, tixt2, Add, %jcgly%, txt

Menu, Tray, Tip, % Autograph1
Menu, Tray, Add, 信息, :tixt
Menu, Tray, Add, 功能, :tixt1
Menu, Tray, Add, 查看是否以管理员身份运行, :tixt2
Menu, Tray, Add, 退出, exitc
Menu, Tray, NoStandard
Menu, tray, Icon, 1&, img\信息.ico
Menu, tray, Icon, 2&, img\功能.ico
Menu, tray, Icon, 3&, img\管理员.ico
Menu, tray, Icon, 4&, img\退出.ico


Menu, tixt, Icon, 1&, img\梦.ico

Menu, tixt1, Icon, 1&, img\全局.ico

refresh()

sleep 2000
ToolTip
return

;------------------------------------------------------------------
exitc:
  ExitApp
Return
txt:
Return

Features1:
    SetData("数据.txt","快捷启动" , !GetData("数据.txt")["快捷启动"])
    refresh()
Return

Features2:
    SetData("数据.txt","无格式复制粘贴" , !GetData("数据.txt")["无格式复制粘贴"])
    refresh()
Return

Features3:
    SetData("数据.txt","中英文切换" , !GetData("数据.txt")["中英文切换"])
    refresh()
Return


;------------------------------------------------------------------
computer:
    Run calc.exe
return

Notepad:
    Run notepad.exe
return

Browser:
    ; Run, D:\应用程序\联想\联想浏览器\SLBrowser\SLBrowser.exe
    Run, % data["msedgeexe"]
return

Genshin:
    Run, % data["YuanShenexe"]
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


;设置数据文件(文件路径, 键, 值, 读取方式)
SetData(FilePath, Key, Value, CompilationType := "UTF-8" ){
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
    FileAppend %data%, %FilePath%, %CompilationType%
}

;修改文件行数据(文件路径, 文本, 行数)
;ModifyingText(FileName, LineTxt, int:=0){
    ;txt:=""
    ;NewLine:=""
    ;Loop, Read, %FileName%
    ;{
        ;if(int < 1){
            ;FileAppend %LineTxt%, %FileName%, UTF-8
            ;Break
        ;}
        ;if(A_Index = int){
            ;txt := txt LineTxt "`n"
        ;}
        ;Else{
            ;txt := txt A_LoopReadLine "`n"
        ;}
    ;}
    ;txt := RTrim(txt, "`n")
    ;if FileExist(FileName)
    ;{
        ;FileDelete %FileName%
        ;if ErrorLevel
        ;{
            ;MsgBox 覆盖数据失败！！！
            ;return
        ;}
    ;}
    ;FileAppend %txt%, %FileName%, UTF-8
;}

refresh(){
    data := GetData("数据.txt")
    
    Hotkey, #j, computer
    Hotkey, #n, Notepad
    Hotkey, ^!1, Browser
    Hotkey, ^!2, Genshin
    
    Hotkey, ^g, copy
    Hotkey, ^+v, affix
    
    if(data["快捷启动"] = 0){
        Hotkey, #j, off
        Hotkey, #n, off
        Hotkey, ^!1, off
        Hotkey, ^!2, off
        Menu, tixt1, NoIcon, 2&
    }
    Else{
        Hotkey, #j, on
        Hotkey, #n, on
        Hotkey, ^!1, on
        Hotkey, ^!2, on
        Menu, tixt1, Icon, 2&, img\选中.ico
    }
    if(data["无格式复制粘贴"] = 0){
        Hotkey, ^g, off
        Hotkey, ^+v, off
        Menu, tixt1, NoIcon, 3&
    }
    Else{
        Hotkey, ^g, on
        Hotkey, ^+v, on
        Menu, tixt1, Icon, 3&, img\选中.ico
    }
    if(data["中英文切换"] = 0){
        Menu, tixt1, NoIcon, 4&
    }
    Else{
        Menu, tixt1, Icon, 4&, img\选中.ico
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
	if (A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "LShift" && GetData("数据.txt")["中英文切换"] = 1) {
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
	if ( A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "RShift" && GetData("数据.txt")["中英文切换"] = 1) {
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