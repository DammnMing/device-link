from scripts.home_tcp import relay, client

old = dict(network="tcp", auth_user=["t3"], outbound="t3-local", ip_cidr=["127.0.0.1/32"], port=[3773, 3774])
deny = dict(auth_user=["t3"], action="reject")
base = dict(route=dict(rules=[old, deny]), outbounds=[])
a = relay(base, "12700h.home")
b = relay(a, "1440f.home")
assert relay(b, "12700h.home") == b
assert b["route"]["rules"][2:] == [old, deny]
for rule in b["route"]["rules"][:2]:
    assert rule["network"] == "tcp" and rule["port"] == [3773, 6768]
    assert rule["override_address"] == "127.0.0.1" and rule["auth_user"] == ["t3"]
cfg = dict(proxies=[dict(name="T3-Relay", type="vless")], rules=["MATCH,DIRECT"])
client(cfg, ["12700h.home"])
client(cfg, ["12700h.home"])
assert cfg["rules"][2:] == ["DOMAIN,12700h.home,REJECT", "MATCH,DIRECT"]
restricted = dict(route=dict(rules=[old, dict(deny, port=[22])]), outbounds=[])
try:
    relay(restricted, "12700h.home")
except ValueError:
    pass
else:
    raise AssertionError("conditional deny is unsafe")
