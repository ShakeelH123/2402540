#!/usr/bin/env bash
# ---------------------------------------------------------------
#  Q2 - Generate a self-signed HTTPS certificate for https://127.0.0.1
#       and the HTTP Basic-Auth credential file for user "admin".
#
#  The generated files are already committed to this repository so
#  that "sudo docker-compose up" works out of the box. Run this only
#  if you want to regenerate them (e.g. after expiry).
#
#  Usage:  ./scripts/gen-certs.sh
# ---------------------------------------------------------------
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CERT_DIR="$ROOT/certs"
AUTH_DIR="$ROOT/auth"
ADMIN_USER="admin"
ADMIN_PASS="2402540@SIT.singaporetech.edu.sg"

mkdir -p "$CERT_DIR" "$AUTH_DIR"

echo "[*] Generating 2048-bit RSA key + self-signed X.509 certificate (825 days)..."
openssl req -x509 -nodes -newkey rsa:2048 -sha256 -days 825 \
  -keyout "$CERT_DIR/server.key" \
  -out    "$CERT_DIR/server.crt" \
  -config "$ROOT/scripts/openssl.cnf" \
  -extensions v3_req

echo "[*] Generating Diffie-Hellman parameters (2048-bit, this takes a moment)..."
openssl dhparam -out "$CERT_DIR/dhparam.pem" 2048

echo "[*] Generating htpasswd entry for user '$ADMIN_USER'..."
HASH="$(openssl passwd -apr1 "$ADMIN_PASS")"
printf '%s:%s\n' "$ADMIN_USER" "$HASH" > "$AUTH_DIR/.htpasswd"

chmod 644 "$CERT_DIR/server.crt" "$CERT_DIR/dhparam.pem" "$AUTH_DIR/.htpasswd"
chmod 600 "$CERT_DIR/server.key"

echo
echo "[+] Done."
openssl x509 -in "$CERT_DIR/server.crt" -noout -subject -dates -ext subjectAltName
