#!/usr/bin/env bash
# =============================================================================
# Description: Provide compatibility adjustments for older distros.
# Sourced by 'install.sh'. Do not run directly.
# =============================================================================

_compat_older_systems() {
    # Create a subshell to avoid polluting the global namespace with variables
    # from '/etc/os-release'.
    (
        local os_id=""
        local os_version=""

        # Get the OS ID and version from '/etc/os-release'.
        if [[ -f "/etc/os-release" ]]; then
            source "/etc/os-release" 2>/dev/null
            os_id="${ID:-}"
            os_version="${VERSION_ID:-}"
        fi

        # Use 'p7zip-full' instead of '7zip' on older Debian/Ubuntu versions.
        # Ubuntu <= 22, Debian <= 12.
        local change_7za="false"
        if [[ "$os_id" == *"buntu" ]] && [[ -n "$os_version" ]]; then
            if ((${os_version%%.*} <= 22)); then
                change_7za="true"
            fi
        elif [[ "$os_id" == "debian" ]] && [[ -n "$os_version" ]]; then
            if ((${os_version%%.*} <= 12)); then
                change_7za="true"
            fi
        fi
        if [[ "$change_7za" == "true" ]]; then
            sed -i 's/apt:\s*7zip/apt: p7zip-full/' "$INSTALL_DIR/.pkg-map.sh"
            _log "[INF] Adjusted package name '7zip' for older distro."
        fi
    )

    # Check whether 'bwrap' supports '--clearenv'. If not, remove it from
    # '.common-functions.sh' (for Ubuntu 20.04 and similar older distro).
    if _command_exists "bwrap"; then
        if ! bwrap --help 2>/dev/null | grep -q -- "--clearenv"; then
            sed -i '/^\s*--clearenv[ \\]*$/d' \
                "$INSTALL_DIR/.common-functions.sh"
            _log "[INF] '--clearenv' not supported by 'bwrap'."
        fi
    fi
}
