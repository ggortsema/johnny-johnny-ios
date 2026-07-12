#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 YOUR_NATIVE_AUTH0_CLIENT_ID" >&2
  exit 64
fi

CLIENT_ID="$1"
if [[ -z "${CLIENT_ID//[[:space:]]/}" ]]; then
  echo "The Auth0 Client ID must not be blank." >&2
  exit 64
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLIST_PATH="$ROOT_DIR/JohnnyJohnny/Resources/Auth0.plist"

python3 - "$PLIST_PATH" "$CLIENT_ID" <<'PY'
import plistlib
import sys
from pathlib import Path

path = Path(sys.argv[1])
client_id = sys.argv[2].strip()
with path.open("rb") as handle:
    values = plistlib.load(handle)
values["ClientId"] = client_id
with path.open("wb") as handle:
    plistlib.dump(values, handle, sort_keys=False)
PY

CALLBACK='org.mycroftai.johnnyjohnny://dev-ude3gljkecu7ylzt.us.auth0.com/ios/org.mycroftai.johnnyjohnny/callback'

echo "Configured the public Auth0 Native Client ID in:"
echo "  $PLIST_PATH"
echo
echo "Register this exact value in both Allowed Callback URLs and Allowed Logout URLs:"
echo "  $CALLBACK"
echo
echo "No client secret belongs in the app."
