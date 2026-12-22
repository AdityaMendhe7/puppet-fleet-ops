#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
keydir=../.puppet-fleet-ops-lab-secrets
umask 077
if [[ -e "$keydir" || -e data/secrets.eyaml ]]; then
  echo "Keys or encrypted data already exist. Move them aside before regenerating." >&2
  exit 1
fi
mkdir "$keydir"
openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
  -subj '/CN=puppet-fleet-ops-lab'   -keyout "$keydir/private_key.pkcs7.pem" \
  -out "$keydir/public_key.pkcs7.pem" 2>/dev/null
ciphertext="$(printf '%s' 'training-only-placeholder' | \
  openssl smime -encrypt -binary -aes256 -outform DER "$keydir/public_key.pkcs7.pem" | \
  openssl base64 -A)"
printf '%s\n' '---' 'lookup_options:' '  profile::base::example_token:' '    convert_to: Sensitive' 'profile::base::example_token:' "  'ENC[PKCS7,${ciphertext}]'" > data/secrets.eyaml
echo "Created local keys and encrypted training data. Keep the sibling key directory out of Git."
