#!/usr/bin/env bash
# Test the upgrade gate with deterministic Android tooling output.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/aapt" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
# Fixture format: package version signer.
read -r package version signer < "$3"
printf "package: name='%s' versionCode='%s' versionName='0.1.0'\n" "$package" "$version"
EOF
cat > "$tmp/apksigner" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
read -r package version signer < "$3"
printf 'Signer #1 certificate SHA-256 digest: %s\n' "$signer"
EOF
chmod +x "$tmp/aapt" "$tmp/apksigner"
package=io.github.aksharghatole.signaldrift
printf '%s\n' "$package 1001 abc" > "$tmp/old.apk"
printf '%s\n' "$package 1002 abc" > "$tmp/good.apk"
printf '%s\n' "$package 1001 abc" > "$tmp/stale.apk"
printf '%s\n' "$package 1000 abc" > "$tmp/downgrade.apk"
printf '%s\n' "$package 1002 def" > "$tmp/wrong-signer.apk"
printf '%s\n' "$package.ci 1002 abc" > "$tmp/wrong-package.apk"
bash "$root/scripts/verify-android-upgrade.sh" "$tmp" "$tmp/old.apk" "$tmp/good.apk"
for invalid in stale downgrade wrong-signer wrong-package; do
  if bash "$root/scripts/verify-android-upgrade.sh" "$tmp" "$tmp/old.apk" "$tmp/$invalid.apk"; then
    echo "Unexpectedly accepted $invalid"
    exit 1
  fi
done
echo "All Android upgrade guard tests passed."
