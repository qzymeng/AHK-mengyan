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

V1.1.1：
1.优化代码。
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
Version:="V1.1.1"
;功能
Function0:="全局"
Function1:="1.快捷启动：记事本(Win+N)、计算器(Win+J)、浏览器(Ctrl+Alt+1)、原神(Ctrl+Alt+2)"
Function2:="2.复制并清除格式(Ctrl+G)、清除格式并粘贴(Ctrl+Shift+V)"
Function3:="3.固定切换中英文(左Shift英文、右Shift中文)"
Function4:="设置"

Autograph1:="梦魇 " Version
jcgly:=A_IsAdmin ? " 管理员" : "非管理员"
Global SelfStartUrl := "C:\Users\" A_UserName "\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup"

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
    Gui Add, CheckBox, x29 y48 w60 h23 vSelfStarting, 自启动
    Gui Add, DropDownList, x90 y48 w180 vSelfStartMode gMode, 普通(不推荐)||高优先级(需要管理员权限)
    
    Gui Add, Button, x8 y95 w80 h23 gok, 确认
    Gui Add, Button, x111 y95 w80 h23 guse, 应用
    Gui Add, Button, x215 y95 w80 h23 gCancel, 取消
    
    AdministratorData := GetData("数据.ini", "设置", "管理员启动", 1)
    SelfStart := GetData("数据.ini", "设置", "自启动")
    
    GuiControl,, AdministratorData, %AdministratorData%
    if(SelfStart = 0){
        GuiControl,, SelfStarting, 0
    }Else if(SelfStart = 1){
        GuiControl,, SelfStarting, 1
        GuiControl,, SelfStartMode, |普通(不推荐)||高优先级(需要管理员权限)
    }Else if(SelfStart = 2){
        GuiControl,, SelfStarting, 1
        GuiControl,, SelfStartMode, |普通(不推荐)|高优先级(需要管理员权限)||
        if(AdministratorData = 0){
            GuiControl, Disable, SelfStarting
            GuiControl, Disable, SelfStartMode
        }
    }

    Gui Show, AutoSize, 设置
Return

Mode:
    GuiControlGet AdministratorData
    GuiControlGet SelfStartMode
    if(AdministratorData = 0 && SelfStartMode = "高优先级(需要管理员权限)"){
        GuiControl, Disable, SelfStarting
    }
    if(AdministratorData = 0 && SelfStartMode = "普通(不推荐)"){
        GuiControl, Enable, SelfStarting
    }
Return

ok:
    RefreshSettings()
    WinClose 设置
Return

use:
    RefreshSettings()
Return

Cancel:
    WinClose 设置
Return
;------------------------------------------------------------------

;获取数据(文件路径, 类别, 键, 默认值)
GetData(FilePath, Section, key, DefaultValue:=0){
    IniRead Outputvar, %FilePath%, %Section%, %key%
    if(Outputvar = "ERROR"){
        IniWrite, %DefaultValue%, %FilePath%, %Section%, %key%
        Outputvar = %DefaultValue%
    }
    return Outputvar
}

refresh(){
    if(GetData("数据.ini", "功能", "快捷启动") = 0){
        Menu, tixt1, NoIcon, 2&
    }
    Else{
        Menu, tixt1, Icon, 2&, img\选中.ico
    }
    if(GetData("数据.ini", "功能", "无格式复制粘贴") = 0){
        Menu, tixt1, NoIcon, 3&
    }
    Else{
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

;刷新设置
RefreshSettings(){
    GuiControlGet AdministratorData
    GuiControlGet SelfStarting
    GuiControlGet SelfStartMode
    IniRead, SelfStart, 数据.ini, 设置, 自启动
    IniWrite, %AdministratorData%, 数据.ini, 设置, 管理员启动
    if(SelfStarting = 0){
        IniWrite, 0, 数据.ini, 设置, 自启动
    }Else if(SelfStartMode = "普通(不推荐)"){
        IniWrite, 1, 数据.ini, 设置, 自启动
    }Else{
        IniWrite, 2, 数据.ini, 设置, 自启动
    }
    IniRead, SelfStarting, 数据.ini, 设置, 自启动
    if(SelfStart != SelfStarting){
        if(SelfStarting = 1){
            TurnOffSelfStart("StartMengyan")
            FileCreateShortcut, %A_ScriptFullPath%, %SelfStartUrl%\%A_ScriptName%.lnk
        }Else if(SelfStarting = 2){
            FileDelete %SelfStartUrl%\%A_ScriptName%.lnk
	        EnableSelfStart("StartMengyan")
        }Else{
            TurnOffSelfStart("StartMengyan")
            FileDelete %SelfStartUrl%\%A_ScriptName%.lnk
        }
    }
    
    if(AdministratorData = 1){
        Label_AdminLaunch()
        GuiControl, Enable, SelfStarting
        GuiControl, Enable, SelfStartMode
    }Else if(GetData("数据.ini", "设置", "自启动") = 2){
        GuiControl, Disable, SelfStarting
        GuiControl, Disable, SelfStartMode
    }Else{
        GuiControl, Disable, SelfStartMode
    }
}

EnableSelfStart(Name){
    txt = <?xml version="1.0" encoding="UTF-16"?>`n<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">`n  <RegistrationInfo>`n    <Date>2002-10-29T03:04:05.0000000</Date>`n    <Author>梦魇</Author>`n    <Description>梦魇自启动</Description>`n    </RegistrationInfo>`n  <Triggers>`n    <LogonTrigger>`n      <Enabled>true</Enabled>`n    </LogonTrigger>`n  </Triggers>`n  <Principals>`n    <Principal id="Author">`n      <RunLevel>LeastPrivilege</RunLevel>`n      <UserId>%A_UserName%</UserId>`n      <LogonType>InteractiveToken</LogonType>`n    </Principal>`n  </Principals>`n  <Settings>`n    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>`n    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>`n    <StopIfGoingOnBatteries>true</StopIfGoingOnBatteries>`n    <AllowHardTerminate>true</AllowHardTerminate>`n    <StartWhenAvailable>false</StartWhenAvailable>`n    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>`n    <IdleSettings>`n      <StopOnIdleEnd>true</StopOnIdleEnd>`n      <RestartOnIdle>false</RestartOnIdle>`n    </IdleSettings>`n    <AllowStartOnDemand>true</AllowStartOnDemand>`n    <Enabled>true</Enabled>`n    <Hidden>false</Hidden>`n    <RunOnlyIfIdle>false</RunOnlyIfIdle>`n    <WakeToRun>false</WakeToRun>`n    <ExecutionTimeLimit>PT0S</ExecutionTimeLimit>`n    <Priority>7</Priority>`n  </Settings>`n  <Actions Context="Author">`n    <Exec>`n      <Command>"%A_ScriptFullPath%"</Command>`n    </Exec>`n  </Actions>`n</Task>
    txt1 = schtasks /create /xml "%A_ScriptDir%\TemporaryFile\xml.xml" /tn "%Name%" /f
    FileCreateDir, TemporaryFile
    FileDelete TemporaryFile\*
    FileAppend %txt%, TemporaryFile\xml.xml, UTF-16
    FileAppend %txt1%, TemporaryFile\导入xml.bat, cp54936
    Sleep 500
    Run *RunAs TemporaryFile\导入xml.bat /restart
    Sleep 500
    FileRemoveDir, TemporaryFile, 1
}

TurnOffSelfStart(Name){
    txt = schtasks /delete /tn "%Name%" /f
    FileCreateDir, TemporaryFile
    FileDelete TemporaryFile\*
    FileAppend %txt%, TemporaryFile\删除计划任务.bat, cp54936
    Sleep 500
    Run *RunAs TemporaryFile\删除计划任务.bat /restart
    Sleep 500
    FileRemoveDir, TemporaryFile, 1
}
;------------------------------------------------------------------
~XButton1 & ~XButton2::Reload
;------------------------------------------------------------------
#IF GetData("数据.ini", "功能", "快捷启动")
#j::
    Run calc.exe
return

#n::
    Run notepad.exe
return

^!1::
    Run, % GetData("数据.ini", "路径", "msedgeexe")
return

^!2::
    Run, % GetData("数据.ini", "路径", "YuanShenexe")
    ToolTip 正在启动原神…………
    sleep 5000
    ToolTip
return
#IF

;------------------------------------------------------------------
#IF GetData("数据.ini", "功能", "无格式复制粘贴")
;复制并清除格式ctrl+g
^g::
  ;复制选定文本到剪贴板
  Send, ^c
  ;清除剪贴板中的格式
  Clipboard := Clipboard
return

;清除格式并粘贴ctrl+shift+v
^+v::
  ;清除剪贴板中的格式
  Clipboard := Clipboard
  ;粘贴文本到目标应用
  SendInput, ^v
return
#IF
;------------------------------------------------------------------
#IF GetData("数据.ini", "功能", "中英文切换")
; 左Shift强制切换到英文输入法，右Shift强制切换到中文输入法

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
	if ( A_TimeSincePriorHotkey < timeInterval && A_Priorkey = "RShift") {
		if ( GetKeyState("CapsLock", "T") ) {
			SetCapsLockState,Off
		}
		
		sleep 50
		
		IME_SET(1)
		
		;send ^ ;这里发送下 ctrl，因为我设置了搜狗的切换为该键，利用搜狗再做一次切换，解决一些软件下无法切换到中文
	}

return
#IF

#include 强制切换中英文\IME.ahk
#include 强制切换中英文\replace_punctuation.ahk