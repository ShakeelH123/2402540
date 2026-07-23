#!/bin/sh
# =====================================================================
#  Q7 - Set the SonarQube administrator password.
#
#  SonarQube ships with admin/admin. This side-car waits for the server
#  to come up and changes the password to the one required by the
#  assignment. It is idempotent: if the password has already been
#  changed, it verifies it and exits successfully.
# =====================================================================
set -u

URL="http://sonarqube:9000"
LOGIN="admin"
OLD="admin"
NEW="2402540@SIT.singaporetech.edu.sg"

echo "[sonar-init] waiting for SonarQube to report UP (this takes a while)..."
i=0
until curl -fsS "$URL/api/system/status" 2>/dev/null | grep -q '"status":"UP"'; do
    i=$((i + 1))
    if [ "$i" -gt 120 ]; then
        echo "[sonar-init] ERROR: SonarQube did not start in time." >&2
        exit 1
    fi
    sleep 5
done
echo "[sonar-init] SonarQube is UP."

if curl -fsS -u "$LOGIN:$NEW" "$URL/api/authentication/validate" 2>/dev/null | grep -q '"valid":true'; then
    echo "[sonar-init] administrator password is already set - nothing to do."
    exit 0
fi

echo "[sonar-init] changing the administrator password..."
if curl -fsS -u "$LOGIN:$OLD" -X POST "$URL/api/users/change_password" \
        --data-urlencode "login=$LOGIN" \
        --data-urlencode "previousPassword=$OLD" \
        --data-urlencode "password=$NEW" >/dev/null 2>&1; then
    echo "[sonar-init] password changed."
else
    echo "[sonar-init] ERROR: could not change the administrator password." >&2
    exit 1
fi

if curl -fsS -u "$LOGIN:$NEW" "$URL/api/authentication/validate" 2>/dev/null | grep -q '"valid":true'; then
    echo "[sonar-init] -----------------------------------------------"
    echo "[sonar-init]  SonarQube ready at https://127.0.0.1:9000/"
    echo "[sonar-init]  login    : $LOGIN"
    echo "[sonar-init]  password : $NEW"
    echo "[sonar-init] -----------------------------------------------"
else
    echo "[sonar-init] ERROR: verification failed after change." >&2
    exit 1
fi
