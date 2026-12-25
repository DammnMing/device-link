#!/usr/bin/env bash
# One dedicated forwarding account per device on a Debian/Ubuntu OpenSSH host.
set -euo pipefail
[[ $EUID == 0 ]] || { echo "Use sudo"; exit 1; }
action=${1:-}
name=${2:-}
listen=${3:-}
targets=${4:-}
key=${5:-}
[[ $name =~ ^t3[a-z0-9]{1,12}$ ]] || exit 2
cfg=/etc/ssh/sshd_config.d/70-$name.conf
keys=/etc/ssh/t3-keys
sshd=/usr/sbin/sshd
"$sshd" -t
if [[ $action == disable ]]; then
  [[ -f $cfg && -f $keys/$name ]] || exit 3
  mv "$keys/$name" "$keys/$name.disabled"
  echo "New key logins disabled. Close existing sessions separately."
  exit
fi
[[ $action == install && -f $key && ! -e $cfg && ! -e $keys/$name && ! -e $keys/$name.disabled ]] || exit 4
if getent group "$name" >/dev/null; then echo "Existing group"; exit 5; fi
if id "$name" &>/dev/null; then echo "Existing account, refusing overwrite"; exit 5; fi
valid_port() { [[ $1 =~ ^[1-9][0-9]{3,4}$ ]] && (( $1 >= 1024 && $1 <= 65535 )); }
valid_port "$listen" || exit 6
[[ $targets =~ ^[0-9]+(,[0-9]+)*$ ]] || exit 6
IFS=, read -ra ports <<< "$targets"
open=""
for p in "${ports[@]}"; do
  valid_port "$p" && [[ $p != "$listen" ]] || exit 6
  open+=" 127.0.0.1:$p"
done
ssh-keygen -lf "$key" >/dev/null
[[ $(awk 'END {print NR}' "$key") == 1 ]] || exit 7
read -r kind blob _ < "$key" || [[ -n $blob ]]
[[ $kind == ssh-ed25519 && $blob =~ ^[A-Za-z0-9+/=]+$ ]] || exit 7
install -d -m 755 "$keys"
umask 077
useradd -U -M -s /usr/sbin/nologin "$name"
rollback() {
  trap - ERR
  rm -f -- "$cfg" "$keys/$name"
  userdel "$name" || true
  "$sshd" -t && systemctl reload ssh || true
}
trap rollback ERR
printf '%s %s\n' "$kind" "$blob" > "$keys/$name"
chmod 644 "$keys/$name"
cat > "$cfg" <<EOF
Match User $name
  AuthorizedKeysFile $keys/%u
  AuthenticationMethods publickey
  AllowTcpForwarding yes
  AllowStreamLocalForwarding no
  GatewayPorts no
  PermitListen 127.0.0.1:$listen
  PermitOpen$open
  AllowAgentForwarding no
  X11Forwarding no
  PermitTunnel no
  PermitTTY no
  PermitUserRC no
  MaxSessions 0
Match all
EOF
"$sshd" -t
effective=$("$sshd" -T -C "user=$name,host=localhost,addr=127.0.0.1")
for rule in "permitlisten 127.0.0.1:$listen" "permitopen$open" "maxsessions 0" "gatewayports no" "authenticationmethods publickey" "authorizedkeysfile $keys/%u" "allowtcpforwarding yes" "disableforwarding no"; do
  grep -Fxi -- "$rule" <<< "$effective" >/dev/null || { echo "Check failed: $rule"; false; }
done
systemctl reload ssh
trap - ERR
echo "$name ready"