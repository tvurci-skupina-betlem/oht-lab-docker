#!/bin/sh
set -eu
lineage="${RENEWED_LINEAGE:-/etc/letsencrypt/live/mqtt.betlem.cloud}"
[ "$lineage" = /etc/letsencrypt/live/mqtt.betlem.cloud ] || exit 0
cert_key="$(openssl x509 -in "$lineage/fullchain.pem" -pubkey -noout | openssl sha256)"
private_key="$(openssl pkey -in "$lineage/privkey.pem" -pubout | openssl sha256)"
[ "$cert_key" = "$private_key" ]
openssl x509 -in "$lineage/fullchain.pem" -checkend 604800 -noout
install -m 644 -o root -g 1883 "$lineage/fullchain.pem" /opt/appdata/mqtt/tls/fullchain.pem.new
install -m 640 -o root -g 1883 "$lineage/privkey.pem" /opt/appdata/mqtt/tls/privkey.pem.new
mv /opt/appdata/mqtt/tls/fullchain.pem.new /opt/appdata/mqtt/tls/fullchain.pem
mv /opt/appdata/mqtt/tls/privkey.pem.new /opt/appdata/mqtt/tls/privkey.pem
if [ "$(docker inspect -f '{{.State.Running}}' mqtt 2>/dev/null || true)" = true ]; then
  docker kill --signal=HUP mqtt >/dev/null
fi
