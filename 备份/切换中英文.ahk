/*
AutoHotkey 版本: 1.1.33.02
操作系统:    10.0.19044
作者:        梦魇
脚本说明：
*/
#NoEnv  ;不检查空变量是否为环境变量(推荐所有新脚本使用)
#IfWinActive  ;指定程序使用

;脚本版本
Version:="V1.0.0"
;功能
Function1:=""
Function2:=""

FileEncoding UTF-16
Autograph1:="图标名称"  Version

Menu, tixt, Add, 作者:by梦魇, txt
Menu, tixt, Add, 版本: %Version%, txt

Menu, tixt1, Add, %Function1%, txt
Menu, tixt1, Add, %Function2%, txt

Menu, Tray, Tip, % Autograph1
Menu, Tray, Add, 信息, :tixt
Menu, Tray, Add, 功能, :tixt1
Menu, Tray, Add, 退出, exitc
Menu, Tray, NoStandard

return

exitc:
  ExitApp
Return
txt:
Return
;----------------------------------------------------------------------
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
;----------------------------------------------------------------------
~LShift::
Loop
{
	sleep, 20
	state:=GetKeyState("LShift","P")
	if(state=0)
	{
		break
	}
	if(A_TimeSinceThisHotkey>400)
	{
		break
	}
}
if(state=0) ;短按
{
	if (A_PriorHotkey != "LShift" or A_TimeSincePriorHotkey > 400)
	{
		count:=1
		
		;单击
		Sleep 50
		SwitchIME("英")
	}
}
else ;长按
{
	;----长按代码段-----
	
	;------------------
	
	KeyWait, LShift ;这句不能删
}
return

~RShift::
Loop
{
	sleep, 20
	state:=GetKeyState("RShift","P")
	if(state=0)
	{
		break
	}
	if(A_TimeSinceThisHotkey>400)
	{
		break
	}
}
if(state=0) ;短按
{
	if (A_PriorHotkey != "RShift" or A_TimeSincePriorHotkey > 400)
	{
		count:=1
		
		;单击
		Sleep 50
		SwitchIME("中")
		
	}
}
else ;长按
{
	;----长按代码段-----
	
	;------------------
	
	KeyWait, RShift ;这句不能删
}
return

SwitchIME(dwLayout){
	if (dwLayout == "中") {
		dwLayout = 00000804
	}
	if (dwLayout == "英") {
		dwLayout = 0x04090409
	}
	HKL:=DllCall("LoadKeyboardLayout", Str, dwLayout, UInt, 1)
	ControlGetFocus,ctl,A
	SendMessage,0x50,0,HKL,%ctl%,A
}