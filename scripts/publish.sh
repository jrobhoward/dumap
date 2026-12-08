#!/usr/bin/env bash
# Publish the dumap crates to crates.io, then print the commands that tag
# the release.
#
# Usage:
#   scripts/publish.sh            publish
#   scripts/publish.sh --dry-run  package and verify, upload nothing
#
# Before running it:
#   - Commit the release (the workspace version in Cargo.toml and the
#     internal crates' version requirements, its CHANGELOG.md entry) and run
#     it from that commit; cargo refuses uncommitted changes.
#   - Log in with `cargo login`, using a crates.io token restricted to
#     dumap*, with the publish-new scope for a crate's first release and
#     publish-update after that.
#
# A crate whose version is already on crates.io is skipped, so after a
# failure, fix the cause and run the script again. The rest go to one `cargo
# publish -p … -p …`, which orders them by dependency, verifies each against
# the others' packages, and waits for each to reach the index before the
# next (cargo 1.90 or later).
#
# crates.io limits how fast one account publishes: about five new crates at
# once, then one every ten minutes. When a first release meets that limit,
# cargo stops with "You have published too many new crates"; wait for the
# time it gives and run the script again.
set -euo pipefail
shopt -s inherit_errexit

CRATES=(dumap-core dumap-layout dumap-gui dumap-cli dumap)

cd "$(dirname "$0")/.."

dry_run=false
case "${1:-}" in
    "") ;;
    --dry-run) dry_run=true ;;
    *)
        echo "usage: $0 [--dry-run]" >&2
        exit 2
        ;;
esac

# A package's version from `cargo metadata`, which needs no Cargo.lock.
# Each package's JSON object starts `{"name":…,"version":…`.
version_of() {
    local v
    v=$(cargo metadata --no-deps --format-version 1 |
        grep -o "\"name\":\"$1\",\"version\":\"[^\"]*\"" |
        sed 's/.*"version":"//; s/"$//' || true)
    if [ -z "$v" ]; then
        echo "no package named $1 in this workspace" >&2
        return 1
    fi
    echo "$v"
}

on_crates_io() {
    curl -fsS -o /dev/null -H "User-Agent: dumap-publish-script" \
        "https://crates.io/api/v1/crates/$1/$2" 2>/dev/null
}

version=$(version_of "${CRATES[0]}")

# `## [1.2.3]` or `## 1.2.3`, optionally followed by a date.
if ! grep -Eq "^## \[?${version//./\\.}\]?( |$)" CHANGELOG.md; then
    echo "CHANGELOG.md has no '## [$version]' entry; add it before publishing." >&2
    exit 1
fi

args=()
for crate in "${CRATES[@]}"; do
    v=$(version_of "$crate")
    if [ "$v" != "$version" ]; then
        echo "$crate is at $v, not $version; release them together." >&2
        exit 1
    fi
    if on_crates_io "$crate" "$v"; then
        echo "skip: $crate $v is already on crates.io"
    else
        args+=(-p "$crate")
    fi
done

if [ ${#args[@]} -eq 0 ]; then
    echo "Every crate is already published at $version; nothing to do."
    exit 0
fi

if $dry_run; then
    cargo publish --dry-run "${args[@]}"
    echo "Dry run passed for ${CRATES[*]} $version; nothing was uploaded."
    exit 0
fi

if ! cargo publish "${args[@]}"; then
    echo >&2
    echo "Publishing stopped. Crates uploaded so far stay published; fix the" >&2
    echo "cause (or wait out a rate limit) and run $0 again." >&2
    exit 1
fi

echo
echo "Published ${CRATES[*]} $version."
if git rev-parse -q --verify "refs/tags/v$version" >/dev/null; then
    echo "Tag v$version already exists; push it if it is not on GitHub yet:"
    echo "    git push origin v$version"
else
    echo "Tag the release:"
    echo "    git tag v$version && git push origin v$version"
fi
