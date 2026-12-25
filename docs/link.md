# T3 Code · 分别连接桌面和 Agent

一条桌面线路解决“我能操作对方环境”，一条 Agent 关联解决“这里的 Agent 能在对方工作”。两者独立授权，两个方向也分别保存。

## 桌面配对

1. 在 B 的设置 → 共享与访问 → 已授权的客户端中创建配对链接。按用途勾选权限，给这条授权起名 A-Desktop。
2. 在 A 的设置 → 环境中添加远程环境。已有 B 时展开它的线路，选添加线路。主机填 `http://127.0.0.1:13774`，另填 B 生成的一次性配对码。输入法切到英文，避免全角冒号。
3. 展开 B 的线路，核实“正在使用”的地址。需要仅用隧道时，确认新线路可用后再移除不需要的备用线路。不要撤销手机授权。
4. 交换两台机器的角色。B 添加 A 时填 `http://127.0.0.1:13773`，使用 A 新生成的码。

## Agent 关联

在源机器的设置 → 环境 → 关联环境中发起，选手动地址并填写本机隧道入口。若界面只提供官方中继或自动选择，使用 CLI。两端端口不同，分两次创建，避免自动反向关联写入错误地址。

先用 `t3 environment list --json` 取得当前目标 ID、地址、权限、有效期。若系统提示需要启用关联功能，检查双方版本和实验功能设置。目标机用 `t3 pair` 或“创建链接”生成新的短期配对码，勿复用桌面端已消费的码。

### 已关联时如何切换

已有目标时，先保留旧地址和访问级别，并确保能通过桌面到目标机重新配对。结束正在委派的任务，在源机仅解除要切换的方向。不要无条件删除全部关联。

```powershell
$target = Read-Host '输入已核对的旧关联目标环境 ID'
t3 environment unlink $target
```

### 在 A 发起到 B 的关联

```powershell
t3 environment link http://127.0.0.1:13774 --access approval-required
```

### 在 B 发起到 A 的关联

```powershell
t3 environment link http://127.0.0.1:13773 --access approval-required
```

若版本没有交互式提示，使用下面的 PowerShell 7 写法。只选一种方式，按方向调整地址。配对码不进入命令历史，不要将终端录屏或开启调试跟踪。

```powershell
$url = 'http://127.0.0.1:13774'
$code = Read-Host '目标机的一次性配对码' -MaskInput
try {
    "$url $code" | t3 environment link --from - --access approval-required
} finally {
    Remove-Variable code
}
t3 environment list --json
```

CLI 的 --from 会跳过已有环境。若要允许自己管理的两端执行完整任务，将 access 参数值改为 `full-access`。来源线程本身也有权限上限。只读场景可选择 `read-only`。桌面端单独勾选的“配置中继（管理员）”允许更改配对信任，普通跨机任务通常不需要它。

## 验证与恢复

核对目标 ID、唯一 URL 和 reachable。请 Agent 读取另一端一个无敏感信息的测试项目名。另一端重复一次。连接 T3 Connect 的手机在线或设置中显示官方 MCP 地址，不能据此断定 Agent 走了官方中继。

如果新关联失败，先确认环境接口和配对码有效期。必要时用原地址、新配对码和原权限恢复。记录 expiresAt；过期或被撤销需要重新授权。参见 [T3 Code Remote access](https://t3.codes/docs/remote-access)。