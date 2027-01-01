#!/usr/bin/env bash
# Windows desktop only.
# Builds the Windows release and packs it into
# dist/<app_name>-<version>-windows.zip, with USER_MANUAL.md and
# RELEASE_NOTES.md (copy of docs/release-notes/<version>.md) at the zip root.
# Does not touch pubspec.yaml, commit or tag: that is the job of /release.
# Stops before building if <version> is already tagged (published) or does not
# match pubspec.yaml, so a published zip is never overwritten. Also stops if
# the tag lookup itself fails.
# Usage: bash tool/release.sh <version>    e.g. bash tool/release.sh 1.1.0
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() {
  echo "release.sh: $1" >&2
  exit 1
}

if [ "$#" -ne 1 ] || [ -z "$1" ]; then
  echo 'Usage: bash tool/release.sh <version>    e.g. 1.1.0' >&2
  exit 2
fi
version=$1
if ! [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  fail "version must look like A.B.C, got '$version'"
fi

pubspec_version=$(sed -n 's/^version:[[:space:]]*\([^+[:space:]]*\).*/\1/p' \
  pubspec.yaml | head -n 1)
[ "$pubspec_version" = "$version" ] ||
  fail "version $version does not match pubspec.yaml ($pubspec_version); bump pubspec.yaml first"

tag=<app_name>-v$version
# Only exit status 1 continues: no such tag, but also a broken tag ref, which git
# merely warns about ("ignoring broken ref"). Others (128: not a git
# repository, dubious ownership; 127: no git) stop here.
tag_status=0
git rev-parse -q --verify "refs/tags/$tag" >/dev/null || tag_status=$?
case $tag_status in
  0) fail "tag $tag already exists: $version is released, its zip must not change" ;;
  1) ;;
  *) fail "cannot check git tags (git rev-parse exit status $tag_status)" ;;
esac

release_notes=docs/release-notes/$version.md
user_manual=docs/USER_MANUAL.md
[ -f "$release_notes" ] ||
  fail "$release_notes not found; write the release note before building"
[ -f "$user_manual" ] || fail "$user_manual not found"

if command -v fvm >/dev/null 2>&1; then
  fvm=fvm
elif command -v fvm.bat >/dev/null 2>&1; then
  fvm=fvm.bat
else
  echo 'release.sh: neither fvm nor fvm.bat found on PATH' >&2
  exit 127
fi
# Windows' own bsdtar writes zip entries with '/' separators; Compress-Archive
# of Windows PowerShell 5.1 writes '\', which breaks non-Windows unzip tools.
# Git Bash's own tar comes first on PATH and cannot write zip.
win_tar="$(cygpath -u "${SYSTEMROOT:-C:\\Windows}")/System32/tar.exe"
[ -x "$win_tar" ] || fail "$win_tar not found (needed to write the zip)"

build_dir=build/windows/x64/runner/Release
# flutter build only adds files, so leftovers of an older build would be packed.
rm -rf "$build_dir"

echo '==> Build: flutter build windows --release'
"$fvm" flutter build windows --release

[ -f "$build_dir/<app_name>.exe" ] ||
  fail "$build_dir/<app_name>.exe not found after build"

# Stage the zip content in a temp dir so build/ and docs/ stay untouched.
zip=dist/<app_name>-$version-windows.zip
# Pack under a temporary name: a failed pack leaves neither a half-written
# file under the final name nor a deleted older zip.
partial=$zip.partial
staging=$(mktemp -d)
trap 'rm -rf "$staging"; rm -f "$partial"' EXIT
mkdir -p dist
cp -R "$build_dir"/. "$staging"/
cp "$user_manual" "$staging/USER_MANUAL.md"
cp "$release_notes" "$staging/RELEASE_NOTES.md"

echo "==> Pack: $zip"
rm -f "$partial"
mapfile -t entries < <(ls -A "$staging")
# --format zip, not -a: -a picks the format from the .partial suffix.
"$win_tar" --format zip -c -f "$(cygpath -w "$PWD/$partial")" \
  -C "$(cygpath -w "$staging")" "${entries[@]}"
[ -s "$partial" ] || fail "$partial was not created"
mv -f "$partial" "$zip"

size=$(wc -c <"$zip" | tr -d ' ')
echo
echo "Release package: $(cygpath -w "$PWD/$zip")"
echo "Size: $size bytes"
