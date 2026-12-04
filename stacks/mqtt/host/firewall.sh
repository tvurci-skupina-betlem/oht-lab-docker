#!/bin/sh
set -eu
iptables -N OHT-MQTT 2>/dev/null || true
iptables -C OHT-MQTT -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN 2>/dev/null || iptables -I OHT-MQTT 1 -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
iptables -C OHT-MQTT -s 192.168.50.0/24 -j RETURN 2>/dev/null || iptables -A OHT-MQTT -s 192.168.50.0/24 -j RETURN
iptables -C OHT-MQTT -s 100.64.0.0/10 -j RETURN 2>/dev/null || iptables -A OHT-MQTT -s 100.64.0.0/10 -j RETURN
iptables -C OHT-MQTT -j DROP 2>/dev/null || iptables -A OHT-MQTT -j DROP
iptables -C DOCKER-USER -p tcp -m conntrack --ctorigdst 192.168.50.205 --ctorigdstport 8883 -j OHT-MQTT 2>/dev/null || iptables -I DOCKER-USER 1 -p tcp -m conntrack --ctorigdst 192.168.50.205 --ctorigdstport 8883 -j OHT-MQTT
