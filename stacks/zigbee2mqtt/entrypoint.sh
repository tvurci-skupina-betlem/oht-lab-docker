#!/bin/sh
# Fail closed: never let Zigbee2MQTT onboard or form a new network on the
# production coordinator, and never run alongside the HAOS add-on.
set -eu
data="${ZIGBEE2MQTT_DATA:-/app/data}"

fail() {
  echo "zigbee2mqtt: refusing to start: $1 (see stacks/zigbee2mqtt/README.md)" >&2
  exit 1
}

for f in configuration.yaml database.db coordinator_backup.json; do
  [ -s "$data/$f" ] || fail "$data/$f is missing; migrate the HAOS add-on data first"
done

# The network identity must come from the existing network.
if grep -Eq '^[[:space:]]*(network_key|pan_id|ext_pan_id):[[:space:]]*GENERATE' "$data/configuration.yaml"; then
  fail "configuration.yaml would generate a new network identity"
fi
grep -Eq '^[[:space:]]*network_key:' "$data/configuration.yaml" \
  || fail "configuration.yaml has no network_key"

# Created by the operator only after the HAOS add-on is stopped and its
# start-on-boot and watchdog are off. The coordinator accepts one client.
[ -f "$data/.haos-addon-disabled" ] \
  || fail "marker .haos-addon-disabled is missing; disable the HAOS add-on first"

exec docker-entrypoint.sh "$@"
