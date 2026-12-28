; 版本源互相独立。仅打开经过确认、属于固定站点的地址，不执行下载的文件。
class ReleaseCheck {
    static Jobs := []
    static Interactive := false
    static Api := "https://api.github.com/repos/qzymeng/AHK-mengyan/releases/latest"
    static Page := "https://github.com/qzymeng/AHK-mengyan/releases/tag/"
    static Host := "https://mengyan.qzym.top"
    static Credential := "Mengyan-GitHub-qzymeng-AHK-mengyan"

    static Schedule() {
        global cfg
        if !A_IsCompiled || !cfg.CheckUpdates
            return
        this.Start()
        SetTimer(ScheduledCheck,86400000)
    }

    static Start(manual := false) {
        global cfg, configPath
        if this.Jobs.Length {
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
            Notify(cfg.ServerUpdates ? "正在同时检查 GitHub 和梦魇服务器…" : "正在检查 GitHub 发行版…")
        this.Jobs := this.BeginRequests(cfg.ServerUpdates)
        try IniWrite(A_NowUTC,state,"Updates","LastAttempt")
        SetTimer(PollRelease,300)
    }

    static BeginRequests(serverEnabled) {
        jobs := []
        for source in (serverEnabled ? ["GitHub","梦魇服务器"] : ["GitHub"]) {
            job := {source:source,request:0,started:A_TickCount,release:0,error:""}
            try job.request := this.SendRequest(source)
            catch
                job.error := "无法建立连接"
            jobs.Push(job)
        }
        return jobs
    }

    static SendRequest(source) {
        github := source = "GitHub"
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("GET",github ? this.Api : this.Host "/update.json",true)
        req.SetTimeouts(4000,4000,5000,8000)
        req.Option[6] := false  ; 禁止重定向，认证仅发送至固定 GitHub API。
        req.SetRequestHeader("User-Agent","Mengyan-Update-Check")
        req.SetRequestHeader("Accept",github ? "application/vnd.github+json" : "application/json")
        if github {
            token := this.GitHubToken()
            if token != ""
                req.SetRequestHeader("Authorization","Bearer " token)
        }
        req.Send()
        return req
    }

    ; 只读取用户专为本仓库创建的 Windows 普通凭据，未配置时保留匿名查询。
    static GitHubToken() {
        if !DllCall("Advapi32\CredReadW","str",this.Credential,"uint",1,"uint",0,"ptr*",&cred:=0)
            return ""
        try {
            size := NumGet(cred,16+2*A_PtrSize,"uint")
            blob := NumGet(cred,16+3*A_PtrSize,"ptr")
            if !blob || !size || Mod(size,2)
                return ""
            value := Trim(StrGet(blob,size//2,"UTF-16"))
            return RegExMatch(value,"^[A-Za-z0-9_]+$") ? value : ""
        } finally {
            DllCall("Advapi32\CredFree","ptr",cred)
        }
    }

    static Poll() {
        global cfg
        if !this.Jobs.Length
            return
        if !cfg.ServerUpdates
            this.DropServer()
        if !this.Collect(this.Jobs)
            return
        SetTimer(PollRelease,0)
        jobs := this.Jobs
        this.Jobs := []
        if this.Interactive || cfg.CheckUpdates
            this.Finish(jobs,this.Interactive)
    }

    static DropServer() {
        if this.Jobs.Length > 1 {
            job := this.Jobs.Pop()
            if job.request
                try job.request.Abort()
        }
    }

    ; 先发出所有异步请求，再轮询。某一源失败时保留其他源的结果。
    static Collect(jobs) {
        pending := false
        for job in jobs {
            req := job.request
            if !req
                continue
            try {
                if A_TickCount-job.started > 24000 {
                    try req.Abort()
                    job.error := "检查超时"
                } else if !req.WaitForResponse(0) {
                    pending := true
                    continue
                } else if req.Status != 200 {
                    job.error := this.HttpError(job.source,req.Status)
                } else {
                    job.release := this.Parse(job.source,req.ResponseText)
                    if !job.release
                        job.error := "发行信息格式无效"
                }
            } catch {
                job.error := "网络异常，请检查网络或代理"
            }
            job.request := 0
        }
        return !pending
    }

    static HttpError(source,status) {
        if source="GitHub" {
            if status=404
                return "没有可访问的正式版，请检查发布状态和私有仓库凭据"
            if status=401 || status=403
                return "请检查令牌有效期、仓库读取权限和 API 限额（HTTP " status "）"
        }
        return "HTTP " status
    }

    static ReadTag(json) {
        if RegExMatch(json,'"tag_name"\s*:\s*"([vV]?\d{1,5}\.\d{1,5}\.\d{1,5})"',&m)
            return m[1]
        return ""
    }
    static Newer(tag,version) => VerCompare(LTrim(tag,"vV"),LTrim(version,"vV")) > 0

    static Parse(source,json) {
        if source = "GitHub" {
            tag := this.ReadTag(json)
            if !tag || RegExMatch(json,'"(draft|prerelease)"\s*:\s*true')
                return 0
            return {version:LTrim(tag,"vV"),url:this.Page tag,source:source}
        }
        ; 私服清单严格使用 Build.ps1 的三个字段，下载链接须与版本完全匹配。
        if !RegExMatch(json,'^\s*\{\s*"version"\s*:\s*"(\d{1,5}\.\d{1,5}\.\d{1,5})"\s*,'
            . '\s*"downloadUrl"\s*:\s*"([^"]+)"\s*,\s*"sha256"\s*:\s*"[0-9a-fA-F]{64}"\s*\}\s*$',&m)
            return 0
        url := this.Host "/download/Mengyan-Setup-" m[1] "-x64.exe"
        return m[2] == url ? {version:m[1],url:url,source:source} : 0
    }

    static Best(jobs) {
        best := 0
        for job in jobs {
            item := job.release
            if item && (!best || this.Newer(item.version,best.version))
                best := item
        }
        return best
    }

    static Finish(jobs,manual) {
        global AppVersion
        best := this.Best(jobs)
        details := ""
        for job in jobs
            details .= "`n" job.source "　" (job.release ? "V" job.release.version : job.error)
        if best && this.Newer(best.version,AppVersion) {
            action := best.source="GitHub" ? "打开 GitHub 发布页？" : "通过浏览器从梦魇服务器下载安装包？"
            if MsgBox("发现梦魇 V" best.version "（当前 " AppVersion "）`n" details "`n`n" action,
                "梦魇 · 有新版本","YesNo Iconi") = "Yes"
                Run(best.url)
        } else if manual {
            message := best ? "可用来源中没有高于 " AppVersion " 的正式版。" : "本次未能确认最新版本。"
            MsgBox(message "`n" details,"梦魇 · 检查更新","Iconi")
        }
    }
}

ToggleServerUpdates(*) {
    s := Draft()
    s.ServerUpdates := !s.ServerUpdates
    if !CommitSettings(s)
        return
    if !s.ServerUpdates
        ReleaseCheck.DropServer()
    Notify(s.ServerUpdates ? "已启用双源检查，下次检查时生效。" : "已切换为仅检查 GitHub。")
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
