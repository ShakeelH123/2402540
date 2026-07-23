#!/usr/bin/env bash
# ---------------------------------------------------------------
#  Verify the running stack (run after "sudo docker-compose up").
#  Usage:  ./scripts/verify.sh
# ---------------------------------------------------------------
set -u
GOOD="2402540@SIT.singaporetech.edu.sg"
pass=0; fail=0
ok()  { echo "  [ PASS ] $1"; pass=$((pass+1)); }
bad() { echo "  [ FAIL ] $1"; fail=$((fail+1)); }

JAR="$(mktemp)"
trap 'rm -f "$JAR"' EXIT

# Fetch a page and extract its CSRF token, keeping the session cookie.
csrf() {
  curl -sk -c "$JAR" -b "$JAR" "https://127.0.0.1$1" \
    | sed -n 's/.*name="csrf_token" value="\([^"]*\)".*/\1/p' | head -1
}

# POST a form with a valid CSRF token; echoes the HTTP status code.
form_post() {
  local path="$1" user="$2" pass="$3" token
  token="$(csrf /)"
  curl -sk -o /dev/null -w '%{http_code}' -c "$JAR" -b "$JAR" \
       --data-urlencode "csrf_token=$token" \
       --data-urlencode "username=$user" \
       --data-urlencode "password=$pass" \
       "https://127.0.0.1$path"
}

echo
echo "== Q2  Self-signed HTTPS on https://127.0.0.1 ======================="
echo | openssl s_client -connect 127.0.0.1:443 -servername 127.0.0.1 2>/dev/null \
  | openssl x509 -noout -subject -issuer -dates -ext subjectAltName \
  && ok "certificate served on port 443" || bad "no certificate on port 443"

echo
echo "== Q4a Home page with login form ===================================="
curl -sk https://127.0.0.1/ | grep -q 'name="password"' \
  && ok "home page serves the login form" || bad "login form not found"

echo
echo "== Q4c Backend password policy (C7 Level 1) ========================="
c=$(form_post /login admin short)
[ "$c" = "400" ] && ok "too short rejected, stays on home page" || bad "short password: got $c"

c=$(form_post /login admin password123)
[ "$c" = "400" ] && ok "common password rejected (NCSC 100k list)" || bad "common password: got $c"

c=$(form_post /login admin "$GOOD")
[ "$c" = "302" ] && ok "compliant password accepted, redirects to welcome" || bad "good password: got $c"

c=$(curl -sk -o /dev/null -w '%{http_code}' -d "username=admin&password=$GOOD" https://127.0.0.1/login)
[ "$c" = "400" ] && ok "post without a CSRF token is rejected" || bad "missing CSRF token: got $c"

echo
echo "== Q4e Common-password corpus loaded ================================"
n=$(docker exec sit_db psql -U appuser -d appdb -tAc "SELECT count(*) FROM common_passwords" 2>/dev/null)
[ "${n:-0}" -gt 99000 ] && ok "common_passwords holds $n rows" || bad "common_passwords holds '${n:-0}'"

echo
echo "== Q4i Account log table \"2402540\" =================================="
docker exec sit_db psql -U appuser -d appdb -c 'SELECT id, username, created_at FROM "2402540" ORDER BY id' 2>/dev/null \
  && ok "table 2402540 readable" || bad "cannot read table 2402540"

echo
echo "== Q3  Local git server ============================================="
c=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/ || echo 000)
[ "$c" = "200" ] && ok "git server reachable on :3000" || bad "git server returned $c"
docker exec sit_git git config --global user.name  2>/dev/null | sed 's/^/    user.name  = /'
docker exec sit_git git config --global user.email 2>/dev/null | sed 's/^/    user.email = /'

echo
echo "====================================================================="
echo "  passed: $pass   failed: $fail"
echo "====================================================================="
[ "$fail" -eq 0 ]
