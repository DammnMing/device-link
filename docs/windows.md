# Windows · 发布服务和访问对方

在 PowerShell 7 中执行。A 用 A.conf，B 用 B.conf。命令假设你已从仓库根目录运行，并在 VPS 章节生成了对应密钥。所有配置都在仓库外编辑。

## 1. 配置主机身份

在每台设备分别运行。d 和 vps 按实际修改。首次录入时与云控制台显示的 ED25519 指纹逐字比对。账户禁用了 shell，出现会话拒绝时，先检查 known_hosts 是否已保存，再执行下一步的 -NT 测试。

```powershell
$d = 'A'
$vps = 'relay.example.org'
$port = 22
$dir = "$HOME/.ssh/t3-guide"
$cfg = "$dir/$d.conf"
if (Test-Path $cfg) { throw '已有配置，请先备份' }
Copy-Item "configs/$d.conf" $cfg
notepad.exe $cfg
```

把 HostName 改成实际地址，Port 改成 SSH 端口，保存关闭。非默认代号改用生成器输出的 User。下一条命令在首次确认主机公钥时可能要求输入 yes。指纹不符立即停止。

```powershell
ssh -F $cfg -o BatchMode=no -o StrictHostKeyChecking=ask -o HostKeyAlgorithms=ssh-ed25519 -o ClearAllForwardings=yes "t3-$d" exit
ssh-keygen -lf "$dir/known_hosts"
```

若主机不提供 Ed25519，请先与服务器管理员核实其他受支持算法。不要设置跳过主机校验。密钥权限过宽时，在文件属性的安全选项里关闭对无关账户的继承，保留所有者所需读写权限。

## 2. 看懂配置并先前台运行

A.conf 的关键部分如下。RemoteForward 使 VPS 3773 可达 A 本机 T3；LocalForward 使 A 的 13774 可达 B 发布的 3774。

```text
RemoteForward 127.0.0.1:3773 127.0.0.1:3773
LocalForward 127.0.0.1:13774 127.0.0.1:3774
```

| 模式 | 保留的配置行 | 使用场景 |
| --- | --- | --- |
| Both | 两行 | 两端只使用 OpenSSH |
| Publish | RemoteForward | Mihomo 接管访问 |
| Access | LocalForward | 只访问对方 |

Mode 用于检查配置，切换时要自己编辑副本。不同程序不能同时绑定同一本地入口。原始 T3 端口变化时只改 RemoteForward 右侧的端口。

```powershell
pwsh -File scripts/windows/Tunnel.ps1 -Device $d -Mode Both -Action Check
ssh -NT -F $cfg "t3-$d"
```

成功时第二条命令保持运行，通常没有输出。两端都启动后，在另一个窗口验收。ExitOnForwardFailure 只确认绑定成功，不能证明后端 T3 正常。若连接失败，可用 `ssh -vNT -F $cfg "t3-$d"` 检查，日志只在本地保存。

## 3. 登录后自动启动

结束前台 SSH。建议将审阅过的 Tunnel.ps1 复制到自己的固定目录，避免后续 git pull 自动改变登录时执行的代码。下例用于 A，B 将 d 改为 B。

```powershell
$d = 'A'
$tool = "$HOME/.ssh/t3-guide/Tunnel.ps1"
Copy-Item scripts/windows/Tunnel.ps1 $tool
pwsh -File $tool -Device $d -Action Install -Mode Both
pwsh -File $tool -Device $d -Action Status
Get-Content "$HOME/.ssh/t3-guide/$d.log" -Tail 15 -ErrorAction SilentlyContinue
```

脚本注册当前用户的 T3Guide-A 或 T3Guide-B，安装后立即启动，随后在该用户登录时启动。它不会在 Windows 登录前运行，也不会替你启动 T3。需要无人值守时，另行确认 T3 和 Clash 的用户登录启动选项。若注册被拒绝，检查任务计划程序权限及执行策略，使用前台方式排查。

SSH 每 15 秒探测，连续 3 次无应答后退出。守护脚本从 2 秒开始退避，最长 60 秒，并在日志超过 1 MiB 后轮换。任务显示 Running 也可能正在重试，应核对端口和目标身份。

## 4. 卸载和恢复

```powershell
pwsh -File $tool -Device $d -Action Remove
Get-NetTCPConnection -State Listen -LocalPort 13773,13774 -ErrorAction SilentlyContinue
```

只移除该设备的托管任务。若端口仍在，按 OwningProcess 核对是否为其他手动进程。保留密钥和配置以便回滚。恢复时先还原 .conf，再按相同模式 Install。没有 PowerShell 7 时，手动运行 OpenSSH 命令也能连接，但需自行管理重连。

参考 [OpenSSH 客户端配置](https://man.openbsd.org/ssh_config)。