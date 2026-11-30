#!/usr/bin/env bash
# =============================================================================
# Description: Provide installer functions for PCManFM and PCManFM-Qt.
# Sourced by 'install.sh'. Do not run directly.
#
# Files and directories created:
#   ~/.local/share/file-manager/actions/nautilus-scripts-main.desktop
#   ~/.local/share/file-manager/actions/nautilus-scripts-<category>.desktop
#   ~/.local/share/file-manager/actions/nautilus-scripts-<script>.desktop
# =============================================================================

_close_file_manager_pcmanfm() {
    local file_manager=$1
    local profile_name=""
    local desktop="${XDG_CURRENT_DESKTOP:-}"

    # Get the profile name from the running PCManFM process, if available.
    if _command_exists "pgrep"; then
        profile_name=$(pgrep -a -x "$file_manager" 2>/dev/null |
            grep -o -P -m1 " --profile\s+\K.*")
    fi

    # Close PCManFM.
    killall "$file_manager" &>/dev/null

    # Only restart if running under LXDE or LXQT.
    if [[ "${desktop,,}" != *"lxde"* && "${desktop,,}" != *"lxqt"* ]]; then
        return
    fi

    # Give some time to terminate before restarting.
    sleep 0.5

    # If the profile name could not be determined from the running process,
    # try to find it from the system-wide PCManFM settings.
    if [[ -z "$profile_name" ]]; then
        profile_name=$(find "/usr/share/pcmanfm"* \
            -name "settings.conf" -type f 2>/dev/null |
            sed "s|/settings.conf||g; s|.*/||g" | head -n 1)
    fi

    if [[ -n "$profile_name" ]]; then
        (cd "$HOME" && nohup "$file_manager" \
            --desktop --profile "$profile_name" &>/dev/null &)
    else
        # Fallback: start PCManFM with default settings.
        (cd "$HOME" && nohup "$file_manager" \
            --desktop &>/dev/null &)
    fi
}

_install_actions_pcmanfm() {
    local menus_path="$HOME/.local/share/file-manager/actions"
    local menu_file=""

    # Create a temporary directory for the new menu files. Write to a temporary
    # directory first, then move the files to the final location.
    local temp_dir=""
    # shellcheck disable=SC2153
    temp_dir=$(mktemp --directory --tmpdir="$TEMP_DIR") || return 1

    # FIXME: PCManFM is missing names of nested action menus.
    # See: https://github.com/lxde/pcmanfm/issues/40
    # See: https://github.com/lxde/libfm/issues/129

    # -------------------------------------------------------------------------
    # Create the 'scripts.desktop' for the categories (main menu).
    # -------------------------------------------------------------------------
    local msg_scripts=""
    msg_scripts=$(_i18n 'Scripts')
    menu_file="$temp_dir/$APP_NAME-main.desktop"
    {
        printf "%s\n" "[Desktop Entry]"
        printf "%s\n" "Type=Menu"
        printf "%s\n" "Name=$msg_scripts"
        _i18n_print_desktop_name "Name" "$msg_scripts"
        printf "%s\n" "Icon=inode-directory"
        printf "%s" "ItemsList="
        find -L "$INSTALL_DIR" -mindepth 1 -maxdepth 1 -type d \
            "${IGNORE_FIND_PATHS[@]}" \
            -printf "$APP_NAME-%f\0" 2>/dev/null |
            sort --zero-terminated | tr "\0" ";" | _sanitize_string
        printf "\n"

    } | _tee_file "$menu_file"
    chmod +x -- "$menu_file"

    # -------------------------------------------------------------------------
    # Create the '.desktop' files for the sub-categories and scripts, in
    # parallel (one process per file).
    # -------------------------------------------------------------------------
    local max_procs=""
    max_procs=$(nproc 2>/dev/null ||
        getconf "_NPROCESSORS_ONLN" 2>/dev/null || echo 2)

    local IGNORE_FIND_PATHS_STR=""
    IGNORE_FIND_PATHS_STR=$(printf "%s\n" "${IGNORE_FIND_PATHS[@]}")

    # Each file is written by a separate process, so the worker and the
    # functions and variables it uses must be exported.
    export \
        APP_NAME \
        I18N_DIR \
        I18N_FILE \
        IGNORE_FIND_PATHS_STR
    export -f \
        _i18n_get_translation \
        _i18n_print_desktop_name \
        _list_traslation_files \
        _pcmanfm_create_action_file \
        _pcmanfm_create_submenu_file \
        _sanitize_string

    # Sub-categories (sub-menus).
    # shellcheck disable=SC2016
    find -L "$INSTALL_DIR" -mindepth 1 -type d \
        "${IGNORE_FIND_PATHS[@]}" -print0 2>/dev/null |
        xargs --null --no-run-if-empty --max-procs="$max_procs" \
            -I {} bash -c '_pcmanfm_create_submenu_file "$1" "$2"' _ {} \
            "$temp_dir" || return 1

    # Scripts (actions).
    # shellcheck disable=SC2016
    _list_scripts | xargs --null --no-run-if-empty --max-procs="$max_procs" \
        -I {} bash -c '_pcmanfm_create_action_file "$1" "$2"' _ {} \
        "$temp_dir" || return 1

    # -------------------------------------------------------------------------
    # Replace the old files only after all new files were created.
    # -------------------------------------------------------------------------
    mkdir --parents -- "$menus_path" || return 1

    # Set the old files date to 1970, to mark them as "old".
    find "$menus_path" -maxdepth 1 -type f -name "$APP_NAME-*.desktop" \
        -exec touch -d '@0' -- {} +

    # Copy the new files (they get the current date). If this fails, or if
    # there are no new files, stop here and keep the old ones.
    cp --force -- "$temp_dir/$APP_NAME-"*.desktop "$menus_path/" || return 1

    # Delete only the files that still have the old date (the stale ones).
    find "$menus_path" -maxdepth 1 -type f -name "$APP_NAME-*.desktop" \
        ! -newermt '@1' -delete
}

_pcmanfm_create_submenu_file() {
    local filename=$1
    local temp_dir=$2
    local name=${filename##*/}
    local dir_items=""
    local menu_file=""

    # Arrays cannot be exported, so rebuild it from the exported string.
    local -a IGNORE_FIND_PATHS=()
    IFS=$'\n' read -r -d '' -a IGNORE_FIND_PATHS <<<"$IGNORE_FIND_PATHS_STR"

    dir_items=$(find -L "$filename" -mindepth 1 -maxdepth 1 \
        "${IGNORE_FIND_PATHS[@]}" \
        -printf "$APP_NAME-%f\0" 2>/dev/null |
        sort --zero-terminated | tr "\0" ";" | _sanitize_string)

    if [[ -z "$dir_items" ]]; then
        return 0
    fi

    menu_file=$(_sanitize_string <<<"$name")
    menu_file="$temp_dir/$APP_NAME-${menu_file}.desktop"
    {
        printf "%s\n" "[Desktop Entry]"
        printf "%s\n" "Type=Menu"
        printf "%s\n" "Name=$name"
        _i18n_print_desktop_name "Name" "$name"
        printf "%s\n" "Icon=inode-directory"
        printf "%s\n" "ItemsList=$dir_items"
    } >"$menu_file" || return 1
    chmod +x -- "$menu_file"
}

_pcmanfm_create_action_file() {
    local filename=$1
    local temp_dir=$2
    local name=${filename##*/}
    local action_name=""
    local menu_file=""

    action_name=$(_sanitize_string <<<"$name")
    menu_file="$temp_dir/$APP_NAME-${action_name}.desktop"
    {
        printf "%s\n" "[Desktop Entry]"
        printf "%s\n" "Type=Action"
        printf "%s\n" "Name=$name"
        _i18n_print_desktop_name "Name" "$name"
        printf "%s\n" "Profiles=$action_name"
        printf "\n"
        printf "%s\n" "[X-Action-Profile $action_name]"
        printf "%s\n" "Exec=bash \"$filename\" %F"
    } >"$menu_file" || return 1
    chmod +x -- "$menu_file"
}
