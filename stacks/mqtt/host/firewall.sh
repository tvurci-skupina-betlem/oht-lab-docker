#!/bin/sh
set -eu
iptables -N OHT-MQTT 2>/dev/null || true
iptables -C OHT-MQTT -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN 2>/dev/null || iptables -I OHT-MQTT 1 -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
iptables -C OHT-MQTT -s 192.168.50.0/24 -j RETURN 2>/dev/null || iptables -A OHT-MQTT -s 192.168.50.0/24 -j RETURN
iptables -C OHT-MQTT -s 100.64.0.0/10 -j RETURN 2>/dev/null || iptables -A OHT-MQTT -s 100.64.0.0/10 -j RETURN
iptables -C OHT-MQTT -j DROP 2>/dev/null || iptables -A OHT-MQTT -j DROP
# 8883: MQTT over TLS. 8099: Zigbee2MQTT frontend (token protected, plain HTTP).
for port in 8883 8099; do
  rule="-p tcp -m conntrack --ctorigdst 192.168.50.205 --ctorigdstport $port -j OHT-MQTT"
  # shellcheck disable=SC2086 # rule is intentionally split into arguments
  iptables -C DOCKER-USER $rule 2>/dev/null || iptables -I DOCKER-USER 1 $rule
done
