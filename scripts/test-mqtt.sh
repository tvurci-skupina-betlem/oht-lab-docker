#!/bin/sh
# Isolated broker integration test: no published ports or real credentials.
set -eu
root="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
test_dir="$(mktemp -d)"
container="oht-mqtt-test-$$"
cleanup() {
  docker rm -f "$container" >/dev/null 2>&1 || true
  rm -f "$test_dir/fullchain.pem" "$test_dir/privkey.pem"
  rmdir "$test_dir"
}
trap cleanup EXIT HUP INT TERM
openssl req -x509 -newkey rsa:2048 -nodes -days 1 \
  -keyout "$test_dir/privkey.pem" -out "$test_dir/fullchain.pem" \
  -subj /CN=mqtt.betlem.cloud -addext subjectAltName=DNS:mqtt.betlem.cloud \
  >/dev/null 2>&1
chmod 755 "$test_dir"
chmod 644 "$test_dir/fullchain.pem"
chown 1883:1883 "$test_dir/privkey.pem"
chmod 600 "$test_dir/privkey.pem"
image="eclipse-mosquitto:2.0.22@sha256:81a6193ae693942a3231cd3ac52875b02b7e3a19da671b2fb4b55cc874c5b279"
docker run --rm --name "$container" --network none \
  --add-host mqtt.betlem.cloud:127.0.0.1 \
  --tmpfs /mosquitto/data \
  -v "$root/stacks/mqtt:/test:ro" \
  -v "$root/stacks/mqtt/config:/mosquitto/config:ro" \
  -v "$test_dir:/mosquitto/certs:ro" \
  -e MQTT_HOMEASSISTANT_PASSWORD=test-ha \
  -e MQTT_ZIGBEE2MQTT_PASSWORD=test-z2m \
  -e MQTT_FRIGATE_PASSWORD=test-frigate \
  -e MQTT_HEALTH_PASSWORD=test-health \
  --entrypoint /bin/sh "$image" /test/test-broker.sh
