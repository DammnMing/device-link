# 验证记录与构建方法

## 已核对的范围

| 项目 | 方法与边界 |
| --- | --- |
| 现有 T3 线路 | Windows 上查询实际的环境接口与 Agent 列表，检查目标 ID、唯一 URL、访问权限和可达性。没有重置现有授权 |
| Windows OpenSSH | ssh -G 解析两个模板。Check 模式不建立连接 |
| SSH 与 Mihomo | Ubuntu 22.04 隔离网络，临时 Ed25519 密钥，OpenSSH 8.9p1，Mihomo 1.19.36。提取两段 Match 规则、临时用户、非 PAM 测试；A 的 13774 经 SSH 到 3774，再经 B 的反向连接返回模拟 HTTP 标记 |
| 文档和生成器 | 验证链接、端口、示例同步、移动视图、搜索与 PDF 输出 |

未在生产机上执行账户安装、真实重启、VPS 切换和卸载。隔离测试没有覆盖发行版 PAM、systemd 和云防火墙。独立内核测试不能替代各客户端的覆写验证。示例中的服务地址和密钥占位符不可直接连接。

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
