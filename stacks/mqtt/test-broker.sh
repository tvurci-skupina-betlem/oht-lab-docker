#!/bin/sh
set -eu
broker_pid=""
trap 'test -z "$broker_pid" || kill "$broker_pid" 2>/dev/null || true' EXIT HUP INT TERM
start() {
  /bin/sh /test/entrypoint.sh mosquitto -c /mosquitto/config/mosquitto.conf \
    >/tmp/broker.log 2>&1 &
  broker_pid=$!
  ready=false
  for attempt in 1 2 3 4 5 6 7 8 9 10; do
    if pub healthcheck test-health health/mosquitto ready; then ready=true; break; fi
    sleep 1
  done
  if [ "$ready" != true ]; then cat /tmp/broker.log; exit 1; fi
}
pub() {
  username="$1"; password="$2"; topic="$3"; payload="$4"
  shift 4
  timeout 5 mosquitto_pub -h mqtt.betlem.cloud -p 8883 \
    --cafile /mosquitto/certs/fullchain.pem -V mqttv5 -q 1 \
    -u "$username" -P "$password" -t "$topic" -m "$payload" "$@"
}
sub() {
  mosquitto_sub -h mqtt.betlem.cloud -p 8883 \
    --cafile /mosquitto/certs/fullchain.pem -V mqttv5 -W 3 -C 1 \
    -u "$1" -P "$2" -t "$3"
}
test -s /etc/ssl/certs/ca-certificates.crt
start
# CA trust alone must not bypass hostname verification.
if timeout 5 mosquitto_pub -h 127.0.0.1 -p 8883 \
  --cafile /mosquitto/certs/fullchain.pem -u healthcheck -P test-health \
  -q 1 -t health/mosquitto -n; then
  echo "FAIL: mismatched TLS hostname accepted"; exit 1
fi
pub zigbee2mqtt test-z2m zigbee2mqtt/test/state working -r
test "$(sub homeassistant test-ha zigbee2mqtt/test/state)" = working
pub zigbee2mqtt test-z2m homeassistant/sensor/test/config discovery -r
test "$(sub homeassistant test-ha homeassistant/sensor/test/config)" = discovery
pub homeassistant test-ha zigbee2mqtt/test/set control -r
test "$(sub zigbee2mqtt test-z2m zigbee2mqtt/test/set)" = control
pub frigate test-frigate frigate/test/state camera -r
test "$(sub homeassistant test-ha frigate/test/state)" = camera
# Denied writes must not replace the retained, valid state.
# Mosquitto 2.0 clients can return zero for a negative MQTT v5 PUBACK.
pub frigate test-frigate zigbee2mqtt/test/state forbidden >/tmp/denied-publish.log 2>&1 || true
grep -q 'Not authorized' /tmp/denied-publish.log
if sub frigate test-frigate homeassistant/sensor/test/config; then
  echo 'FAIL: Frigate discovery subscription accepted'; exit 1
fi
if pub healthcheck wrong-password health/mosquitto forbidden; then
  echo 'FAIL: wrong password accepted'; exit 1
fi
if timeout 5 mosquitto_pub -h mqtt.betlem.cloud -p 8883 \
  --cafile /mosquitto/certs/fullchain.pem -q 1 -t health/mosquitto -n; then
  echo 'FAIL: anonymous connection accepted'; exit 1
fi
test "$(sub homeassistant test-ha zigbee2mqtt/test/state)" = working
kill "$broker_pid"
wait "$broker_pid"
broker_pid=""
test -s /mosquitto/data/mosquitto.db
start
test "$(sub homeassistant test-ha zigbee2mqtt/test/state)" = working
test "$(stat -c %a /mosquitto/data/passwords)" = 600
test "$(stat -c %u /mosquitto/data/passwords)" = 1883
kill "$broker_pid"
wait "$broker_pid"
broker_pid=""
echo 'PASS: TLS, authentication, discovery, commands, ACL isolation, persistence and password ownership'
