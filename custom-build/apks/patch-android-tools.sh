#!/usr/bin/env bash
# Patches Android build tools (aapt2, etc.) in Gradle cache for NixOS compatibility

set -e

# Find the nix store paths for required libraries
GLIBC_LIB=$(dirname $(find /nix/store -name "libdl.so.2" 2>/dev/null | grep glibc | head -1))
GCC_LIB=$(dirname $(find /nix/store -name "libgcc_s.so.1" 2>/dev/null | head -1))
LD_LINUX=$(find /nix/store -name "ld-linux-x86-64.so.2" 2>/dev/null | grep glibc | head -1)

if [ -z "$GLIBC_LIB" ] || [ -z "$GCC_LIB" ] || [ -z "$LD_LINUX" ]; then
    echo "ERROR: Could not find required libraries"
    exit 1
fi

RPATH="$GLIBC_LIB:$GCC_LIB"

echo "Using interpreter: $LD_LINUX"
echo "Using rpath: $RPATH"

# Function to patch a binary
patch_binary() {
    local binary="$1"
    echo "Patching: $binary"

    # Check if it's an ELF binary
    if ! head -c 4 "$binary" | grep -q "ELF"; then
        echo "  Skipping (not ELF)"
        return 0
    fi

    # Check if already patched
    local current_interp
    current_interp=$(patchelf --print-interpreter "$binary" 2>/dev/null || true)
    if [[ "$current_interp" == *"/nix/store/"* ]]; then
        echo "  Already patched"
        return 0
    fi

    # Patch the binary
    patchelf --set-interpreter "$LD_LINUX" "$binary" 2>/dev/null || true
    patchelf --set-rpath "$RPATH" "$binary" 2>/dev/null || true
    echo "  Done"
}

# Find and patch all aapt2 binaries
echo "=== Patching aapt2 binaries ==="
find ~/.gradle/caches -name "aapt2" -type f 2>/dev/null | while read -r binary; do
    patch_binary "$binary"
done

# Find and patch other Android tools that might need it
echo "=== Patching other Android tools ==="
for tool in zipalign apksigner aidl d8 dexdump; do
    find ~/.gradle/caches -name "$tool" -type f 2>/dev/null | while read -r binary; do
        patch_binary "$binary"
    done
done

echo "=== Done patching ==="
