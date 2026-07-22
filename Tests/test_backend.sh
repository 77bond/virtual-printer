#!/bin/sh
set -eu

PROJECT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BACKEND="$PROJECT_DIR/work/build/virtual-pdf"
PACKET=$(mktemp /tmp/virtual-pdf-packet.XXXXXX)
DOCUMENT=$(mktemp /tmp/virtual-pdf-document.XXXXXX)
trap 'rm -f "$PACKET" "$DOCUMENT"' EXIT

printf '%%PDF-1.4\n%% test document\n' > "$DOCUMENT"
nc -l 127.0.0.1 19791 > "$PACKET" &
LISTENER_PID=$!
sleep 0.2
"$BACKEND" 1 tester "Backend Test" 1 "" "$DOCUMENT"
wait "$LISTENER_PID"

python3 -c 'import pathlib, struct, sys
p = pathlib.Path(sys.argv[1]).read_bytes()
assert p[:8] == b"VIRTPDF1"
n = struct.unpack(">I", p[8:12])[0]
assert p[12:12+n] == b"Backend Test"
assert p[12+n:].startswith(b"%PDF-")
print("backend protocol: ok")' "$PACKET"

: > "$PACKET"
nc -l 127.0.0.1 19791 > "$PACKET" &
LISTENER_PID=$!
sleep 0.2
printf '%%PDF-1.4\n%% stdin document\n' | "$BACKEND" 2 tester "Standard Input Test" 1 ""
wait "$LISTENER_PID"

python3 -c 'import pathlib, struct, sys
p = pathlib.Path(sys.argv[1]).read_bytes()
assert p[:8] == b"VIRTPDF1"
n = struct.unpack(">I", p[8:12])[0]
assert p[12:12+n] == b"Standard Input Test"
assert p[12+n:].startswith(b"%PDF-")
print("backend stdin protocol: ok")' "$PACKET"
