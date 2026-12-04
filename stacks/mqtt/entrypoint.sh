#!/bin/sh
set -eu
umask 077

# Fail closed: never fall back to an anonymous or unencrypted listener.
test -s /mosquitto/certs/fullchain.pem
test -s /mosquitto/certs/privkey.pem
mkdir -p /mosquitto/data
passwords="$(mktemp /mosquitto/data/passwords.XXXXXX)"
acl="$(mktemp /mosquitto/data/acl.XXXXXX)"
trap 'rm -f "$passwords" "$acl"' EXIT HUP INT TERM
mosquitto_passwd -b "$passwords" homeassistant "${MQTT_HOMEASSISTANT_PASSWORD:?required}"
mosquitto_passwd -b "$passwords" zigbee2mqtt "${MQTT_ZIGBEE2MQTT_PASSWORD:?required}"
mosquitto_passwd -b "$passwords" frigate "${MQTT_FRIGATE_PASSWORD:?required}"
mosquitto_passwd -b "$passwords" healthcheck "${MQTT_HEALTH_PASSWORD:?required}"
cat /mosquitto/config/acl > "$acl"
chown 1883:1883 /mosquitto/data "$passwords" "$acl"
chmod 700 /mosquitto/data
chmod 600 "$passwords" "$acl"
mv "$passwords" /mosquitto/data/passwords
mv "$acl" /mosquitto/data/acl
trap - EXIT HUP INT TERM
# Keep only the health credential needed by Docker's healthcheck environment.
unset MQTT_HOMEASSISTANT_PASSWORD MQTT_ZIGBEE2MQTT_PASSWORD MQTT_FRIGATE_PASSWORD
exec "$@"
