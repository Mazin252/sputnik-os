#!/bin/bash
# Signs the UPDATE file of a release, on the computer that has the private key (never on GitHub, never in this repository).
#   sign-update.sh <UPDATE> <private key.pem> [public key.pem]      writes UPDATE.sig next to it and checks it
set -euo pipefail
pub=${3:-$(dirname "$0")/../rootfs/usr/share/sputnik/update-key.pem}; raw=$1.raw
openssl pkeyutl -sign -inkey "$2" -rawin -in "$1" -out "$raw"
openssl pkeyutl -verify -pubin -inkey "$pub" -rawin -in "$1" -sigfile "$raw" >/dev/null || { echo "this key does not belong to $pub" >&2; exit 1; }
{ base64 -w0 < "$raw"; echo; } > "$1.sig"; rm -f -- "${raw:?}"; echo "signed: $1.sig"
