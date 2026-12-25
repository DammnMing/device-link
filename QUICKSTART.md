# 快速部署 · 先连通，再自动化

准备一台能用管理员账户登录的 Ubuntu / Debian VPS，两台安装 T3 Code、Windows OpenSSH 客户端和 PowerShell 7 的电脑。脚本从项目根目录执行。将项目放到固定的用户目录，避免移动计划任务引用的文件。

## 1. 用三个编号分清方向

| 操作位置 | 本机 T3 | 发布到 VPS | 访问对方的本地入口 |
| --- | --- | --- | --- |
| A，账户 t3a | 3773 | 3773 | 13774 → VPS 3774 |
| B，账户 t3b | 3773 | 3774 | 13773 → VPS 3773 |

在两端分别检查服务，保留各自的环境 ID。返回不正常时先解决本机问题。已有隧道的用户不要占用已有端口，可直接看验收章节。

```powershell
ssh -V
t3 environment --help
Invoke-RestMethod http://127.0.0.1:3773/.well-known/t3/environment -NoProxy |
    Select-Object label,environmentId
Get-NetTCPConnection -State Listen -LocalPort 13773,13774 -ErrorAction SilentlyContinue
```

## 2. 按顺序部署

1. 在 A、B 分别生成设备密钥，只上传公钥。按 [VPS 章节](docs/vps.md) 建立两个账户并核验服务器身份。
2. 在 [Windows 章节](docs/windows.md) 复制各自的配置。将 `relay.example.org` 换成服务器域名或 IPv4。先用 Both 模式，让同一个 SSH 进程负责两个方向。
3. 两端保持前台 SSH 窗口打开。在 A 请求 13774 应得到 B 的 ID，在 B 请求 13773 应得到 A 的 ID。对不上就停在此步。
4. 按 [配对章节](docs/link.md) 在两端各做一次桌面配对和一次 Agent 关联。只需看对方桌面环境时可跳过 Agent。
5. 前台测试成功后，按 Ctrl+C 结束各自的测试进程，再安装登录任务，重新执行[验收](docs/two-machines.md)。
6. 要换成 [Mihomo](docs/mihomo.md) 时，先在一台电脑上切换，验收后再切另一台。

## 3. 一次性定制参数

离线 HTML 顶部可生成两台电脑的配置。生成器中的“访问 A”填在 B，“访问 B”填在 A。只填写公开参数。更换非默认端口时，全文示例也要对应替换。使用自定义代号时，脚本文件名仍按 A、B 区分，账户名则跟随生成结果。

**验收标准**　两次身份查询、两次桌面线路检查和两次 Agent 只读操作全部通过。网络恢复和重新登录后再做一遍，并记录结果。