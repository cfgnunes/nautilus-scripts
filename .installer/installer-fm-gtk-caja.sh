#!/usr/bin/env bash
# =============================================================================
# Description: Provide installer functions for Caja.
# Sourced by 'install.sh'. Do not run directly.
#
# Files and directories created:
#   ~/.config/caja/scripts/
#   ~/.config/caja/accels
# =============================================================================

_close_file_manager_caja() {
    local desktop="${XDG_CURRENT_DESKTOP:-}"

    # Close Caja.
    caja -q &>/dev/null

    # Only restart if running under MATE session.
    if [[ "${desktop,,}" != *"mate"* ]]; then
        return
    fi

    (cd "$HOME" &&
        nohup caja --force-desktop --no-default-window &>/dev/null &)
}

_install_accels_caja() {
    _install_accels_gnome2 \
        "$HOME/.config/caja/accels" "$HOME/.config/caja/scripts"
}

_install_actions_caja() {
    _create_links "$HOME/.config/caja/scripts"
}
