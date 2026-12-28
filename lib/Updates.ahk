; 只读取发行版信息，不执行远程内容。下载入口始终指向固定仓库。
class ReleaseCheck {
    static Request := 0
    static Interactive := false
    static Api := "https://api.github.com/repos/qzymeng/AHK-mengyan/releases/latest"
    static Page := "https://github.com/qzymeng/AHK-mengyan/releases/tag/"

    static Schedule() {
        global cfg
        if !A_IsCompiled || !cfg.CheckUpdates
            return
        this.Start()
        SetTimer(ScheduledCheck,86400000)
    }

    static Start(manual := false) {
        global cfg, configPath
        if this.Request {
            this.Interactive := this.Interactive || manual
            return
        }
        SplitPath(configPath,,&dir)
        state := dir "\updates.ini"
        if !manual {
            if !cfg.CheckUpdates
                return
            last := IniRead(state,"Updates","LastAttempt","")
            if IsTime(last) && DateDiff(A_NowUTC,last,"Hours") >= 0 && DateDiff(A_NowUTC,last,"Hours") < 24
                return
        }
        this.Interactive := manual
        if manual
            Notify("正在检查 GitHub 发行版…")
        try {
            req := ComObject("WinHttp.WinHttpRequest.5.1")
            req.Open("GET",this.Api,true)
            req.SetTimeouts(4000,4000,5000,8000)
            req.Option[6] := false
            req.SetRequestHeader("User-Agent","Mengyan-Update-Check")
            req.SetRequestHeader("Accept","application/vnd.github+json")
            req.Send()
            this.Request := req
            this.Started := A_TickCount
            try IniWrite(A_NowUTC,state,"Updates","LastAttempt")
            SetTimer(PollRelease,300)
        } catch {
            this.Finish("连接 GitHub 失败，请检查网络或代理。")
        }
    }

    static Poll() {
        req := this.Request
        if !req
            return
        try {
            if A_TickCount-this.Started > 24000 {
                req.Abort()
                this.Finish("检查超时，请稍后重试。")
                return
            }
            if !req.WaitForResponse(0)
                return
            if req.Status = 404
                this.Finish("未找到可公开访问的正式发行版。请确认仓库可见性及 Releases 发布状态。")
            else if req.Status != 200
                this.Finish("检查失败，GitHub 返回 HTTP " req.Status "。")
            else {
                tag := this.ReadTag(req.ResponseText)
                this.Finish(tag ? "" : "未识别到正式版本号，请检查发布标签。",tag)
            }
        } catch {
            this.Finish("无法获取发行信息，请检查网络或代理。")
        }
    }

    static ReadTag(json) {
        if RegExMatch(json,'"tag_name"\s*:\s*"([vV]?\d{1,5}\.\d{1,5}\.\d{1,5})"',&m)
            return m[1]
        return ""
    }
    static Newer(tag,version) => VerCompare(LTrim(tag,"vV"),LTrim(version,"vV")) > 0

    static Finish(message,tag := "") {
        global AppVersion,cfg
        SetTimer(PollRelease,0)
        this.Request := 0
        if !this.Interactive && !cfg.CheckUpdates
            return
        if tag && this.Newer(tag,AppVersion) {
            if MsgBox("发现梦魇 V" LTrim(tag,"vV") "，当前版本为 " AppVersion "。`n`n打开 GitHub 发布页下载安装包？",
                "梦魇 · 有新版本","YesNo Iconi") = "Yes"
                Run(this.Page tag)
        } else if this.Interactive {
            if !message
                message := "当前版本 " AppVersion " 已是最新版本。"
            MsgBox(message,"梦魇 · 检查更新","Iconi")
        }
    }
}

PollRelease() => ReleaseCheck.Poll()
ScheduledCheck() => ReleaseCheck.Schedule()
CheckNow(*) => ReleaseCheck.Start(true)
ToggleUpdates(*) {
    s := Draft()
    s.CheckUpdates := !s.CheckUpdates
    if CommitSettings(s) {
        SetTimer(ScheduledCheck,0)
        if s.CheckUpdates
            SetTimer(ScheduledCheck,-1500)
    }
}
