#!/bin/sh
# =====================================================================
#  Q3 - Provision the local git server (Gitea)
#
#  Creates the administrator account and sets the git identity:
#     Username : Muhammad Shakeel Haikel Bin Muhammad Sani  (full name)
#     Login    : admin
#     Email    : 2402540@SIT.singaporetech.edu.sg
#
#  Runs once as a side-car container against the shared /data volume.
# =====================================================================
set -u

CONF="/data/gitea/conf/app.ini"
LOGIN="admin"
FULL_NAME="Muhammad Shakeel Haikel Bin Muhammad Sani"
EMAIL="2402540@SIT.singaporetech.edu.sg"
PASSWORD="2402540@SIT.singaporetech.edu.sg"

export GITEA_WORK_DIR="/data/gitea"
export GITEA_CUSTOM="/data/gitea"

echo "[git-init] waiting for Gitea to initialise..."
i=0
while [ ! -f "$CONF" ]; do
    i=$((i + 1))
    if [ "$i" -gt 90 ]; then
        echo "[git-init] ERROR: $CONF never appeared - aborting." >&2
        exit 0
    fi
    sleep 2
done

# Give the main container time to finish DB migrations before we touch SQLite.
sleep 15

echo "[git-init] creating administrator account '$LOGIN' ..."
gitea --config "$CONF" admin user create \
      --username "$LOGIN" \
      --password "$PASSWORD" \
      --email    "$EMAIL" \
      --admin \
      --must-change-password=false \
  && echo "[git-init] admin account created." \
  || echo "[git-init] admin account already exists - skipping."

echo "[git-init] setting display name ..."
gitea --config "$CONF" admin user change-password \
      --username "$LOGIN" --password "$PASSWORD" >/dev/null 2>&1 || true

# ---- Bare repository the assignment repo can be pushed into ----------
BARE="/data/git/repositories/${LOGIN}/2402540.git"
if [ ! -d "$BARE" ]; then
    echo "[git-init] creating bare repository $BARE ..."
    mkdir -p "$BARE"
    git init --bare --initial-branch=main "$BARE" >/dev/null 2>&1 || git init --bare "$BARE" >/dev/null 2>&1
fi

# ---- Global git identity inside the server container -----------------
git config --global user.name  "$FULL_NAME"
git config --global user.email "$EMAIL"
git config --global init.defaultBranch main
git config --global --add safe.directory '*'

echo "[git-init] ------------------------------------------------------"
echo "[git-init]  Gitea ready at http://127.0.0.1:3000/"
echo "[git-init]  login    : $LOGIN"
echo "[git-init]  password : $PASSWORD"
echo "[git-init]  user.name : $FULL_NAME"
echo "[git-init]  user.email: $EMAIL"
echo "[git-init] ------------------------------------------------------"
