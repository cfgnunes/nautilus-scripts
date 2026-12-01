#!/usr/bin/env bash
# =============================================================================
# Description: Provide compatibility adjustments for older systems.
# Sourced by 'install.sh'. Do not run directly.
# =============================================================================

_compat_older_systems() {
    local os_name=""

    # Get the OS name from '/etc/os-release'.
    if [[ -f "/etc/os-release" ]]; then
        os_name=$(grep -o -P -m1 "^PRETTY_NAME=[\"']?\K[^\"']*" \
            "/etc/os-release" 2>/dev/null)
    fi

    # Check whether 'bwrap' supports '--clearenv'. If not, remove it from
    # '.common-functions.sh' (for Ubuntu 20.04 and similar older systems).
    if _command_exists "bwrap"; then
        if ! bwrap --help 2>/dev/null | grep -q -- "--clearenv"; then
            sed -i '/^\s*--clearenv[ \\]*$/d' \
                "$INSTALL_DIR/.common-functions.sh"
            _log "[INF] '--clearenv' not supported by 'bwrap'."
        fi
    fi

    # Adjust package '7zip' for older Ubuntu LTS versions (16, 18, 20, 22).
    if [[ "$os_name" == *"buntu 16"* ||
        "$os_name" == *"buntu 18"* ||
        "$os_name" == *"buntu 20"* ||
        "$os_name" == *"buntu 22"* ]]; then
        # Use precompiled binaries for '7zip' on older Ubuntu LTS versions.
        sed -i 's/apt:\s*7zip/apt: p7zip-full/' "$INSTALL_DIR/.pkg-map.sh"
        _log "[INF] Adjusted package '7zip' for older Ubuntu LTS versions."
    fi
}
