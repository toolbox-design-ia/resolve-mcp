#!/bin/sh
# Restarts the HTTP server when it stops answering.
#
# A Resolve scripting call that never returns (GenerateSpeech waiting for an answer that does not
# come) holds Python's GIL inside fusionscript: the whole server stops, also for requests that do not
# touch Resolve. Nothing inside the process can end that call, so this check runs from outside: once a
# minute (launchd), an unauthenticated POST that a healthy server answers with 401 at once. Three
# misses in a row (3 minutes: no single Resolve call should take that long) restart the service.
#
# Usage: resolve-mcp-vigia.sh <url> <launchd label>
URL="$1"; LABEL="$2"
FALLOS="${TMPDIR:-/tmp}/resolve-mcp-vigia.$LABEL"
code=$(curl -s -m 20 -o /dev/null -w '%{http_code}' -X POST "$URL" -H 'content-type: application/json' -d '{}')
if [ "$code" != "000" ]; then
  echo 0 > "$FALLOS"; exit 0
fi
n=$(( $(cat "$FALLOS" 2>/dev/null || echo 0) + 1 ))
echo "$n" > "$FALLOS"
echo "$(date '+%F %T') $URL did not answer ($n/3)"
if [ "$n" -ge 3 ]; then
  echo "$(date '+%F %T') restarting $LABEL"
  launchctl kickstart -k "gui/$(id -u)/$LABEL"
  echo 0 > "$FALLOS"
fi
