# VPS · 为两台设备分配转发权限

适用于已有 OpenSSH 服务、启用 sshd_config.d、使用 systemd 的 Debian / Ubuntu。请保留原管理员连接和云控制台。示例只需要公网允许你的 SSH 端口。不要关闭现有管理通道。多个租户共享的 VPS 不适合本方案。

## 1. 在各自电脑生成设备密钥

在 A 上使用 A，在 B 上把第一行改成 B。不要共用私钥。示例中的 admin 代指已有的、有 sudo 权限的管理员。先从云控制台核验服务器 SSH 指纹，具体命令见下节。

```powershell
$d = 'A'
$dir = "$HOME/.ssh/t3-guide"
New-Item -ItemType Directory -Force $dir | Out-Null
if (Test-Path "$dir/$d.key") { throw '密钥已存在，先确认归属' }
ssh-keygen -t ed25519 -f "$dir/$d.key" -C "t3-$d"
Copy-Item "$dir/$d.key.pub" "$dir/$d.pub"
scp "$dir/$d.pub" admin@relay.example.org:~/
```

有口令密钥要先在当前登录会话的 ssh-agent 中解锁。无人值守时先确认 BatchMode 能登录。Mihomo 单独读取私钥，不会继承 Windows ssh-agent。若选择无口令专用密钥，限制文件 ACL，并使用下文的专用账户。

## 2. 核验服务器

在 VPS 控制台运行。若全新服务器还没有 sshd，先从控制台安装 `sudo apt install openssh-server` 并确认 SSH 端口和云防火墙允许管理员连接。

```bash
sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
sudo cat /etc/ssh/ssh_host_ed25519_key.pub
sudo /usr/sbin/sshd -t
sudo systemctl status ssh --no-pager
sudo ss -lnt | grep -E ':(3773|3774) ' || true
```

最后一条应无输出。记下主机公钥的前两列和 SHA256 指纹。不要读取、上传或复制同名的私钥。若 SSH 不是 22，scp 使用大写 -P，ssh 使用小写 -p，并同步修改配置。

## 3. 建立专用账户

在管理员电脑从仓库根目录上传脚本，然后进入 VPS 的管理员家目录。确认两份公钥指纹分别与 A、B 的 `ssh-keygen -lf` 输出一致。

```powershell
scp scripts/linux/device.sh admin@relay.example.org:~/
```

```bash
cd ~
ssh-keygen -lf A.pub
ssh-keygen -lf B.pub
sudo bash device.sh install t3a 3773 3774 A.pub
sudo bash device.sh install t3b 3774 3773 B.pub
```

参数依次为账户、允许发布的端口、允许访问的端口列表和公钥。出现 ready 后，再打开一个新的管理员 SSH 窗口确认能登录。脚本拒绝覆盖已有账户，已安装时不需要重跑。如果使用生成器给出的仓库相对路径，请在 VPS 保留 scripts/linux 子目录，或改用上面的 device.sh 路径。

## 4. 手动配置及复核

选择手动方式时跳过上节的 install 命令。以 A 为例，先确认 t3a 和文件名未占用。公钥文件只能有一行设备公钥。B 同理，交换两个端口并改用 t3b、B.pub。

```bash
sudo useradd -M -s /usr/sbin/nologin t3a
sudo install -d -m 755 /etc/ssh/t3-keys
sudo install -m 644 -o root -g root A.pub /etc/ssh/t3-keys/t3a
sudoedit /etc/ssh/sshd_config.d/70-t3a.conf
```

写入以下内容。MaxSessions 0 禁止交互式 shell 和子系统，仍允许端口转发。PermitListen 限制远端监听，PermitOpen 限制正向目的地址。地址要逐字匹配。

```text
Match User t3a
  AuthorizedKeysFile /etc/ssh/t3-keys/%u
  AuthenticationMethods publickey
  AllowTcpForwarding yes
  AllowStreamLocalForwarding no
  GatewayPorts no
  PermitListen 127.0.0.1:3773
  PermitOpen 127.0.0.1:3774
  AllowAgentForwarding no
  X11Forwarding no
  PermitTTY no
  PermitUserRC no
  PermitTunnel no
  MaxSessions 0
Match all
```

```bash
sudo /usr/sbin/sshd -t
sudo /usr/sbin/sshd -T -C user=t3a,host=localhost,addr=127.0.0.1 |
  grep -E 'permitopen|permitlisten|gatewayports|maxsessions|authorizedkeysfile|disableforwarding'
```

先核对结果，尤其是两个端口和 disableforwarding no。手动部署确认无误才执行 `sudo systemctl reload ssh`。若配置未生效，核对主文件 Include、AllowUsers、来源地址限制和现有 Match 优先级。若校验报错，将本次新建的片段移出配置目录，重新校验并恢复。不要放宽全局设置。

发布端连接后，再用 ss 检查两个监听地址都只有 127.0.0.1。如果看见 0.0.0.0 或 [::]，停止对应发布进程并检查 GatewayPorts。

依据 [OpenSSH 服务端配置](https://man.openbsd.org/sshd_config) 与 [SSH 转发参数](https://man.openbsd.org/ssh)。独立访问端可在专用账户中设 AllowTcpForwarding local 并删除 PermitListen，发布端可设 remote 并删除 PermitOpen。不要用管理员密钥代替设备密钥。