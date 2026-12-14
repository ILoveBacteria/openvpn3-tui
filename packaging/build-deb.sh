#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$repo_root"

if [ "$#" -gt 1 ]; then
    echo "Usage: $0 [version]" >&2
    exit 2
fi

if [ "$#" -eq 1 ]; then
    version=$1
elif git describe --tags --exact-match >/dev/null 2>&1; then
    version=$(git describe --tags --exact-match)
    version=${version#v}
else
    version="0.0.0+git.$(git rev-parse --short HEAD)"
fi

case "$version" in
    '' | [!0-9]* | *[!A-Za-z0-9.+:~-]*)
        echo "Invalid Debian package version: $version" >&2
        exit 2
        ;;
esac

arch=$(dpkg --print-architecture)
package_root=$(mktemp -d)
trap 'rm -rf "$package_root"' EXIT HUP INT TERM

install -d "$package_root/DEBIAN" "$package_root/usr/bin" \
    "$package_root/usr/share/doc/openvpn3-tui"
CGO_ENABLED=0 go build -trimpath -o "$package_root/usr/bin/openvpn3-tui" .
install -m 0644 README.md "$package_root/usr/share/doc/openvpn3-tui/README.md"
install -m 0644 LICENSE "$package_root/usr/share/doc/openvpn3-tui/copyright"
chmod 0755 "$package_root" "$package_root/usr" "$package_root/usr/bin" \
    "$package_root/usr/share" "$package_root/usr/share/doc" \
    "$package_root/usr/share/doc/openvpn3-tui" \
    "$package_root/usr/bin/openvpn3-tui"

cat > "$package_root/DEBIAN/control" <<EOF
Package: openvpn3-tui
Version: $version
Section: net
Priority: optional
Architecture: $arch
Maintainer: openvpn3-tui contributors
Description: Terminal user interface for managing OpenVPN3 connections
 A terminal interface and command-line utility for OpenVPN3 Linux sessions.
 OpenVPN3 Linux must be installed and configured separately.
EOF

mkdir -p dist
dpkg-deb --root-owner-group --build "$package_root" \
    "dist/openvpn3-tui_${version}_${arch}.deb"
