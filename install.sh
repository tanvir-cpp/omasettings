#!/bin/bash

# Installs Settings for the current user: builds it from source and puts the
# binary, the launcher entry and the icon under ~/.local. No root needed,
# unless build tools are missing and have to be installed first.
#
#   curl -fsSL https://raw.githubusercontent.com/tanvir-cpp/omasettings/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/tanvir-cpp/omasettings/main/install.sh | bash -s -- --uninstall

set -euo pipefail

repo="https://github.com/tanvir-cpp/omasettings.git"
prefix="${PREFIX:-$HOME/.local}"
ref="${OMASETTINGS_REF:-main}"

installed=(
  "$prefix/bin/omasettings"
  "$prefix/share/applications/omasettings.desktop"
  "$prefix/share/icons/hicolor/scalable/apps/omasettings.svg"
  "$prefix/share/licenses/omasettings/LICENSE"
)

if [[ ${1:-} == "--uninstall" ]]; then
  rm -f "${installed[@]}"
  rmdir "$prefix/share/licenses/omasettings" 2>/dev/null || true
  echo "Settings is removed."
  exit 0
fi

if ! command -v omarchy >/dev/null 2>&1; then
  echo "Settings changes the system through Omarchy's own commands, and this machine doesn't have them." >&2
  echo "It needs Omarchy: https://omarchy.org" >&2
  exit 1
fi

# What the build needs, all of it part of a standard Omarchy install.
packages=(git base-devel cmake qt6-base qt6-declarative qt6-svg)
missing=()
for package in "${packages[@]}"; do
  pacman -Qq "$package" >/dev/null 2>&1 || pacman -Qqg "$package" >/dev/null 2>&1 || missing+=("$package")
done
if ((${#missing[@]})); then
  echo "Installing what the build needs: ${missing[*]}"
  sudo pacman -S --needed --noconfirm "${missing[@]}"
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "Fetching Settings ($ref)..."
git clone --quiet --depth 1 --branch "$ref" "$repo" "$work/omasettings"

echo "Building..."
cmake -S "$work/omasettings" -B "$work/build" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$work/build" --target omasettings --parallel >/dev/null

cmake --install "$work/build" --prefix "$prefix" >/dev/null
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$prefix/share/applications" 2>/dev/null || true

echo "Settings is installed. Open the app launcher (Super + Space) and type Settings."
case ":$PATH:" in
*":$prefix/bin:"*) ;;
*) echo "Note: $prefix/bin is not on your PATH, so the launcher may not find it. Add it, or run $prefix/bin/omasettings." ;;
esac
