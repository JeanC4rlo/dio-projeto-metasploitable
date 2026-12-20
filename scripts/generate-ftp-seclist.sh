#!/usr/bin/env bash
# Encerra em erro, variável indefinida ou falha em pipe.
set -euo pipefail

SECLISTS_FTP="/usr/share/seclists/Passwords/Default-Credentials/ftp-betterdefaultpasslist.txt"
USERS_FILE="/tmp/ftp-exploit/users.txt"
PASS_USERS_FILE="/tmp/ftp-exploit/passwords-with-users.txt"
OUT_MANGLED="/tmp/ftp-exploit/passwords-with-users-mangled.txt"

# Diretório temporário para evitar erros de seek/pipe no John.
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# Passo 1: Extrai senhas da SecLists e junta com os usuários.
awk -F: 'NF>=2 {sub(/^[^:]*:/, ""); if ($0 != "") print $0}' "$SECLISTS_FTP" \
  | tr -d '\r' \
  | sort -u > "$TMP_DIR/seclist-passwords.txt"

{
  cat "$TMP_DIR/seclist-passwords.txt"
  tr -d '\r' < "$USERS_FILE"
} | grep -v '^[[:space:]]*$' | sort -u > "$PASS_USERS_FILE"

# Passo 2: Aplica regras de mangling do John sobre senhas + usuários.
john --wordlist="$PASS_USERS_FILE" --rules --stdout 2>/dev/null \
  | tr -d '\r' \
  | grep -v '^[[:space:]]*$' \
  | sort -u > "$OUT_MANGLED"