#!/bin/bash
set -euo pipefail

project_dir=$(cd "$(dirname "$0")" && pwd)
sfdk=${SFDK:-sfdk}
tooling=${SAILFISH_TOOLING:-SailfishOS-5.1.0.11}
if [[ ! $tooling =~ ^[[:alnum:]._-]+$ ]]; then
    echo "Invalid Sailfish tooling name: $tooling" >&2
    exit 2
fi
if (( $# == 0 )); then
    set -- aarch64 armv7hl i486
fi
for arch in "$@"; do
    case "$arch" in
        aarch64|armv7hl|i486) ;;
        *) echo "Unknown RPM architecture: $arch" >&2; exit 2 ;;
    esac
done

cd "$project_dir"
command -v "$sfdk" >/dev/null
go_root=$(go env GOROOT)
if [[ $(go env GOHOSTOS) != linux || $(go env GOHOSTARCH) != amd64 ]]; then
    echo 'The SDK build requires a Linux amd64 Go toolchain.' >&2
    exit 1
fi

build_dir=$(mktemp -d "$project_dir/.sdk-build.XXXXXX")
trap 'rm -rf -- "$build_dir"' EXIT
mkdir -p "$build_dir/module" "$project_dir/RPMS"
cp -RL "$go_root" "$build_dir/go"
cp backend/go.mod backend/go.sum "$build_dir/module/"
# Resolve dependencies on the host. The SDK build can then run with GOPROXY=off.
(
    cd "$build_dir/module"
    GOTOOLCHAIN=local GOMODCACHE="$build_dir/modules" \
        "$build_dir/go/bin/go" mod download -modcacherw
)

build_plugin=false
for arch in "$@"; do
    target="$tooling-$arch"
    "$sfdk" tools package-install "$target" glibc-static
    "$sfdk" engine exec -- bash -s -- "$project_dir" "$build_dir" "$target" "$arch" <<'SDK'
set -euo pipefail
project_dir=$1
build_dir=$2
target=$3
arch=$4
case "$arch" in
    aarch64) export GOARCH=arm64 ;;
    armv7hl) export GOARCH=arm GOARM=7,hardfloat ;;
    i486) export GOARCH=386 GO386=softfloat ;;
esac

arch_dir="$build_dir/$arch"
export TMPDIR="$arch_dir/tmp"
mkdir -p "$TMPDIR"
printf '#!/bin/sh\nexec sb2 -t %s gcc "$@"\n' "$target" > "$arch_dir/sdk-gcc"
chmod +x "$arch_dir/sdk-gcc"
export PATH="$arch_dir:$build_dir/go/bin:$PATH"
export GOOS=linux CGO_ENABLED=1 CC=sdk-gcc GOTOOLCHAIN=local GOPROXY=off
export GOMODCACHE="$build_dir/modules" GOCACHE="$build_dir/cache" GOPATH="$build_dir/gopath"

cd "$project_dir/backend"
version=$(awk '/^Version:/ {print $2}' ../rpm/harbour-whatsapp.spec)
go build -mod=readonly -trimpath -tags netgo,osusergo \
    -ldflags "-s -w -X main.version=$version -linkmode=external -extldflags=-static" \
    -o "$arch_dir/wa-backend" .
go version -m "$arch_dir/wa-backend"
sb2 -t "$target" env RPM_OUTPUT_DIR="$project_dir/RPMS" \
    bash "$project_dir/build.sh" --backend "$arch_dir/wa-backend" --target "$arch"
SDK
    if [[ $arch == aarch64 ]]; then
        build_plugin=true
    fi
done

if $build_plugin; then
    plugin_dir="$build_dir/voicecallplugin"
    mkdir "$plugin_dir"
    cp -R voicecallplugin/*.pro voicecallplugin/{include,rpm,src} "$plugin_dir/"
    (
        cd "$plugin_dir"
        "$sfdk" -c "target=$tooling-aarch64" build
        cp RPMS/harbour-whatsapp-voicecall-plugin-*.aarch64.rpm "$project_dir/RPMS/aarch64/"
    )
fi
