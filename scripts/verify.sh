#!/usr/bin/env bash
# ---------------------------------------------------------------
#  Verify the running stack (run in a second terminal after
#  "sudo docker-compose up").
#
#  Usage:  ./scripts/verify.sh
# ---------------------------------------------------------------
set -u

USER_NAME="admin"          # Q1 web-server basic auth
PASS="2402540@SIT.singaporetech.edu.sg"
pass=0; fail=0

ok()   { echo "  [ PASS ] $1"; pass=$((pass+1)); }
bad()  { echo "  [ FAIL ] $1"; fail=$((fail+1)); }

echo
echo "== Q1  Web server container + admin account =========================="
code=$(curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1/ || echo 000)
[ "$code" = "401" ] && ok "anonymous request is rejected (HTTP 401)" \
                    || bad "expected 401 for anonymous, got $code"

code=$(curl -sk -o /dev/null -w '%{http_code}' -u "$USER_NAME:$PASS" https://127.0.0.1/ || echo 000)
[ "$code" = "200" ] && ok "admin login succeeds (HTTP 200)" \
                    || bad "expected 200 for admin, got $code"

echo
echo "== Q2  Self-signed HTTPS certificate for https://127.0.0.1 =========="
if echo | openssl s_client -connect 127.0.0.1:443 -servername 127.0.0.1 2>/dev/null \
      | openssl x509 -noout -subject -issuer -dates -ext subjectAltName; then
  ok "certificate presented on port 443"
else
  bad "could not retrieve certificate from port 443"
fi

redir=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1/ || echo 000)
[ "$redir" = "301" ] && ok "port 80 redirects to HTTPS (301)" \
                     || bad "expected 301 on port 80, got $redir"

echo
echo "== Q3  Local git server ============================================="
code=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/ || echo 000)
[ "$code" = "200" ] && ok "git server web UI reachable on :3000" \
                    || bad "git server not reachable, got $code"

echo "  git identity configured in the container:"
docker exec sit_git git config --global user.name  2>/dev/null | sed 's/^/    user.name  = /'
docker exec sit_git git config --global user.email 2>/dev/null | sed 's/^/    user.email = /'

echo
echo "== Local repository ================================================="
git -C "$(dirname "$0")/.." log --oneline -n 5 2>/dev/null | sed 's/^/    /'
git -C "$(dirname "$0")/.." config user.name  | sed 's/^/    user.name  = /'
git -C "$(dirname "$0")/.." config user.email | sed 's/^/    user.email = /'

echo
echo "====================================================================="
echo "  passed: $pass   failed: $fail"
echo "====================================================================="
[ "$fail" -eq 0 ]
