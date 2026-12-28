/*
AutoHotkey 版本: 1.1.33.02
操作系统:    10.0.19044
作者:        梦魇
脚本说明：   个人使用脚本

更新日志：
V1.0.4:
1.将设置界面功能集成在图标右键菜单。
2.增加右键菜单图标。

V1.0.5：
1.修改数据存储方式，改为ini。
2.以管理员权限启动。

V1.1.0：
1.增加设置界面。
2.可设置是否管理员启动以及自启动。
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
Version:="V1.1.0"
;功能
Function0:="全局"
Function1:="1.快捷启动：记事本(Win+N)、计算器(Win+J)、浏览器(Ctrl+Alt+1)、原神(Ctrl+Alt+2)"
Function2:="2.复制并清除格式(Ctrl+G)、清除格式并粘贴(Ctrl+Shift+V)"
Function3:="3.固定切换中英文(左Shift英文、右Shift中文)"
Function4:="设置"

Autograph1:="梦魇 " Version
jcgly:=A_IsAdmin ? " 管理员" : "非管理员"

IniRead, AdministratorData, 数据.ini, 设置, 管理员启动
if(AdministratorData = 1){
    Label_AdminLaunch()
}
ToolTip --------`n   启动`n--------`n%jcgly%

Menu Tray, Icon, img\梦.ico

Menu, tixt, Add, 作者:by梦魇, txt
Menu, tixt, Add, 版本: %Version%, txt
Menu, tixt, Add, 脚本启动时间: %activateTime%, txt

Menu, tixt1, Add, %Function0%, txt
Menu, tixt1, Add, %Function1%, Features1
Menu, tixt1, Add, %Function2%, Features2
Menu, tixt1, Add, %Function3%, Features3
Menu, tixt1, Add, %Function4%, Features4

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
Menu, tixt1, Icon, 5&, img\功能.ico

refresh()
MyMain()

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
    data := !GetData("数据.ini", "功能", "快捷启动")
    IniWrite, %data%, 数据.ini, 功能, 快捷启动
    refresh()
Return

Features2:
    data := !GetData("数据.ini", "功能", "无格式复制粘贴")
    IniWrite, %data%, 数据.ini, 功能, 无格式复制粘贴
    refresh()
Return

Features3:
    data := !GetData("数据.ini", "功能", "中英文切换")
    IniWrite, %data%, 数据.ini, 功能, 中英文切换
    refresh()
Return

Features4:
    Gui SetGui:New
    Gui Font, s9, Segoe UI
    Gui Add, CheckBox, x29 y12 w250 h23 vAdministratorData, 管理员权限启动
    Gui Add, CheckBox, x29 y48 w250 h23 vSelfStarting, 高优先级自启动(需要管理员权限)
    
    IniRead, AdministratorData, 数据.ini, 设置, 管理员启动
    IniRead, SelfStarting, 数据.ini, 设置, 自启动
    
    GuiControl,, AdministratorData, %AdministratorData%
    GuiControl,, SelfStarting, %SelfStarting%
    if(AdministratorData = 1){
        GuiControl, Enable, SelfStarting
    }Else{
        GuiControl, Disable, SelfStarting
    }
    
    Gui Add, Button, x8 y95 w80 h23 gok, 确认
    Gui Add, Button, x111 y95 w80 h23 guse, 应用
    Gui Add, Button, x215 y95 w80 h23 gCancel, 取消

    Gui Show, AutoSize, 设置
Return

ok:
    useset()
    WinClose 设置
Return

use:
    useset()
Return

Cancel:
    WinClose 设置
Return


;------------------------------------------------------------------
computer:
    Run calc.exe
return

Notepad:
    Run notepad.exe
return

Browser:
    Run, % GetData("数据.ini", "路径", "msedgeexe")
return

Genshin:
    Run, % GetData("数据.ini", "路径", "YuanShenexe")
    ToolTip 正在启动原神…………
    sleep 5000
    ToolTip
return

;------------------------------------------------------------------
;获取数据(文件路径, 类别, 键)
GetData(FilePath, Section, key){
    IniRead Outputvar, %FilePath%, %Section%, %key%
    return Outputvar
}

refresh(){
    Hotkey, #j, computer
    Hotkey, #n, Notepad
    Hotkey, ^!1, Browser
    Hotkey, ^!2, Genshin
    
    Hotkey, ^g, copy
    Hotkey, ^+v, affix
    
    if(GetData("数据.ini", "功能", "快捷启动") = 0){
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
    if(GetData("数据.ini", "功能", "无格式复制粘贴") = 0){
        Hotkey, ^g, off
        Hotkey, ^+v, off
        Menu, tixt1, NoIcon, 3&
    }
    Else{
        Hotkey, ^g, on
        Hotkey, ^+v, on
        Menu, tixt1, Icon, 3&, img\选中.ico
    }
    if(GetData("数据.ini", "功能", "中英文切换") = 0){
        Menu, tixt1, NoIcon, 4&
    }
    Else{
        Menu, tixt1, Icon, 4&, img\选中.ico
    }
}

; 管理员启动
Label_AdminLaunch(){
    if (!A_IsAdmin)
	{
	    try
	    {
            ;MsgBox 管理员启动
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
    Return
}

useset(){
    GuiControlGet AdministratorData
    GuiControlGet SelfStarting
    IniRead, SelfStarting0, 数据.ini, 设置, 自启动
    IniWrite, %AdministratorData%, 数据.ini, 设置, 管理员启动
    IniWrite, %SelfStarting%, 数据.ini, 设置, 自启动
    if(AdministratorData = 1){
        Label_AdminLaunch()
        GuiControl, Enable, SelfStarting
    }Else{
        GuiControl, Disable, SelfStarting
    }
    if(SelfStarting0 != SelfStarting){
        if(SelfStarting = 1){
	        Run *RunAs File\导入xml.bat /restart
        }Else{
            Run *RunAs File\删除计划任务.bat /restart
        }
    }
    
}

MyMain(){
    if(!FileExist("File\启动梦魇.xml")){
    txt = <?xml version="1.0" encoding="UTF-16"?>`n<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">`n  <RegistrationInfo>`n    <Date>2002-10-29T03:04:05.0000000</Date>`n    <Author>哦耶\a1880</Author>`n    <URI>\启动梦魇</URI>`n  </RegistrationInfo>`n  <Triggers>`n    <LogonTrigger>`n      <Enabled>true</Enabled>`n    </LogonTrigger>`n  </Triggers>`n  <Principals>`n    <Principal id="Author">`n      <RunLevel>LeastPrivilege</RunLevel>`n      <UserId>a1880</UserId>`n      <LogonType>InteractiveToken</LogonType>`n    </Principal>`n  </Principals>`n  <Settings>`n    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>`n    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>`n    <StopIfGoingOnBatteries>true</StopIfGoingOnBatteries>`n    <AllowHardTerminate>true</AllowHardTerminate>`n    <StartWhenAvailable>false</StartWhenAvailable>`n    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>`n    <IdleSettings>`n      <StopOnIdleEnd>true</StopOnIdleEnd>`n      <RestartOnIdle>false</RestartOnIdle>`n    </IdleSettings>`n    <AllowStartOnDemand>true</AllowStartOnDemand>`n    <Enabled>true</Enabled>`n    <Hidden>false</Hidden>`n    <RunOnlyIfIdle>false</RunOnlyIfIdle>`n    <WakeToRun>false</WakeToRun>`n    <ExecutionTimeLimit>PT0S</ExecutionTimeLimit>`n    <Priority>7</Priority>`n  </Settings>`n  <Actions Context="Author">`n    <Exec>`n      <Command> %A_ScriptDir%\梦魇.exe</Command>`n    </Exec>`n  </Actions>`n</Task>
        FileCreateDir, File
        FileAppend %txt%, File\启动梦魇.xml, UTF-16
    }
    if(!FileExist("File\导入xml.bat")){
    txt = schtasks /create /xml %A_ScriptDir%\File\启动梦魇.xml /tn "StartMengyan" /f
        FileAppend %txt%, File\导入xml.bat
    }
    if(!FileExist("File\删除计划任务.bat")){
    txt = schtasks /delete /tn "StartMengyan" /f
        FileAppend %txt%, File\删除计划任务.bat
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
	if (A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "LShift" && GetData("数据.ini", "功能", "中英文切换") = 1) {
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
	if ( A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "RShift" && GetData("数据.ini", "功能", "中英文切换") = 1) {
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