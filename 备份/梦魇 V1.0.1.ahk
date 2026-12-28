/*
AutoHotkey 版本: 1.1.33.02
操作系统:    10.0.19044
作者:        梦魇
脚本说明：   个人使用脚本
*/
#NoEnv
#IfWinActive
timeInterval := 500

;脚本启动时间
activateTime := A_YYYY "-" A_MM "-" A_DD " " A_Hour ":" A_Min ":" A_Sec

;脚本版本
Version:="V1.0.1"
;功能
Function1:="全局"
Function2:="1.快捷启动：记事本(Win+N)、计算器(Win+J)、浏览器(Ctrl+Alt+1)、原神(Ctrl+Alt+2)"
Function3:="2.复制并清除格式(Ctrl+G)、清除格式并粘贴(Ctrl+Shift+V)"
Function4:="3.固定切换中英文(左Shift英文、右Shift中文)"

Autograph1:="梦魇 " Version
jcgly:=A_IsAdmin ? " 管理员" : "非管理员"
ToolTip --------`n   启动`n--------`n%jcgly%
sleep 2000
ToolTip

Menu, tixt, Add, 作者:by梦魇, txt
Menu, tixt, Add, 版本: %Version%, txt
Menu, tixt, Add, 脚本启动时间: %activateTime%, txt

Menu, tixt1, Add, %Function1%, txt
Menu, tixt1, Add, %Function2%, txt
Menu, tixt1, Add, %Function3%, txt
Menu, tixt1, Add, %Function4%, txt

Menu, tixt2, Add, %jcgly%, txt

Menu, Tray, Tip, % Autograph1
Menu, Tray, Add, 信息, :tixt
Menu, Tray, Add, 功能, :tixt1
Menu, Tray, Add, 查看是否以管理员身份运行, :tixt2
Menu, Tray, Add, 退出, exitc
Menu, Tray, NoStandard
return

exitc:
  ExitApp
Return
txt:
Return
;------------------------------------------------------------------
Label_AdminLaunch: ; 管理员启动
	iniread, Launch_Admin, %INI%, 基本设置, 管理员启动, 1
	if (!A_IsAdmin && Launch_Admin=1)
	{
	    try
	    {
	        if A_IsCompiled
	            Run *RunAs "%A_ScriptFullPath%" /restart
	        else
	            Run *RunAs "%A_AhkPath%" /restart "%A_ScriptFullPath%"
	    }catch{
	    	MsgBox, 1,, 以【管理员权限】启动失败！将以普通权限启动，管理员应用窗口将失效！
			IfMsgBox OK
			{
				if A_IsCompiled
	            	Run "%A_ScriptFullPath%" /restart
	       		else
	            	Run "%A_AhkPath%" /restart "%A_ScriptFullPath%"
			}
	    }
	    ExitApp
	}
;------------------------------------------------------------------
#j::
    Run calc.exe
return
#n::
    Run, notepads
return
^!1::
    ; Run, D:\应用程序\联想\联想浏览器\SLBrowser\SLBrowser.exe
    Run, C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe
return
^!2::
    Run, D:\Program Files\Genshin Impact\Genshin Impact Game\YuanShen.exe
    ToolTip 正在启动原神…………
    sleep 5000
    ToolTip
return

~XButton1 & ~XButton2::Reload
return

;------------------------------------------------------------------
;复制并清除格式ctrl+g
^g::
  ;复制选定文本到剪贴板
  Send, ^c
  ;清除剪贴板中的格式
  Clipboard := Clipboard
return

;清除格式并粘贴ctrl+shift+v
^+V::
  ;清除剪贴板中的格式
  Clipboard := Clipboard
  ;粘贴文本到目标应用
  SendInput, ^v
return
;------------------------------------------------------------------
; 左Shift强制切换到英文输入法，右Shift强制切换到中文输入法
#SingleInstance force
#UseHook
;#Include %A_ScriptDir%

; 英文模式
~LShift:: 
return
~LShift up::

	if (A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "LShift") {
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


	if ( A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "RShift" ) {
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