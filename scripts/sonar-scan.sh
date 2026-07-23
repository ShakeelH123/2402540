#!/usr/bin/env bash
# ---------------------------------------------------------------
#  Q8 - Run a SonarQube analysis of the Q4 web application against
#       the SonarQube instance running in docker-compose.
#
#  Usage:  ./scripts/sonar-scan.sh
# ---------------------------------------------------------------
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

USER_NAME="admin"
PASSWORD="2402540@SIT.singaporetech.edu.sg"
HOST="https://127.0.0.1:9000"

echo "[*] waiting for SonarQube..."
until curl -fsSk "$HOST/api/system/status" | grep -q '"status":"UP"'; do sleep 5; done

echo "[*] generating an analysis token..."
NAME="scan-$(date +%s)"
TOKEN=$(curl -fsSk -u "$USER_NAME:$PASSWORD" -X POST \
        "$HOST/api/user_tokens/generate" --data-urlencode "name=$NAME" \
        | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')

if [ -z "$TOKEN" ]; then
  echo "[!] could not generate a token" >&2
  exit 1
fi

echo "[*] running the scanner..."
docker run --rm --network sit_network \
  -v "$ROOT:/usr/src" \
  -e SONAR_HOST_URL="http://sonarqube:9000" \
  -e SONAR_TOKEN="$TOKEN" \
  sonarsource/sonar-scanner-cli

echo
echo "[+] Analysis submitted - open $HOST/dashboard?id=2402540-webapp"
