#!/bin/bash

set -e

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <version>" >&2
    exit 1
fi

version="$1"
if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Error: Version must be in format X.Y.Z" >&2
    exit 1
fi

cd "$(dirname "$0")"
temp_file=$(mktemp)
trap 'rm -f "$temp_file"' EXIT

release_url="https://github.com/nicklockwood/Expression/releases/tag/$version"
heading="## [$version]($release_url)"
if ! grep -Fq "$heading (" CHANGELOG.md; then
    echo "Updating CHANGELOG.md..."
    {
        head -n 2 CHANGELOG.md
        printf '%s (%s)\n\n- TODO\n\n' "$heading" "$(date +%F)"
        tail -n +3 CHANGELOG.md
    } > "$temp_file"
    cat "$temp_file" > CHANGELOG.md
fi

update_version() {
    sed -E "$1" "$2" > "$temp_file"
    cat "$temp_file" > "$2"
}

echo "Updating version metadata..."
update_version "s/(MARKETING_VERSION = )[0-9.]+;/\1$version;/" Expression.xcodeproj/project.pbxproj
update_version "s/^( *\"(version|tag)\": \")[0-9.]+\"/\1$version\"/" Expression.podspec.json
for source in Sources/Expression.swift Sources/AnyExpression.swift; do
    update_version "s/^(\/\/  Version )[0-9.]+$/\1$version/" "$source"
done

echo "Running tests..."
swift test --parallel --num-workers 10

echo "Prepared release $version."
