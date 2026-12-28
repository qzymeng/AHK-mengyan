# 梦魇 V2.0.3

作者 **轻舟逸梦**　·　博客 [qzym.top](https://qzym.top)

Windows 桌面快捷键工具，使用 AutoHotkey v2。设置窗口采用浅色侧栏和 Windows 11 风格控件。托盘可快速控制五组功能。

## 安装与升级

在 Windows 10 或 11 x64 上运行 `Mengyan-Setup-2.0.3-x64.exe`。安装包内含运行时，无需另外安装 AutoHotkey。可以选择当前用户或所有用户，按需创建桌面快捷方式。

再次运行安装包时，安装向导按原应用 ID 识别已有安装，沿用上次安装范围和路径。更高版本会升级，同版本可修复，低版本会被拦截。安装包不会写入或删除 `%APPDATA%\Mengyan` 中的设置。

从 V2.0.3 安装包开始，升级或修复前请保存正在编辑的内容。点击「安装」后，向导会自动退出目标目录中运行的梦魇，等待退出后再替换文件。仅检查更新、打开向导或被拦截降级时，程序会继续运行。如果因权限等原因无法自动退出，请右键托盘图标选择「退出梦魇」后重试。安装完成后可以勾选「启动梦魇」。

如果只检测到旧版登录任务，向导会提示旧程序位置。建议先退出旧版，再安装新版，在 **常规设置 → 登录时启动** 选择需要的模式，按提示接管旧任务。卸载前请在常规设置关闭登录自启动。

## 检查更新

安装版在启动约 6 秒后检查更新，自动查询间隔至少 24 小时。可在托盘取消勾选“安装版自动检查更新”。源码版和安装版都能通过“检查更新”立即查询。自动查询失败时不会弹窗，手动查询会列出各个来源的结果。只有可用版本高于本机时才会提示升级，确认后打开浏览器，不会静默运行下载的文件。

### 私有 GitHub 仓库

仓库可保持私有。V2.0.0 只会匿名查询，首次切换到 V2.0.1 或更高版本时需手动安装一次。之后每台使用私有仓库检查更新的电脑分别配置一次凭据。

1. 在 [GitHub 创建细粒度个人访问令牌](https://github.com/settings/personal-access-tokens/new)。选择资源所有者 `qzymeng`，设置有效期，选择 **Only select repositories → AHK-mengyan**。仓库权限 **Contents** 选 **Read-only**，保留 GitHub 自动附加的只读元数据权限。参见 [GitHub 的令牌说明](https://docs.github.com/zh/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens) 和 [查询最新正式版的权限要求](https://docs.github.com/en/rest/releases/releases#get-the-latest-release)。
2. 打开 **控制面板 → 凭据管理器 → Windows 凭据 → 添加普通凭据**。网络地址填 `Mengyan-GitHub-qzymeng-AHK-mengyan`，用户名填 GitHub 用户名，密码填刚生成的令牌。
3. 在梦魇的托盘或常规设置中点击“检查更新”。程序只读取上述专用凭据，只将其用于固定的 GitHub API 地址，禁用重定向。没有此凭据时会匿名查询。请勿把令牌放进源码、配置、发布附件或聊天。到期后在凭据管理器更新即可。
4. 私有发行版下载需要在浏览器中登录有权访问该仓库的 GitHub 账号。遇到 404 时，先核对凭据名称、令牌是否获准访问该仓库，以及是否已有正式发行版。单独登录浏览器不会为桌面程序授权。

### 预留服务器

默认只访问 GitHub，**同时检查 mengyan.qzym.top** 初始关闭。服务器准备好之前无须改动 DNS 或服务器，也不需要上传 `update.json`。

以后为 `mengyan.qzym.top` 配置 HTTPS，在站点的 `/download/` 目录先上传安装包，再把同次构建的 `dist/update.json` 原样放到站点根目录，确保两个地址直接返回文件且不重定向。清单由构建脚本按固定顺序生成，包含 `version`、`downloadUrl` 和 `sha256`。V2.0.3 示例路径如下。

- `https://mengyan.qzym.top/update.json`
- `https://mengyan.qzym.top/download/Mengyan-Setup-2.0.3-x64.exe`

勾选托盘里的“同时检查 mengyan.qzym.top”，再点“检查更新”验证。以后每次检查都会并行访问两个来源，忽略失败来源，取较高的正式版本，同版本优先 GitHub。两边都失败时不判定为最新版。服务器下载路径必须匹配固定域名、版本和文件名。清单中的 SHA-256 供手动校验，程序只打开浏览器，不会校验浏览器下载到磁盘的文件。

## 从源码启动

1. 安装 [AutoHotkey v2](https://www.autohotkey.com/)，退出正在运行的旧版梦魇。
2. 双击 [梦魇.ahk](./梦魇.ahk)。请将入口、`lib` 与 `assets` 保存在同一目录。使用 `--tray` 参数可仅启动托盘。
3. 关闭设置窗口后程序仍在运行。双击托盘图标重新打开，右键可切换功能、重新加载或退出。已取消原鼠标侧键重载操作。

首次运行时，如果入口旁有旧版 `数据.ini`，程序会读取其中的路径、功能开关、管理员和自启动偏好。旧配置不会被写回。如未提供旧配置，默认使用普通权限并关闭自启动。

V2 配置保存在 `%APPDATA%\Mengyan\settings.ini`。同一用户的各份 V2 程序共用此配置。通过 **常规设置 → 配置目录** 可以访问它。设置修改即时保存，启动项编辑窗口需点击“保存”，管理员权限在下次启动时生效。

## 快捷键

点击蓝色键位，再按新的组合键或 F1–F24。录制等待 10 秒，按 Esc 可取消。键位冲突检查覆盖本程序内已启用的动作，Windows 保留快捷键和其他软件占用的组合仍可能无法使用。

| 页面 | 默认按键 | 功能 |
| --- | --- | --- |
| 快捷启动 | Win + N、Win + J | 记事本、计算器 |
| 快捷启动 | Ctrl + Alt + 1、Ctrl + Alt + 2 | Edge、原神 |
| 纯文本复制粘贴 | Ctrl + G、Ctrl + Shift + V | 复制为纯文本、粘贴为纯文本 |
| 中英文切换 | 左 Shift、右 Shift | 单独轻按切到英文、中文 |
| 中英文切换 | Ctrl + Alt + Space | 开关中英文切换功能，关闭时仍保留此键 |
| 标点输入 | Alt + Shift + 下表按键 | 输入中文标点，成对符号自动将光标移到中间 |

- **快捷启动**可添加、编辑或移除程序、文件和文件夹。支持 15 个常用工具预设、浏览路径、独立开关和整组开关。无效路径会标红。删除启动项不会删除目标文件。
- **纯文本复制粘贴**会覆盖剪贴板格式。复制超时会尝试恢复旧内容。此页和中英文切换页都可以恢复默认键位。
- **中英文切换**操作当前焦点窗口的输入法。轻按 Shift 需在 500 毫秒内松开，切换时关闭大写锁定。实际效果受输入法和目标窗口影响。
- **中文标点**可以组合 Win、Ctrl、Alt、Shift，自定义统一前缀，至少选一项。**连续标点替换**单独开关，输入法开启时连续键入 `,,`、`..`、`\\`、`;;` 分别输出一个对应的半角符号。检测到搜狗组词窗口时暂停替换。

| 前缀后的按键 | `9` | `,` | `'` | `[` | `1` | `;` | `/` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 输出 | （） | 《》 | “” | 【】 | ！ | ： | ？ |

## 登录自启动

V2.0.2 修复了选择高优先级时出现的 `0x8007052E` 错误。此模式使用当前用户的交互式登录会话，无需输入或保存 Windows 密码。升级后重新选择「高优先级 · 计划任务」，如果已经选中则点击「重新应用」。

在“常规设置”选择关闭、普通启动文件夹或高优先级计划任务。普通模式使用 `梦魇.lnk`，计划任务名为 `StartMengyan`。高优先级和管理员权限分别控制。脚本模式显式调用当前 v2 解释器，兼容带空格的路径。

首次导入只保留偏好，不操作 Windows 启动项。若页面显示不一致，可点击“重新应用”。识别到旧版梦魇任务时会询问是否接管。切换前请核对原路径，取消会保留原任务。移动目录或删除程序前，建议先关闭登录自启动。

## 构建和发布

在 Windows 上安装 PowerShell 7、AutoHotkey v2 x64 和 Ahk2Exe。在仓库根目录运行以下命令。

```powershell
pwsh -File .\tools\Build.ps1 -Bootstrap
```

首次构建会按需下载已固定版本并校验的 [Inno Setup 6](https://jrsoftware.org/inno-setup/downloads) 便携编译器和[简体中文语言文件](https://github.com/jrsoftware/issrc/blob/is-6_7_4/Files/Languages/Unofficial/ChineseSimplified.isl)，缓存于 `.test`。可用 `-Proxy` 指定代理，或用 `-AhkDir` 和 `-Iscc` 指定现有工具位置。依赖就绪后无需联网，执行 `pwsh -File .\tools\Build.ps1` 即可。安装包与 SHA-256 校验文件输出到 `dist`，默认未签名。

### 发布到 GitHub Releases

1. 本次可直接发布 V2.0.3。下次发布先将 `lib/Settings.ahk` 中的 `AppVersion` 提高到例如 `V2.0.4`，重新构建并提交代码。请保持 `tools/Mengyan.iss` 中的 AppId 不变。检查 `git status` 和 `git log -1`，确认提交后执行 `git push origin main`。构建产物位于被 Git 忽略的 `dist` 目录。
2. 打开 [新建发行版](https://github.com/qzymeng/AHK-mengyan/releases/new)，选择新标签 `v2.0.3`，目标分支选刚推送的 `main`。标题可填“梦魇 V2.0.3”，填写变更说明。标签须为三段数字，可带 `v` 或 `V` 前缀。
3. 附加 `dist/Mengyan-Setup-2.0.3-x64.exe` 和对应的 `.exe.sha256`。不要勾选预发行版，设为最新发行版，点击 **Publish release**。不要只保存草稿。参见 [GitHub 发布流程](https://docs.github.com/zh/repositories/releasing-projects-on-github/managing-releases-in-a-repository)。
4. 在已配置凭据的电脑点击“检查更新”。若本机是 V2.0.3 且 GitHub 也为 V2.0.3，显示同版即验证成功。发布 V2.0.4 后，V2.0.3 才会收到升级提示。仅推送提交、标签或上传源码 ZIP 不足以生成正式发行版。

使用项目内的便携编译器构建后，可执行 `pwsh -File .\tools\Test-Installer.ps1`。测试使用随机应用 ID 和独立临时目录，创建当前用户的临时卸载记录，验证首次安装、独立程序自检、同版修复、模拟跨版本升级、阻止降级及卸载。升级测试会运行两份独立的 AutoHotkey 常驻测试程序，检查目标程序正常退出，另一目录的同名程序保持运行。

## 项目结构与验证

| 路径 | 职责 |
| --- | --- |
| `梦魇.ahk` | v2 主入口和启动流程 |
| `lib/Settings.ahk`、`lib/Shortcuts.ahk` | 配置迁移、持久化、快捷键注册、剪贴板、IME 与标点 |
| `lib/Controls.ahk`、`lib/Window.ahk`、`lib/Editor.ahk` | 控件、设置页、编辑器和按键录制 |
| `lib/Startup.ahk`、`lib/Tray.ahk` | 登录启动、权限管理和托盘菜单 |
| `lib/Updates.ahk`、`tools/Mengyan.iss` | 后台版本检测及中文安装向导 |
| `assets/`、`tools/Icons.ps1` | 原版 `梦.ico` 与托盘菜单图标。脚本只生成菜单图标，运行程序不需要 PowerShell |
| `tools/Test-Startup.ahk` | 用 AutoHotkey v2 单独运行。真实注册、更新、读回并删除一条禁用的随机命名测试任务，不修改现有登录任务。 |
| `SmokeTest.ahk` | 在完整仓库内运行的隔离测试。临时配置和隐藏窗口渲染结果写入 `.test/` |

[AutoHotkey v2 中文文档](https://wyagd001.github.io/v2/docs/index.htm) · [v1.1 到 v2.0 的更改](https://wyagd001.github.io/v2/docs/v2-changes.htm)
