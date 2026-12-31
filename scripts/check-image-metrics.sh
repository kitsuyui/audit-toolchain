#!/usr/bin/env sh

set -eu

print_usage() {
	cat <<'USAGE'
Usage: check-image-metrics.sh [IMAGE]

Validate that a built Docker image meets size and tool-inventory baselines.

Arguments:
  IMAGE    Docker image to inspect (default: audit-toolchain:ci)

Environment variables:
  AUDIT_TOOLCHAIN_MAX_IMAGE_SIZE_BYTES
      Maximum uncompressed image size in bytes (default: 2500000000 = 2.5 GB).
      The threshold follows the CI runner's Docker measurement, not Docker
      Desktop's compressed display size. Update in the same commit that causes
      a legitimate size change.
  AUDIT_TOOLCHAIN_EXPECTED_TOOLS_FILE
      TSV of the expected inventory, one `name<TAB>category` per line
      (default: scripts/expected-tools.tsv next to this script). The
      --list-tools name and category columns must match it exactly;
      version strings are not compared. Update it in the same commit that
      adds, removes, renames, or recategorizes a tool in the Dockerfile.

Exit codes:
  0   all checks passed
  1   a check failed (size exceeded, tool inventory mismatch, or internal error)
USAGE
}

case "${1:-}" in
--help | -h)
	print_usage
	exit 0
	;;
esac

image="${1:-audit-toolchain:ci}"
max_image_size_bytes="${AUDIT_TOOLCHAIN_MAX_IMAGE_SIZE_BYTES:-2500000000}"
script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
expected_tools_file="${AUDIT_TOOLCHAIN_EXPECTED_TOOLS_FILE:-$script_dir/expected-tools.tsv}"

is_unsigned_integer() {
	case "$1" in
	'' | *[!0-9]*) return 1 ;;
	*) return 0 ;;
	esac
}

image_size_bytes="$(docker image inspect "$image" --format '{{.Size}}')"
if ! is_unsigned_integer "$image_size_bytes"; then
	printf 'error: image size is not an integer: %s\n' "$image_size_bytes" >&2
	exit 1
fi

if ! is_unsigned_integer "$max_image_size_bytes"; then
	printf 'error: max image size is not an integer: %s\n' "$max_image_size_bytes" >&2
	exit 1
fi

if [ "$image_size_bytes" -gt "$max_image_size_bytes" ]; then
	printf 'error: image size %s exceeds max %s bytes\n' \
		"$image_size_bytes" "$max_image_size_bytes" >&2
	exit 1
fi

tool_list="$(docker run --rm "$image" --list-tools)" || {
	status="$?"
	printf 'error: failed to list tools from image %s (exit %s)\n' "$image" "$status" >&2
	exit "$status"
}
if [ ! -r "$expected_tools_file" ]; then
	printf 'error: expected tools file is not readable: %s\n' "$expected_tools_file" >&2
	exit 1
fi

# Compare name and category only; versions change with every dependency bump.
actual_inventory="$(printf '%s\n' "$tool_list" | awk -F'\t' 'NF { print $1 "\t" $3 }' | LC_ALL=C sort)"
expected_inventory="$(awk -F'\t' 'NF { print $1 "\t" $2 }' "$expected_tools_file" | LC_ALL=C sort)"

if [ "$actual_inventory" != "$expected_inventory" ]; then
	printf 'error: --list-tools inventory differs from %s (name<TAB>category)\n' \
		"$expected_tools_file" >&2
	printf '%s\n' "$expected_inventory" >"${TMPDIR:-/tmp}/.expected-inventory.$$"
	printf '%s\n' "$actual_inventory" | diff -u "${TMPDIR:-/tmp}/.expected-inventory.$$" - >&2 || true
	rm -f "${TMPDIR:-/tmp}/.expected-inventory.$$"
	exit 1
fi

tool_count="$(printf '%s\n' "$actual_inventory" | awk 'NF { count++ } END { print count + 0 }')"

printf 'image_size_bytes=%s max_image_size_bytes=%s\n' \
	"$image_size_bytes" "$max_image_size_bytes"
printf 'tool_count=%s inventory=matches %s\n' \
	"$tool_count" "$expected_tools_file"
