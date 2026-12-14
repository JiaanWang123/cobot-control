#!/usr/bin/env bash
set -Eeuo pipefail
DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/environment.sh"
exec /usr/bin/python3 "$DIR/control.py" stop cameras "$@"
