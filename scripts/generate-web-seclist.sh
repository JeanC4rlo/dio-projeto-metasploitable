#!/usr/bin/env bash
set -euo pipefail

USERS_FILE="/tmp/web-exploit/users.txt"
PASS_USERS_FILE="/tmp/web-exploit/passwords-with-users.txt"
OUT_MANGLED="/tmp/web-exploit/passwords-with-users-mangled.txt"
MAX_MANGLED="${MAX_MANGLED:-50000}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

SECLISTS_SMALL=(
  "/usr/share/seclists/Passwords/Common-Credentials/10-million-password-list-top-1000.txt"
  "/usr/share/seclists/Passwords/Common-Credentials/10-million-password-list-top-100.txt"
  "/usr/share/seclists/Passwords/Default-Credentials/default-passwords.csv"
)

: > "$TMP_DIR/raw.txt"
for src in "${SECLISTS_SMALL[@]}"; do
  if [[ -f "$src" ]]; then
    if [[ "$src" == *.csv ]]; then
      awk -F, 'NF>=2 {print $NF}' "$src" >> "$TMP_DIR/raw.txt"
    else
      cat "$src" >> "$TMP_DIR/raw.txt"
    fi
  fi
done

{
  tr -d '\r' < "$TMP_DIR/raw.txt"
  tr -d '\r' < "$USERS_FILE"
} | grep -v '^[[:space:]]*$' | sort -u > "$PASS_USERS_FILE"

john --wordlist="$PASS_USERS_FILE" --rules --stdout 2>/dev/null \
  | tr -d '\r' \
  | grep -v '^[[:space:]]*$' \
  | sort -u \
  | head -n "$MAX_MANGLED" > "$OUT_MANGLED"
  