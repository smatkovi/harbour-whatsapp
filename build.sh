#!/bin/bash
set -eu

source_dir=$(cd "$(dirname "$0")" && pwd)
spec="$source_dir/rpm/harbour-whatsapp.spec"
output_dir=${RPM_OUTPUT_DIR:-"$HOME/rpmbuild/RPMS"}
build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT
mkdir -p "$build_dir/SOURCES" "$output_dir"
output_dir=$(cd "$output_dir" && pwd)

if [ "${1:-}" = --backend ]; then
    install -m 755 "${2:?--backend requires a path}" "$build_dir/SOURCES/wa-backend"
    shift 2
else
    (
        cd "$source_dir/backend"
        version=$(awk '/^Version:/ {print $2}' "$spec")
        CGO_ENABLED=1 go build -mod=readonly -trimpath \
            -ldflags "-X main.version=$version" -o "$build_dir/SOURCES/wa-backend" .
    )
fi

cp -r "$source_dir/qml" "$source_dir/icons" "$build_dir/SOURCES/"
cp "$source_dir/start_backend.py" \
    "$source_dir/harbour-whatsapp.desktop" \
    "$source_dir/harbour-whatsapp-daemon.desktop" \
    "$source_dir/harbour-whatsapp-share.desktop" \
    "$source_dir/harbour-whatsapp-daemon.service" "$build_dir/SOURCES/"

rpmbuild -bb --define "_topdir $build_dir" --define "_rpmdir $output_dir" "$@" "$spec"
