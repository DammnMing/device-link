# T3 Code 自建中继隧道指南

用一台公网 Linux VPS 连接两台内网电脑。基础方案只需在 VPS 上运行 OpenSSH。已有加密代理入口时，也可以用一份私有 Clash 订阅访问两台电脑。桌面和 Agent 分别配对，可以不经过 T3 Connect 的数据转发线路。手机可沿用原线路。

[下载已发布版本的离线指南、PDF 和配置包](https://github.com/DammnMing/t3-self-hosted-tunnel/releases/latest) · [快速部署](QUICKSTART.md) · [验证记录](tests/README.md)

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