#!/usr/bin/env bash
# Refuse to publish an APK that cannot update the existing stable installation.
set -euo pipefail
tools="${1:?Android build tools directory}"
old="${2:?Previous APK}"
new="${3:?Candidate APK}"

identity() {
  "$tools/aapt" dump badging "$1" | sed -n "s/^package: name='\([^']*\)' versionCode='\([0-9]*\)'.*/\1 \2/p"
}
signer() {
  "$tools/apksigner" verify --print-certs "$1" | sed -n 's/^Signer #[0-9]* certificate SHA-256 digest: //p' | sort
}
old_identity="$(identity "$old")"
new_identity="$(identity "$new")"
read -r old_package old_code <<< "$old_identity"
read -r new_package new_code <<< "$new_identity"
old_signer="$(signer "$old")"
new_signer="$(signer "$new")"

[[ "$old_package" == io.github.aksharghatole.signaldrift && "$new_package" == "$old_package" ]]
[[ "$old_code" =~ ^[0-9]+$ && "$new_code" =~ ^[0-9]+$ ]]
if [[ -z "$old_signer" || "$old_signer" != "$new_signer" ]]; then
  echo "::error::Signing certificate changed; refusing incompatible update."
  exit 1
fi
if (( new_code <= old_code )); then
  echo "::error::Version code did not increase; refusing stale update."
  exit 1
fi
echo "Upgrade compatible: $old_code -> $new_code, matching package and certificate."
