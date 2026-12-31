# 家庭设备 TCP 互联

保留原有 T3 入口，通过独立的 SSH 回连与域名分流连接设备上的服务。先验证本机和中继，再逐台接入。

## 手动接入

本工具只生成候选文件。使用 Python 3，客户端模式还需要已有的 PyYAML。文件包含原有凭据，请在私有目录中生成，勿提交。默认只支持 T3 3773 和 Orca 6768，所有共享 T3-Relay 账号的设备具有相同权限。不会自动启用 TUN。

1. 为 12700h.home 分配中继回环端口 23774，1440f.home 使用 23773。仅在对应 SSH 账号的 PermitListen 和公钥 permitlisten 中追加该回环地址，保留旧端口。
2. 先确认目标服务真实端口。在原有受限 SSH 回连命令的目标参数前追加以下参数，另一台换用 23773。请保留严格主机校验和原有固定转发。ExitOnForwardFailure 开启时，新端口冲突也会使旧转发启动失败，先检查占用。

   ~~~sh
   -o "PermitRemoteOpen=127.0.0.1:3773 127.0.0.1:6768" -R 127.0.0.1:23774
   ~~~

3. 中继执行 python scripts/home_tcp.py relay 原配置.json 候选.json 12700h.home，要求已有按用户隔离的 t3-local 路由和紧随的拒绝规则。先用 sing-box check -c 候选.json 校验并备份，再替换和重载。中继本地用户也能连接回环 SOCKS 端口，限可信主机使用。
4. 用 python scripts/home_tcp.py client 原订阅.yaml 候选.yaml 12700h.home 生成客户端配置。按需在命令末尾追加 1440f.home。核对规则差异并用 Mihomo -t 检查。使用代理端解析域名的 SOCKS5 客户端，或另行配置 DNS 和 TUN。普通系统解析不会自动认识这些域名。
5. 核对 T3 身份和 Orca WebSocket 握手，确认其他端口被拒绝，另做实际配对验证。回退时恢复订阅、服务器配置及原 SSH 命令并重连，最后撤销新增监听授权。
