#!/usr/bin/env bash
#
# Upload a (large) file to gofile.io and print the download page.
#
# Usage:
#   ./scripts/upload-gofile.sh FILE [FOLDER_ID]
#
# Environment:
#   GOFILE_TOKEN  optional account token; anonymous uploads work without it
#                 (anonymous files expire sooner)
#
# CI: pass GOFILE_TOKEN from a repository secret.
#
set -euo pipefail

FILE="${1:?usage: upload-gofile.sh FILE [FOLDER_ID]}"
FOLDER="${2:-}"
[[ -f "$FILE" ]] || { echo "no such file: $FILE" >&2; exit 1; }

API="https://api.gofile.io"
TOKEN="${GOFILE_TOKEN:-}"

# Pick an upload server (gofile rotates them).
SERVER="$(curl -fsS "$API/servers" | python3 -c '
import sys, json
d = json.load(sys.stdin)
print(d["data"]["servers"][0]["name"])
')"
echo ">> gofile server: $SERVER" >&2

ARGS=(-fsS -F "file=@${FILE}")
if [[ -n "$TOKEN" ]]; then
  ARGS+=(-F "token=${TOKEN}")
fi
if [[ -n "$FOLDER" ]]; then
  ARGS+=(-F "folderId=${FOLDER}")
fi

RESP="$(curl "${ARGS[@]}" "https://${SERVER}.gofile.io/contents/uploadfile")"
echo "$RESP" | python3 -c '
import sys, json
d = json.load(sys.stdin)
if d.get("status") != "ok":
    print(json.dumps(d), file=sys.stderr)
    sys.exit(1)
print(d["data"]["downloadPage"])
'
