#!/usr/bin/env bash
# ---------------------------------------------------------------
#  Push this repository into the local git server running in the
#  docker-compose stack (Gitea on http://127.0.0.1:3000).
#
#  Usage:  ./scripts/push-to-local-git.sh
# ---------------------------------------------------------------
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

LOGIN="sitadmin"
PASS="2402540@SIT.singaporetech.edu.sg"
FULL_NAME="Muhammad Shakeel Haikel Bin Muhammad Sani"
EMAIL="2402540@SIT.singaporetech.edu.sg"
REPO="2402540"

# URL-encode the '@' in the password so it can go into the remote URL
PASS_ENC="${PASS//@/%40}"

git config user.name  "$FULL_NAME"
git config user.email "$EMAIL"

echo "[*] creating repository '$REPO' on the local git server..."
curl -sf -u "${LOGIN}:${PASS}" \
     -X POST "http://127.0.0.1:3000/api/v1/user/repos" \
     -H "Content-Type: application/json" \
     -d "{\"name\":\"${REPO}\",\"private\":false,\"default_branch\":\"main\"}" >/dev/null \
  && echo "[+] repository created." \
  || echo "[!] repository may already exist - continuing."

REMOTE="http://${LOGIN}:${PASS_ENC}@127.0.0.1:3000/${LOGIN}/${REPO}.git"
git remote remove local 2>/dev/null || true
git remote add local "$REMOTE"

echo "[*] pushing..."
git push -u local "$(git rev-parse --abbrev-ref HEAD)"

echo
echo "[+] Done - browse it at http://127.0.0.1:3000/${LOGIN}/${REPO}"
