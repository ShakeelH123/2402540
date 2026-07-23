#!/usr/bin/env bash
# ---------------------------------------------------------------
#  Q2 - Generate the self-signed HTTPS certificate for https://127.0.0.1
#
#  The certificate is already committed to this repository so that
#  "sudo docker-compose up" works out of the box. Run this only
#  if you want to regenerate them (e.g. after expiry).
#
#  Usage:  ./scripts/gen-certs.sh
# ---------------------------------------------------------------
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CERT_DIR="$ROOT/certs"

mkdir -p "$CERT_DIR"

echo "[*] Generating 2048-bit RSA key + self-signed X.509 certificate (825 days)..."
openssl req -x509 -nodes -newkey rsa:2048 -sha256 -days 825 \
  -keyout "$CERT_DIR/server.key" \
  -out    "$CERT_DIR/server.crt" \
  -config "$ROOT/scripts/openssl.cnf" \
  -extensions v3_req

chmod 644 "$CERT_DIR/server.crt"
chmod 600 "$CERT_DIR/server.key"

echo
echo "[+] Done."
openssl x509 -in "$CERT_DIR/server.crt" -noout -subject -dates -ext subjectAltName
