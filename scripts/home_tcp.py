"""Generate restricted home TCP routes. Never print subscription credentials."""
import copy
import json
import sys
from pathlib import Path

DEVICES = {"12700h.home": 23774, "1440f.home": 23773}
PORTS = (3773, 6768)


def relay(config, host):
    data = copy.deepcopy(config)
    rules = data["route"]["rules"]
    old, deny = [r for r in rules if not r.get("outbound", "").startswith("home-")][:2]
    users = old["auth_user"]
    if not (users and deny == {"auth_user": users, "action": "reject"}
            and old.get("network") in ("tcp", ["tcp"]) and old["outbound"] == "t3-local" and old["ip_cidr"] == ["127.0.0.1/32"]
            and sorted(old["port"]) == [3773, 3774]):
        raise ValueError("unexpected relay policy")
    tag = "home-" + host.split(".")[0]
    outbound = dict(type="socks", tag=tag, server="127.0.0.1",
                    server_port=DEVICES[host], version="5", network="tcp")
    rule = dict(auth_user=users, network="tcp", domain=[host], port=list(PORTS),
                action="route", outbound=tag, override_address="127.0.0.1")
    if any(o["tag"] == tag for o in data["outbounds"]):
        if outbound not in data["outbounds"] or rule not in rules:
            raise ValueError("conflicting home route")
        return data
    data["outbounds"].append(outbound)
    rules.insert(0, rule)
    return data


def client(data, hosts):
    if len([p for p in data["proxies"] if p["name"] == "T3-Relay"
            and p["type"] == "vless"]) != 1:
        raise ValueError("expected one T3-Relay")
    prefix = []
    for host in hosts:
        if host not in DEVICES:
            raise ValueError("unknown host")
        for port in PORTS:
            prefix.append(f"AND,((DOMAIN,{host}),(NETWORK,TCP),(DST-PORT,{port})),T3-Relay")
        prefix.append(f"DOMAIN,{host},REJECT")
    data["rules"] = prefix + [r for r in data["rules"] if r not in prefix]
    return data


if __name__ == "__main__":
    mode, src, dest, *hosts = sys.argv[1:]
    if not hosts or not set(hosts) <= DEVICES.keys():
        raise SystemExit("specify known devices")
    raw = Path(src).read_text(encoding="utf-8")
    if mode == "relay":
        data = json.loads(raw)
        for host in hosts:
            data = relay(data, host)
        result = json.dumps(data, indent=2, ensure_ascii=False)
    elif mode == "client":
        import yaml
        result = yaml.safe_dump(client(yaml.safe_load(raw), hosts), allow_unicode=True, sort_keys=False)
    else:
        raise SystemExit("expected relay or client")
    with open(dest, "x", encoding="utf-8") as out:
        out.write(result)
