# 设备互联（device-link）

通过一台自建中继服务器，让不同网络中的电脑、手机和服务器访问彼此开放的服务。目前已验证 T3 Code、Orca 和两台 Windows 电脑之间的双向 SSH 登录。基础方案只需在 VPS 上运行 OpenSSH。已有加密代理入口时，也可以用一份私有 Clash 订阅访问两台电脑。T3 桌面和 Agent 分别配对，可以不经过 T3 Connect 的数据转发线路。手机可沿用原线路。

[下载已发布版本的离线指南、PDF 和配置包](https://github.com/DammnMing/device-link/releases/latest) · [快速部署](QUICKSTART.md) · [验证记录](tests/README.md)

## 双机维护速查

维护现有 12700H 和 1440F 时，先看 [T3 与 Orca 双机维护手册](docs/home-tcp.md)。其中包含 VPS 一键巡检、Windows 回连检查、共享订阅更新及回退步骤。

| 目标电脑 | T3 地址 | Orca 服务地址 | VPS 上的 SSH 回连端口（固定 / SOCKS） |
| --- | --- | --- | --- |
| 12700H | `http://12700h.home:3773` | `http://12700h.home:6768` | 3774 / 23774 |
| 1440F | `http://1440f.home:3773` | `http://1440f.home:6768` | 3773 / 23773 |

这些域名适用于已配置的 VPS 和正确分流的 Clash 客户端。Orca 远程管理仍需配对。下文的 A、B 示例说明原有固定转发方式。

### 双向 SSH 与断线恢复

两台电脑已分别配置 SSH 别名和密钥。首次操作前可用下表命令核对远端身份。单独刷新 Clash 订阅不会获得 SSH 登录权限。

| 在哪台电脑执行 | 登录命令 | 核对远端主机 | 预期返回 |
| --- | --- | --- | --- |
| 12700H | `ssh 1440F` | `ssh 1440F hostname` | `DamnMing-1440F` |
| 1440F | `ssh 12700H` | `ssh 12700H hostname` | `12700H-ES` |

电脑断网后，旧 SSH 连接可能继续占用 VPS 转发端口。Windows 登录任务会自动重试，VPS 会检查并释放失效连接。2026-12-31 模拟断网时，12700H 约 74 秒、1440F 约 72 秒恢复。实际耗时取决于网络和重试时机。详见[双机维护手册](docs/home-tcp.md)。

## 零基础用户

[复制一段话交给 Agent](docs/beginner.md) · [根目录 SKILL.md](SKILL.md)。包含 RustDesk、DStatus 原作者仓库和人工确认说明。

## 先选路线

| 你要做什么 | 从哪里开始 |
| --- | --- |
| 第一次部署双向连接 | [快速部署](QUICKSTART.md) → [VPS](docs/vps.md) → [Windows](docs/windows.md) |
| 用 Clash 内核代替本地 SSH 访问进程 | [Mihomo、Verge 与 OpenWrt](docs/mihomo.md) |
| 电脑和手机共用一份订阅，迁移到新中继 | [专用代理账号、SSH 回传与订阅发布](docs/subscription.md) |
| 桌面已连通，Agent 仍走中继 | [配对和关联](docs/link.md) → [双向验收](docs/two-machines.md) |
| 加电脑、重装、轮换密钥 | [扩展与安全](docs/operations.md) |
| 迁移、排障、恢复 | [维护与迁移](docs/maintenance.md) |
| 迁移后只清理旧中继，保留 T3 配对 | [退役清单与验收](docs/retirement.md) |
| 检查脚本、重建文档 | [测试说明](tests/README.md) · [版本记录](CHANGELOG.md) |

## 一次请求经过哪里

```text
A 的桌面或 Agent
  → A 本地 127.0.0.1:13774
  → SSH 本地转发、Mihomo SSH 或专用 TLS 代理
  → VPS 127.0.0.1:3774
  → B 主动建立的 SSH 反向转发
  → B 本地 127.0.0.1:3773
```

访问 A 时，B 用 13773，VPS 用 3773。两个方向的本地地址都写回环 IP。每次看到 127.0.0.1，先确认程序在哪台机器上运行。

**信任范围**　访问连接和回传连接分别终止于 VPS。中间回环上的 HTTP 没有端到端加密，VPS 管理者及本地程序可能访问监听端口。请选择可信的专用服务器，保留应用授权。不要把 T3、Mihomo 控制器或映射端口开放到公网。

这是社区维护的独立指南。支持范围和未测试项目见验证记录。公开反馈请删除主机标识、订阅地址、私钥和配对信息。
