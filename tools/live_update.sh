#!/usr/bin/env bash
# Small updates (.pck) on Cloudflare R2. Used by ios.yml and update.yml; scripts/live_boot.gd explains the game side.
#   prepare              writes the address and build number into project.godot (before exporting the IPA)
#   base <pck>           saves the .pck of the IPA: updates are compared with it
#   fetch <dir>          downloads the .pck and details of the latest IPA
#   sign <dir> <pck> <n> <ver> <build>   creates latest.json and latest.sig
#   publish <dir> <build>                uploads the update and checks it over the internet
set -euo pipefail
SITE="${UPDATE_SITE:-https://ps-updates.offlift.app}"
PUB="$(dirname "$0")/update_key.pub.pem"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

die() { echo "::error::$1"; exit 1; }

key() {
	[ -n "${UPDATE_SIGNING_KEY:-}" ] || die "The secret UPDATE_SIGNING_KEY is missing"
	(umask 077; printf '%s' "$UPDATE_SIGNING_KEY" | tr -d ' \r\n' | openssl base64 -d -A | openssl pkey -inform DER -out "$TMP/key.pem" 2>/dev/null) || die "UPDATE_SIGNING_KEY is not a valid key: paste the whole text again"
	openssl pkey -in "$TMP/key.pem" -pubout -out "$TMP/pub.pem"
	diff -q <(grep -v -- '---' "$TMP/pub.pem" | tr -d '\n') <(grep -v -- '---' "$PUB" | tr -d '\n') >/dev/null || die "UPDATE_SIGNING_KEY does not belong to tools/update_key.pub.pem"
}

# Folder name that cannot be guessed, derived from the key (the key cannot be worked out from it)
folder() {
	local f
	f=$(printf 'folder:%s' "$(printf '%s' "$UPDATE_SIGNING_KEY" | tr -d ' \r\n')" | openssl dgst -sha256 | sed 's/.*= *//' | cut -c1-40)
	[ -z "${GITHUB_ACTIONS:-}" ] || echo "::add-mask::$f" >&2
	printf '%s' "$f"
}

r2() {
	for v in R2_ACCOUNT_ID R2_BUCKET R2_ACCESS_KEY_ID R2_SECRET_ACCESS_KEY; do
		[ -n "${!v:-}" ] || die "The secret $v is missing"
	done
	AWS_ACCESS_KEY_ID="$R2_ACCESS_KEY_ID" AWS_SECRET_ACCESS_KEY="$R2_SECRET_ACCESS_KEY" AWS_DEFAULT_REGION=auto \
	AWS_REQUEST_CHECKSUM_CALCULATION=when_required AWS_RESPONSE_CHECKSUM_VALIDATION=when_required \
		aws s3 cp --only-show-errors --endpoint-url "${R2_ENDPOINT:-https://$R2_ACCOUNT_ID.r2.cloudflarestorage.com}" "$@"
}

sha() { openssl dgst -sha256 "$1" | sed 's/.*= *//'; }

cmd="$1"; shift
key
DIR="$(folder)"
case "$cmd" in
prepare)
	build=$(perl -ne 'if (/^\[preset\.\d+\]/) {$i=0} $i=1 if /^name="iOS"/; print $1 if /^application\/version="([^"]+)"/' export_presets.cfg)
	[ -n "$build" ] || die "No build number in export_presets.cfg"
	U="$SITE/$DIR" B="$build" perl -pi -e 's/^(config\/version=.*)$/$1\nconfig\/update_url="$ENV{U}"\nconfig\/update_base="$ENV{B}"/' project.godot
	grep -q "^config/update_base=\"$build\"" project.godot || die "Could not write the update settings"
	echo "Updates on for build $build"
	;;
base)
	build=$(perl -ne 'print $1 if /^config\/update_base="([^"]+)"/' project.godot)
	ver=$(perl -ne 'print $1 if /^config\/version="([^"]+)"/' project.godot)
	[ -n "$build" ] || die "Run prepare before exporting"
	printf '{"build":"%s","ver":"%s","commit":"%s","godot":"%s"}\n' "$build" "$ver" "$(git rev-parse HEAD)" "$GODOT_VERSION" > "$TMP/base.json"
	r2 "$1" "s3://$R2_BUCKET/$DIR/base/$build.pck"
	r2 --cache-control no-store --content-type application/json "$TMP/base.json" "s3://$R2_BUCKET/$DIR/base/$build.json"
	r2 --cache-control no-store --content-type application/json "$TMP/base.json" "s3://$R2_BUCKET/$DIR/base/current.json"
	echo "Saved build $build as the base for updates"
	;;
fetch)
	mkdir -p "$1"
	r2 "s3://$R2_BUCKET/$DIR/base/${BASE_BUILD:-current}.json" "$1/base.json" || die "No IPA with the updater found: build the IPA first"
	r2 "s3://$R2_BUCKET/$DIR/base/$(jq -r .build "$1/base.json").pck" "$1/base.pck"
	cat "$1/base.json"
	;;
sign)
	dir="$1"; pck="$2"; n="$3"; ver="$4"; build="$5"
	mkdir -p "$dir"
	cp "$pck" "$dir/update-$n.pck"
	printf '{"n":%d,"ver":"%s","base":"%s","file":"update-%d.pck","size":%d,"sha256":"%s"}' "$n" "$ver" "$build" "$n" "$(wc -c < "$pck")" "$(sha "$pck")" > "$dir/latest.json"
	openssl dgst -sha256 -sign "$TMP/key.pem" -out "$dir/latest.sig" "$dir/latest.json"
	openssl dgst -sha256 -verify "$PUB" -signature "$dir/latest.sig" "$dir/latest.json" >/dev/null || die "The signature does not check out"
	;;
publish)
	dir="$1"; build="$2"; to="s3://$R2_BUCKET/$DIR/$build"
	file=$(jq -r .file "$dir/latest.json")
	r2 --cache-control 'public, max-age=31536000' --content-type application/octet-stream "$dir/$file" "$to/$file"
	# The notice goes last: if anything fails before it, the game never sees the update
	r2 --cache-control no-store --content-type application/octet-stream "$dir/latest.sig" "$to/latest.sig"
	r2 --cache-control no-store --content-type application/json "$dir/latest.json" "$to/latest.json"
	for f in latest.json latest.sig "$file"; do
		curl -fsSL --retry 4 --retry-all-errors -o "$TMP/got" "$SITE/$DIR/$build/$f?t=$(date +%s)" || die "$f is uploaded but cannot be read from $SITE: is the bucket's custom domain active?"
		cmp -s "$TMP/got" "$dir/$f" || die "$f read from $SITE is not the file that was uploaded"
	done
	echo "Online and checked"
	;;
*) die "Unknown command $cmd" ;;
esac
