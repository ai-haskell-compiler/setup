#!/usr/bin/env bash
# Install a released aihc executable on a GitHub Actions runner.
#
# Input: INPUT_AIHC_VERSION, "latest" or a version such as "1.0.0".
# Outputs: aihc-version, aihc-path, and cache-dir.
#
# The release file aihc-VERSION-TARGET.gz is the executable, compressed with
# gzip. It is not a tar archive. The SHA256SUMS file of the release gives the
# SHA-256 sum of each file.
set -euo pipefail

repo="https://github.com/ai-haskell-compiler/aihc"

fail() {
	echo "::error title=setup-aihc::$1"
	exit 1
}

case "${RUNNER_OS:-}/${RUNNER_ARCH:-}" in
Linux/X64) target="linux-amd64" ;;
macOS/ARM64) target="apple-arm64" ;;
*)
	fail "aihc has no release executable for ${RUNNER_OS:-unknown}/${RUNNER_ARCH:-unknown}. Use Linux/X64 or macOS/ARM64."
	;;
esac

version="${INPUT_AIHC_VERSION:-latest}"
if [ "$version" = "latest" ]; then
	# The latest release URL sends a redirect to the tag of the latest release.
	url="$(curl -fsSL --retry 3 -o /dev/null -w '%{url_effective}' "$repo/releases/latest")"
	version="${url##*/}"
fi
version="${version#v}"
if ! [[ "$version" =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
	fail "The aihc version \"$version\" is not valid. Use \"latest\" or a version such as \"1.0.0\"."
fi

dir="${RUNNER_TOOL_CACHE:-$RUNNER_TEMP}/aihc/$version/$target"
exe="$dir/aihc"

if [ -x "$exe" ]; then
	echo "Use aihc $version from the tool cache."
else
	tmp="$(mktemp -d "${RUNNER_TEMP:-/tmp}/aihc.XXXXXX")"
	trap 'rm -rf "$tmp"' EXIT
	name="aihc-$version-$target.gz"
	base="$repo/releases/download/v$version"
	echo "Download $base/$name"
	curl -fsSL --retry 3 -o "$tmp/$name" "$base/$name" ||
		fail "Cannot download aihc $version. Make sure that the release v$version exists."
	curl -fsSL --retry 3 -o "$tmp/SHA256SUMS" "$base/SHA256SUMS" ||
		fail "Cannot download the SHA256SUMS file of aihc $version."

	expected="$(awk -v file="$name" '$2 == file || $2 == "*" file {print $1}' "$tmp/SHA256SUMS")"
	if command -v sha256sum >/dev/null; then
		actual="$(sha256sum "$tmp/$name" | awk '{print $1}')"
	else
		actual="$(shasum -a 256 "$tmp/$name" | awk '{print $1}')"
	fi
	if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
		fail "The SHA-256 sum of $name is not correct. Expected \"$expected\", got \"$actual\"."
	fi

	mkdir -p "$dir"
	gzip -dc "$tmp/$name" >"$tmp/aihc"
	chmod 755 "$tmp/aihc"
	mv "$tmp/aihc" "$exe"
fi

reported="$("$exe" --version | head -n 1)"
if [ "$reported" != "aihc $version" ]; then
	fail "The installed executable reports \"$reported\", not \"aihc $version\"."
fi

if ! command -v clang >/dev/null; then
	echo "::warning title=setup-aihc::aihc uses clang to compile and link, and clang is not on the PATH."
fi

echo "$dir" >>"$GITHUB_PATH"
{
	echo "aihc-version=$version"
	echo "aihc-path=$exe"
	echo "cache-dir=${XDG_CACHE_HOME:-$HOME/.cache}/aihc"
} >>"$GITHUB_OUTPUT"
echo "Installed $reported at $exe"
