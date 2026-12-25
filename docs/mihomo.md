# Mihomo · 用 Clash 内核访问隧道

本章只替换**访问端**。已有 Mihomo 的设备无需额外 Python、SSH 访问进程或访问计划任务。对端仍需把服务发布至 VPS；如果本机也要被访问，继续运行自己的 OpenSSH 反向转发。普通 Clash 版本未必支持 SSH 出站。

如果要给多台设备分发同一份订阅，先看[专用代理账号方案](subscription.md)。本章的 SSH 出站需要每台设备单独管理密钥。

## 1. 选择模板和密钥

在 A 取 configs/A.yaml，在 B 取 configs/B.yaml。示例专用于端口映射，包含 MATCH,DIRECT，不能用它整体覆盖日常代理订阅。以下为 A 的核心配置。

```yaml
proxies:
  - name: T3-SSH
    type: ssh
    server: "relay.example.org"
    port: 22
    username: t3a
    private-key: "./A.key"
    host-key:
      - "ssh-ed25519 REPLACE_WITH_VERIFIED_HOST_PUBLIC_KEY_BASE64"
    host-key-algorithms: [ssh-ed25519]
tunnels:
  - network: [tcp]
    address: 127.0.0.1:13774
    target: 127.0.0.1:3774
    proxy: T3-SSH
```

- server 和 port 指向 VPS。target 由 SSH 服务器解析，所以此处的回环地址指 VPS。address 属于运行 Mihomo 的设备。
- host-key 填云控制台核对过的主机公钥前两列，不能填 SHA256 指纹。占位符必须替换，禁止留空。
- private-key 指向 Mihomo 工作目录内的设备私钥。确保文件只能由实际运行账户读取，不要把内容写进共享订阅。口令字段为 private-key-passphrase。若不愿在本地配置保存口令，请选择 OpenSSH 和 ssh-agent。
- 本机和 Mihomo 共享同一设备密钥时，两者都具备该设备的转发权限。需单独撤销时应采用独立账户和密钥。

## 2. 独立内核前台验证

示例将工作目录设为已有密钥目录。将下载的内核放在可信路径，示例假设 mihomo.exe 已在 PATH。B 改用 B.yaml 和 B.key。

```powershell
$dir = "$HOME/.ssh/t3-guide"
Copy-Item configs/A.yaml "$dir/tunnel.yaml"
notepad.exe "$dir/tunnel.yaml"
mihomo.exe -v
mihomo.exe -t -d $dir -f "$dir/tunnel.yaml"
```

配置通过后，先停掉 A 的 Both 任务，备份 A.conf，删除副本中的 LocalForward，保留 RemoteForward。重新以 Publish 模式安装。若你只访问 B 且无需被访问，可直接停掉本机 SSH。

```powershell
pwsh -File "$dir/Tunnel.ps1" -Device A -Action Install -Mode Publish
mihomo.exe -d $dir -f "$dir/tunnel.yaml"
```

在新窗口访问 13774 的环境接口，确认返回 B。若启动报 address already in use，检查旧进程；若连接失败，按主机公钥、设备私钥、PermitOpen、B 的反向端口顺序检查。改配置前先退出前台内核。切回 SSH 时先卸载本次 Publish 任务，停止对应 Mihomo 映射，恢复 Both 配置和任务。

## 3. Clash Verge Rev 与订阅共存

1. 备份当前生效配置。选择支持 SSH 和 tunnels 的 Mihomo 内核，确认客户端显示的内核工作目录。私钥放在该目录中独立的私有文件夹，按实际位置修改路径。
2. 使用客户端的本地覆写或合并功能，向已有 proxies 数组追加一个节点，向 tunnels 数组追加一个映射。不要重复声明顶层键、替换整个列表或复制 MATCH,DIRECT。按需为节点取唯一名称，并同步更改 proxy 引用。
3. 开启 TUN 或透明代理时，让 VPS 实际 IP 的 SSH 连接直连。若使用规则模式，可把 `IP-CIDR,203.0.113.10/32,DIRECT,no-resolve` 替换为真实地址后放在代理规则之前。系统路由仍截获自身连接时，还要核对 TUN 排除路由。不要用这条规则替代 SSH 主机校验。
4. 检查最终生效配置，重载后确认日志出现对应监听。手动更新一次订阅，复查原有节点数量和新映射，再查询目标 ID。开启 Clash 登录自启，退出再登录复测。

## 4. OpenWrt 的地址差异

路由器上的 127.0.0.1 只在路由器内可见。优先让路由器只监听回环，在电脑上通过既有受信管理通道使用本地转发，或直接在电脑运行 Mihomo。若要给受管 LAN 共用，可把 address 改为路由器的固定 LAN IP，先用防火墙将来源限制到指定电脑，拒绝 WAN、访客网和其他来源，保留 T3 授权。此时电脑填路由器地址，链路中的 LAN 段为明文 HTTP，敏感环境优先使用本机方案。

先备份路由器的生效配置和覆写脚本，确认订阅转换器不会丢弃 tunnels，再用实际内核的 -t 校验，保留另一管理窗口后重载。订阅更新后若映射消失，应修改本地合并规则。不同固件的配置路径和重载命令不同。

依据 [Mihomo SSH 出站](https://wiki.metacubex.one/config/proxies/ssh/) 与 [tunnels](https://wiki.metacubex.one/config/tunnels/)。