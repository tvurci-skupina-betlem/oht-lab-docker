#!/bin/sh
# Adds the OHT-LAB skin (custom.css) to the SearXNG "simple" theme, then
# starts the image's own entrypoint. Idempotent: safe on container restart.
# The skin is optional: if patching fails for any reason (template changed
# upstream, permissions), SearXNG still starts with the stock look.
set -u

BASE=/usr/local/searxng/searx/templates/simple/base.html
ANCHOR="filename='sxng-ltr.min.css'"
LINK="  <link rel=\"stylesheet\" href=\"{{ url_for('static', filename='custom.css') }}\" type=\"text/css\" media=\"screen\">"

patch_base() {
  set -e
  if grep -q "filename='custom.css'" "$BASE"; then
    echo "skin: custom.css already linked"
    return 0
  fi
  if ! grep -q "$ANCHOR" "$BASE"; then
    echo "skin: WARNING anchor not found in base.html, stock look" >&2
    return 0
  fi
  # Link right after the theme stylesheet, so the skin wins the cascade.
  awk -v anchor="$ANCHOR" -v link="$LINK" \
    '{ print } index($0, anchor) { print link }' "$BASE" > /tmp/base.html.skin
  # base.html belongs to searxng and the container has no CAP_DAC_OVERRIDE,
  # so root takes ownership (CAP_CHOWN), writes, and gives it back.
  owner=$(stat -c %u:%g "$BASE")
  chown 0:0 "$BASE"
  cat /tmp/base.html.skin > "$BASE"
  chown "$owner" "$BASE"
  rm -f /tmp/base.html.skin
  echo "skin: custom.css linked"
}

( patch_base ) || echo "skin: WARNING patch failed, stock look" >&2

exec /usr/local/searxng/entrypoint.sh "$@"
