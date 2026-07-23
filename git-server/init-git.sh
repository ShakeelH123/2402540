#!/bin/sh
# =====================================================================
#  Q3 - Provision the local git server (Gitea)
#
#  Creates the administrator account and sets the git identity:
#     Display name : Muhammad Shakeel Haikel Bin Muhammad Sani
#     Login        : sitadmin   (Gitea reserves the literal name "admin")
#     Email        : 2402540@SIT.singaporetech.edu.sg
#
#  Runs once as a side-car container against the shared /data volume.
#  Exits non-zero if the account could not be created or verified.
# =====================================================================
set -u

CONF="/data/gitea/conf/app.ini"
LOGIN="sitadmin"
FULL_NAME="Muhammad Shakeel Haikel Bin Muhammad Sani"
EMAIL="2402540@SIT.singaporetech.edu.sg"
PASSWORD="2402540@SIT.singaporetech.edu.sg"
API="http://git-server:3000"

export GITEA_WORK_DIR="/data/gitea"
export GITEA_CUSTOM="/data/gitea"

# ---- 1. wait for the config file the main container writes -----------
echo "[git-init] waiting for Gitea configuration..."
i=0
while [ ! -f "$CONF" ]; do
    i=$((i + 1))
    if [ "$i" -gt 90 ]; then
        echo "[git-init] ERROR: $CONF never appeared." >&2
        exit 1
    fi
    sleep 2
done

# ---- 2. wait until the web service actually answers -------------------
echo "[git-init] waiting for Gitea to answer on $API ..."
i=0
until curl -fsS "$API/api/healthz" >/dev/null 2>&1; do
    i=$((i + 1))
    if [ "$i" -gt 60 ]; then
        echo "[git-init] ERROR: Gitea did not become healthy in time." >&2
        exit 1
    fi
    sleep 5
done
echo "[git-init] Gitea is healthy."

# ---- 3. create the administrator account (idempotent) -----------------
if gitea --config "$CONF" admin user list 2>/dev/null | awk 'NR>1 {print $2}' | grep -qx "$LOGIN"; then
    echo "[git-init] account '$LOGIN' already exists - skipping creation."
else
    echo "[git-init] creating administrator account '$LOGIN' ..."
    if ! gitea --config "$CONF" admin user create \
             --username "$LOGIN" \
             --password "$PASSWORD" \
             --email    "$EMAIL" \
             --admin \
             --must-change-password=false; then
        echo "[git-init] ERROR: could not create the administrator account." >&2
        exit 1
    fi
fi

# ---- 4. verify it really is there ------------------------------------
if ! gitea --config "$CONF" admin user list 2>/dev/null | awk 'NR>1 {print $2}' | grep -qx "$LOGIN"; then
    echo "[git-init] ERROR: account '$LOGIN' is missing after creation." >&2
    exit 1
fi
echo "[git-init] verified - registered accounts:"
gitea --config "$CONF" admin user list 2>/dev/null | sed 's/^/[git-init]   /'

# ---- 5. set the display name (full name) via the API ------------------
echo "[git-init] setting display name to '$FULL_NAME' ..."
curl -fsS -X PATCH "$API/api/v1/user/settings" \
     -u "${LOGIN}:${PASSWORD}" \
     -H "Content-Type: application/json" \
     -d "{\"full_name\":\"${FULL_NAME}\"}" >/dev/null 2>&1 \
  && echo "[git-init] display name set." \
  || echo "[git-init] WARNING: could not set display name (non-fatal)."

# ---- 6. global git identity inside the server -------------------------
git config --global user.name  "$FULL_NAME"
git config --global user.email "$EMAIL"
git config --global init.defaultBranch main
git config --global --add safe.directory '*'

echo "[git-init] ------------------------------------------------------"
echo "[git-init]  Gitea ready at http://127.0.0.1:3000/"
echo "[git-init]  login      : $LOGIN"
echo "[git-init]  password   : $PASSWORD"
echo "[git-init]  user.name  : $(git config --global user.name)"
echo "[git-init]  user.email : $(git config --global user.email)"
echo "[git-init] ------------------------------------------------------"
