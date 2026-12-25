# 多设备、密钥轮换与卸载

## 第三台电脑 C

约定 C 的服务端口仍为 3773，VPS 分配 3775，A、B 用 13775 访问 C。先核对 VPS 端口未被占用。按部署章给 C 单独生成并上传公钥。

```bash
sudo bash device.sh install t3c 3775 3773,3774 C.pub
```

先备份 t3a、t3b 的配置片段，用 sudoedit 修改各自的 PermitOpen，不要添加第二条同名指令。只打算让 A 访问 C 时，B 无需增加权限。

```text
# t3a
PermitOpen 127.0.0.1:3774 127.0.0.1:3775
# t3b
PermitOpen 127.0.0.1:3773 127.0.0.1:3775
```

执行 `sudo /usr/sbin/sshd -t && sudo systemctl reload ssh`。用 -T 分账户检查。旧 SSH 会话需重连才能拿到新权限。C.conf 以 A.conf 为基础，改 Host 为 t3-C、User 为 t3c、IdentityFile 为 C.key，并替换映射段。

```text
RemoteForward 127.0.0.1:3775 127.0.0.1:3773
LocalForward 127.0.0.1:13773 127.0.0.1:3773
LocalForward 127.0.0.1:13774 127.0.0.1:3774
```

A、B 选择其一。OpenSSH 在 Host 块内追加 `LocalForward 127.0.0.1:13775 127.0.0.1:3775`。Mihomo 在已有 tunnels 列表追加下列项。

```yaml
  - network: [tcp]
    address: 127.0.0.1:13775
    target: 127.0.0.1:3775
    proxy: T3-SSH
```

只建立确实需要的 Agent 方向。三台机器全部双向互通需要六条单向关联。继续增加设备时，按同样方式登记端口，Windows 脚本的 Device 参数当前支持 A、B、C；更多设备可直接用 ssh -F 运行独立配置。

## SSH 密钥轮换

1. 在设备上另取新文件名生成 Ed25519 密钥，保留旧文件。将新公钥传至管理员家目录，核对指纹。
2. VPS 备份 /etc/ssh/t3-keys/t3a 至仅管理员可读的位置。用 sudoedit 在授权文件另起一行加入已核验的新公钥。保持 root 所有、0644，目录 0755。
3. 在 A 强制使用新密钥，先通过未占用的临时本地端口测试。使用专用配置副本，保留服务器固定公钥，删除原有转发，改 IdentityFile 后加 `LocalForward 127.0.0.1:23784 127.0.0.1:3774`。
4. 验证目标 ID，替换正式配置的 IdentityFile 和 Mihomo 私钥路径，逐一重连。再从服务器授权文件删掉旧公钥。失败时先恢复旧配置再排查。

## 丢失设备和重装

在 VPS 上对丢失的 A 执行 `sudo bash device.sh disable t3a`。脚本把授权文件改名为 .disabled，只阻止新的文件密钥登录。检查其他授权来源，使用 `sudo ps -u t3a -o pid,cmd` 核实已有会话，逐个终止已确认属于该账户的 SSH 会话。再在每台目标机的共享与访问中撤销该设备客户端、Agent 授权和未使用配对，核对其余设备仍在线。

重装后先看环境 ID。若已改变，不能仅凭机器名称复用原配对。重新建立 SSH 身份、桌面线路和相关 Agent 关联。备份时记录版本、账户、端口、主机公钥指纹和脚本位置。私钥离线加密保管，不进入 Git、公开工单或订阅。

## 仅退役旧线路

若电脑仍在通过新中继互访，请按[旧中继退役清单](retirement.md)操作，保留桌面和 Agent 授权。

## 完整卸载

先在两端移除目标 Agent 关联和桌面授权，再撤销 SSH 登录并关闭对应连接。删除 Windows 托管任务与本地覆写，确认监听已释放。最后清理 VPS 的专用账户。以下仅适用于按本指南创建且已停用的 t3a，保留管理员会话，先备份文件。

```bash
sudo userdel t3a &&
sudo mv /etc/ssh/sshd_config.d/70-t3a.conf /root/70-t3a.conf.retired &&
sudo /usr/sbin/sshd -t && sudo systemctl reload ssh
```

保留已停用的公钥记录供核对。若原来使用的是共享 SSH 账户，不能按此方法删除账户。