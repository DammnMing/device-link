// Shared by the offline form and the checked-in examples.
export function generate(host, port, a, b, originA, originB, pubA, pubB, localA, localB) {
  if (!/^(?=.{1,253}$)[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?$/.test(host) ||
      host.includes('..') || (/^[0-9.]+$/.test(host) &&
      (host.split('.').length !== 4 || host.split('.').some(x => +x>255)))) throw Error('请填写 IPv4 或域名，不含协议与端口')
  if (![a,b].every(x=>/^[a-z][a-z0-9]{0,9}$/.test(x)) || a===b) throw Error('设备代号须不同，使用小写字母开头的 1–10 位字母数字')
  if (![port,originA,originB,pubA,pubB,localA,localB].every(x=>/^[1-9]\d{0,4}$/.test(x) && +x<=65535) ||
      [pubA,pubB,localA,localB].some(x=>+x<1024) ||
      new Set([port,pubA,pubB].map(Number)).size<3 || +localA===+localB ||
      +originA===+localB || +originB===+localA) throw Error('端口超出范围或发生冲突')
  function device(letter,name,origin,pub,other,local) {
    const user='t3'+name
    const loop='127.0.0.1:'
    return {
      'VPS · 公钥上传后执行': 'sudo bash scripts/linux/device.sh install '+user+' '+pub+' '+other+' '+letter+'.pub',
      [letter+'.conf']: [
        'Host t3-'+letter,'  HostName '+host,'  Port '+port,'  User '+user,
        '  IdentityFile ~/.ssh/t3-guide/'+letter+'.key',
        '  UserKnownHostsFile ~/.ssh/t3-guide/known_hosts',
        '  StrictHostKeyChecking yes','  IdentitiesOnly yes','  BatchMode yes',
        '  ExitOnForwardFailure yes','  ConnectTimeout 8','  ServerAliveInterval 15','  ServerAliveCountMax 3',
        '  RemoteForward '+loop+pub+' '+loop+origin,
        '  LocalForward '+loop+local+' '+loop+other
      ].join('\n'),
      [letter+'.yaml']: [
        'mode: rule','allow-lan: false','proxies:', '  - name: T3-SSH','    type: ssh',
        '    server: "'+host+'"','    port: '+port,'    username: '+user,
        '    private-key: "./'+letter+'.key"','    host-key:',
        '      - "ssh-ed25519 REPLACE_WITH_VERIFIED_HOST_PUBLIC_KEY_BASE64"',
        '    host-key-algorithms: [ssh-ed25519]','tunnels:','  - network: [tcp]',
        '    address: '+loop+local,'    target: '+loop+other,'    proxy: T3-SSH',
        'rules:','  - MATCH,DIRECT'
      ].join('\n'),
      '桌面地址': 'http://'+loop+local,
      'Agent · 在本机执行': 't3 environment link http://'+loop+local+' --access approval-required',
      '验收 · 替换对方标识': 'pwsh -File scripts/windows/Check-T3.ps1 -Port '+local+' -ExpectedId TARGET_ID -Agent'
    }
  }
  return [device('A',a,originA,pubA,pubB,localB),device('B',b,originB,pubB,pubA,localA)]
}
export const defaults=['relay.example.org','22','a','b','3773','3773','3773','3774','13773','13774']