# T3 与 Orca 双机维护手册

两台 Windows 电脑主动连接阿里云 VPS。SSH 固定转发保留原有 T3 入口。当前双机的反向 SOCKS 转发允许访问目标电脑回环地址上的 TCP 3773（T3）、6768（Orca）和 22222（SSH）。共享 Clash 订阅的域名规则仅放行 T3 和 Orca。双机 SSH 另用本地别名和密钥。不能用 ping、广播发现或文件共享判断隧道是否正常。

## 1. 先在 VPS 上巡检

登录阿里云中继机，在 Bash 中执行以下只读检查。每台电脑应返回自己的 T3 名称和 Orca 的 HTTP 200。某台失败时继续检查另一台。

~~~bash
systemctl is-active relaybox
ss -lnt | grep -E ':(3773|3774|6768|23773|23774) '
for h in 12700h.home 1440f.home; do
  echo "=== $h ==="
  getent hosts "$h"
  curl --noproxy '*' -fsS --max-time 5 "http://$h:3773/.well-known/t3/environment" |
    python3 -c 'import json,sys; s=sys.stdin.read(); print("T3", json.loads(s).get("label") if s else "无响应")'
  curl --noproxy '*' -sS --max-time 5 -o /dev/null -w 'Orca HTTP %{http_code}\n' "http://$h:6768/"
done
~~~

| 目标 | VPS 域名与回环 IP | VPS 固定 T3 端口 | VPS 反向 SOCKS 端口 | 旧版客户端本地 T3 入口 |
| --- | --- | --- | --- | --- |
| 12700H | 12700h.home → 127.77.0.2 | 3774 | 23774 | 127.0.0.1:13774 |
| 1440F | 1440f.home → 127.77.0.3 | 3773 | 23773 | 127.0.0.1:13773 |

两台电脑本地的 T3 都使用 3773。VPS 的固定端口和 SOCKS 端口绑定 127.0.0.1，域名入口绑定上表的回环 IP。若中继端口监听在 0.0.0.0 或 [::]，先检查暴露范围。VPS 本地程序也能访问回环端口，应用自身的认证必须保留。

VPS 回连账号采用 `link-设备名` 格式。12700H 使用 `link-12700h`，1440F 使用 `link-1440f`。恢复旧版计划任务前，核对 SSH 目标用户名与 VPS 上对应的 `Match User` 配置。保留 `MaxSessions 0` 和各自的 `PermitListen` 限制。

**2026-12-31 验收记录**　两台机器的 T3 身份及 Orca WebSocket 握手均已验证。VPS 已通过 Orca 配对访问两台电脑。未做整机重启测试。

## 2. 按故障位置排查

| 现象 | 下一步 |
| --- | --- |
| 两台都失败 | 检查 relaybox、VPS 的 /etc/hosts 和 sing-box 监听。确认登录的是中继机。 |
| 仅一台失败 | 在该 Windows 电脑执行下方检查。先确认服务已启动，再看 SSH。 |
| 固定端口有监听，T3 返回空响应 | 检查目标电脑上 T3 是否正在监听 3773。SSH 在线也可能遇到应用已退出。 |
| 旧 T3 能用，Orca 连接重置 | 先检查 6768，再检查对应的 23773 或 23774 是否监听。 |
| 报 Permission denied (publickey) | 核对原任务的工作目录、登录用户及相对路径。仅搜索 .pub 文件可能漏掉任务实际使用的身份文件。不要覆盖密钥或关闭主机校验。 |
| VPS 能访问，Clash 客户端失败 | 更新订阅，检查规则模式、T3-Relay 节点和域名规则命中情况。确认应用走代理端解析，或由 TUN 接管流量和 DNS。 |
| Orca 首页正常但无法管理 | 在 VPS 的 Orca 运行账号下检查配对记录和实际读取权限。HTTP 200 或 WebSocket 101 均不能证明已授权。 |

### 双向 SSH 登录

在 12700H 执行 `ssh 1440F whoami`，预期返回 `damnming-1440f\admin`。在 1440F 执行 `ssh 12700H whoami`，预期返回 `12700h-es\v_v25`。这些命令使用目标 Windows 账户的权限。VPS 的两个回连账户仍禁止命令会话。若 T3 正常但 SSH 失败，先用 `ssh -G 1440F` 或 `ssh -G 12700H` 核对本机别名、代理入口和密钥路径，再检查目标机 22222 监听及回连任务的 PermitRemoteOpen。不要跳过主机密钥验证。

### 断网后端口仍被占用

Windows 的 `T3-Ali-Return` 在 SSH 退出后等待 15 秒再试。VPS 为两个回连账户分别设置 `ClientAliveInterval 6` 和 `ClientAliveCountMax 4`。仍有转发流量时，心跳超时可能延后。

每台电脑另有一个约每 10 秒运行的 systemd 定时器。清理脚本要求同一账户的同一个 sshd 进程占用该机两个端口、至少 60 秒未收到客户端数据，且最近 25 秒该账户有新的公钥认证成功记录。等待 1 秒复核后才终止旧会话。正常连接无需手动清理。

在 VPS 上检查定时器和最近的恢复记录：

~~~bash
for host in 12700h 1440f; do
  unit="link-${host}-recover"
  systemctl is-active "$unit.timer"
  journalctl -u "$unit.service" --since "30 min ago" --no-pager |
    grep -E 'Released stale|Failed|TimeoutExpired' || true
done
~~~

`Released stale` 表示已释放旧会话。随后按第 1 节核对端口和服务，再从对端执行 SSH 身份检查。2026-12-31 模拟断网后，两台电脑均自行重连，1440F 的清理日志确认旧会话已释放，恢复后双向 SSH 实测通过。该机制无法唤醒休眠电脑或启动已退出的应用。

### Windows 本机检查

~~~powershell
Get-ScheduledTask -TaskName 'T3-Ali-*' | Select-Object TaskName, State
Get-NetTCPConnection -State Listen -LocalPort 3773,6768,22222 -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, OwningProcess
curl.exe --noproxy "*" --max-time 5 http://127.0.0.1:3773/.well-known/t3/environment
curl.exe --noproxy "*" --max-time 5 -o NUL -w "%{http_code}" http://127.0.0.1:6768/
~~~

T3-Ali-Return 负责回连，按用户登录触发并循环重试。登录前不保证可用。12700H 的 T3-Ali-Mihomo 单独维护本地访问入口。若前者已停止，用 Start-ScheduledTask -TaskName T3-Ali-Return 启动。重启运行中的回连会同时断开该机两个端口，先保留独立管理通道。

### 从 VPS 绕过域名映射

以下以 1440F 为例，检查 12700H 时将 23773 换成 23774。命令中的 127.0.0.1 由 SSH 在目标电脑侧访问。

~~~bash
curl --noproxy "" --socks5 127.0.0.1:23773 --max-time 5 http://127.0.0.1:3773/.well-known/t3/environment
curl --noproxy "" --socks5 127.0.0.1:23773 --max-time 5 -o /dev/null -w '%{http_code}\n' http://127.0.0.1:6768/
~~~

若这里成功但域名失败，检查 /etc/hosts 和 /etc/sing-box/config.json 中的入站、路由和出口。1440F 的 VPS 本地 T3 域名入口沿用固定转发，需另测 127.0.0.1:3773。共享订阅的域名访问走 SOCKS。

## 3. 更新与回退

1. **先备份**　导出目标机现有计划任务，备份 VPS 的 hosts、sing-box 和相关 SSH 限制，记录共享订阅当前版本。备份仅保存在受限目录。历史中继备份位于 /opt/ops/backups/，按变更内容和时间核对，避免用早期单机版本覆盖双机配置。
2. **改动最少的一层**　新增端口需同步检查 Windows 的 PermitRemoteOpen、中继路由和订阅规则。保持 SSH 服务端及对应公钥的监听限制。共享账号的所有持有者都能使用获准的服务。
3. **检查后发布**　用 sing-box check -c 候选文件 校验，确认线上版本未变再替换。当前中继服务名为 relaybox，可用 systemctl kill --kill-whom=main -s HUP relaybox 重载。共享订阅在独立订阅管理服务器的 SubAdmin 中维护，保留原链接，用 Mihomo -t 检查后从原链接回读。详见[订阅发布指南](subscription.md)。
4. **验收**　复测两台电脑、旧入口和未授权端口，再用已配对的 Orca 读取一次工作区。若返回其他设备身份，立即停用错误入口，避免误操作。
5. **回退**　只恢复本次修改过的层。先恢复原订阅，再恢复 VPS 配置并校验重载，最后恢复原计划任务和对应 SSH 限制。重新执行第 1 节。不要删除已有配对或把订阅、密钥、配对码提交到仓库。

## 4. 手动接入与候选配置

下方脚本适用于符合预期结构的基础配置。现网有额外的 VPS 本机入口，脚本可能拒绝其规则顺序。遇到 unexpected relay policy 时保留原配置，逐项比对，不要删除拒绝规则来绕过检查。

下方示例仅用于 T3 和 Orca。维护现有双机时，保留原任务中 PermitRemoteOpen 的 127.0.0.1:22222，避免中断 SSH 互联。不要将此端口加入共享订阅。

本工具只生成候选文件。使用 Python 3，客户端模式还需要已有的 PyYAML。文件包含原有凭据，请在私有目录中生成，勿提交。默认只支持 T3 3773 和 Orca 6768，所有共享 T3-Relay 账号的设备具有相同权限。不会自动启用 TUN。

1. 为 12700h.home 分配中继回环端口 23774，1440f.home 使用 23773。仅在对应 SSH 账号的 PermitListen 和公钥 permitlisten 中追加该回环地址，保留旧端口。
2. 先确认目标服务真实端口。在原有受限 SSH 回连命令的目标参数前追加以下参数，另一台换用 23773。请保留严格主机校验和原有固定转发。ExitOnForwardFailure 开启时，新端口冲突也会使旧转发启动失败，先检查占用。

   ~~~sh
   -o "PermitRemoteOpen=127.0.0.1:3773 127.0.0.1:6768" -R 127.0.0.1:23774
   ~~~

3. 中继执行 python scripts/home_tcp.py relay 原配置.json 候选.json 12700h.home，要求已有按用户隔离的 t3-local 路由和紧随的拒绝规则。先用 sing-box check -c 候选.json 校验并备份，再替换和重载。中继本地用户也能连接回环 SOCKS 端口，限可信主机使用。
4. 用 python scripts/home_tcp.py client 原订阅.yaml 候选.yaml 12700h.home 生成客户端配置。按需在命令末尾追加 1440f.home。核对规则差异并用 Mihomo -t 检查。使用代理端解析域名的 SOCKS5 客户端，或另行配置 DNS 和 TUN。普通系统解析不会自动认识这些域名。
5. 核对 T3 身份和 Orca WebSocket 握手，确认其他端口被拒绝，另做实际配对验证。回退时恢复订阅、服务器配置及原 SSH 命令并重连，最后撤销新增监听授权。
