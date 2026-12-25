# 验证记录与构建方法

## 已核对的范围

| 项目 | 方法与边界 |
| --- | --- |
| 现有 T3 线路 | Windows 上查询实际的环境接口与 Agent 列表，检查目标 ID、唯一 URL、访问权限和可达性。没有重置现有授权 |
| Windows OpenSSH | ssh -G 解析两个模板。Check 模式不建立连接 |
| SSH 与 Mihomo | Ubuntu 22.04 隔离网络，临时 Ed25519 密钥，OpenSSH 8.9p1，Mihomo 1.19.36。提取两段 Match 规则、临时用户、非 PAM 测试；A 的 13774 经 SSH 到 3774，再经 B 的反向连接返回模拟 HTTP 标记 |
| 文档和生成器 | 验证链接、端口、示例同步、移动视图、搜索与 PDF 输出 |

## 共享订阅实机演练

已在两台 Windows 设备和新 Linux VPS 实测[共享订阅迁移](../docs/subscription.md)。独立回传账号、限制端口、原链接发布回读、两端断线自动重连、完整配置及正式入口均验证通过。A 使用 Clash Verge，B 使用独立启动的已安装内核。两个方向均核对目标身份和 Agent 可达性，B 的 Agent 实际读取了 A 的项目列表。刷新后 A 仍有旧连接，断开对应旧回传后在新 VPS 确认两个端口均有持续连接。保留旧回传供回退。

尚未覆盖手机实机、整机重启、每日自动更新周期、A 的 Agent 读取 B 的项目、完整回退和卸载。实机使用单独配置的回传任务，不能据此认定通用安装脚本已通过生产验证。隔离测试没有覆盖发行版 PAM、systemd 和云防火墙。独立内核测试不能替代各客户端的覆写验证。示例中的服务地址和密钥占位符不可直接连接。

## 旧中继退役实机记录

两台 Windows 设备逐一停用旧任务后，复测正式入口、目标身份与 Agent 可达性。旧 VPS 上撤销了三个专用转发账号，移除专用 SSH 片段并校验、重载。SSH、Web 服务及监控容器仍在运行。保留管理别名引用的密钥和主机记录、订阅历史备份、新代理原始配置。核对在线订阅和本机副本后清理旧缓存。清理后 B 的 Agent 再次读取 A 的项目列表。

此演练覆盖[旧线路退役](../docs/retirement.md)。没有卸载现用环境，也没有演练删除账号后的重建、旧机独立管理重新登录或整机重启。

## 从源码构建

使用 Node.js 22 以上版本和系统 Edge。也可将 BROWSER 环境变量设为本机 Chromium 可执行文件绝对路径。构建只处理仓库内受信任的 Markdown，不要用它渲染未知来源文件。

```powershell
npm ci
npm test
npm run build
pwsh -File scripts/windows/Tunnel.ps1 -Action Check -Directory configs -Device A
pwsh -File scripts/windows/Tunnel.ps1 -Action Check -Directory configs -Device B
```

修改生成逻辑后执行 npm run examples 并检查 Git 差异。输出在 dist。Linux 可用 bash -n scripts/linux/device.sh 进行语法检查。运行真实安装前先在可还原的测试 VPS 上保留控制台。

## 验收表

| 触发条件 | 通过条件 |
| --- | --- |
| 初次部署 | A 读到 B 的 ID，B 读到 A 的 ID，两端桌面地址正确 |
| 断开其中一条连接 | 对应入口短暂不可用，恢复网络后 ID 不变 |
| 登录重启 | 用户登录、T3 启动后重复两端检查 |
| 更新 Clash 订阅 | 节点和映射保留，无同端口竞争 |
| VPS 迁移 | 新旧环境 ID 一致，切换后两端 Agent 各读取一次测试项目 |
| 撤销设备 | 旧设备无法新建 SSH 连接，其他设备正常 |

[Skill test cases](skill-cases.md)
