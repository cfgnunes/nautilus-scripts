#!/usr/bin/env bash
# =============================================================================
# Description: Provide installer functions for KDE (Dolphin and Krusader).
# Sourced by 'install.sh'. Do not run directly.
#
# Files and directories created:
#   ~/.local/share/kio/servicemenus/
#   ~/.local/share/kio/servicemenus/nautilus-scripts-*.desktop
# =============================================================================

_install_actions_dolphin() {
    _install_actions_kio_servicemenus
}

_install_actions_krusader() {
    _install_actions_kio_servicemenus
}

_install_actions_kio_servicemenus() {
    local menus_path="$HOME/.local/share/kio/servicemenus"

    # Create a temporary directory for the new menu files. Write to a temporary
    # directory first, then move the files to the final location.
    local temp_dir=""
    # shellcheck disable=SC2153
    temp_dir=$(mktemp --directory --tmpdir="$TEMP_DIR") || return 1

    # -------------------------------------------------------------------------
    # Create a '.desktop' file for each script, in parallel.
    # -------------------------------------------------------------------------
    local max_procs=""
    max_procs=$(nproc 2>/dev/null ||
        getconf "_NPROCESSORS_ONLN" 2>/dev/null || echo 2)

    # Each file is written by a separate process, so the worker and the
    # functions and variables it uses must be exported.
    export \
        APP_NAME \
        I18N_DIR I18N_FILE
    export -f \
        _get_par_value _sanitize_string \
        _i18n_get_translation \
        _i18n_print_desktop_name \
        _kio_servicemenu_create_file \
        _list_traslation_files

    # shellcheck disable=SC2016
    _list_scripts | xargs --null --no-run-if-empty --max-procs="$max_procs" \
        -I {} bash -c '_kio_servicemenu_create_file "$1" "$2"' _ {} \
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

_kio_servicemenu_create_file() {
    local filename=$1
    local temp_dir=$2
    local script_relative=${filename##*scripts/}
    local name=${script_relative##*/}
    local submenu=${script_relative%%/*}
    local mime_type=""
    local icon=""
    local max_items=""
    local min_items=""
    local action_name=""

    local menu_file=""
    mime_type=$(_get_par_value "$filename" "install_mime_type")

    if [[ -z "$mime_type" ]]; then
        mime_type="all/all;"
    fi

    icon=$(_get_par_value "$filename" "install_icon_kde")
    max_items=$(_get_par_value "$filename" "par_max_items" | grep -oE "^[0-9]+" 2>/dev/null)
    min_items=$(_get_par_value "$filename" "par_min_items" | grep -oE "^[0-9]+" 2>/dev/null)
    action_name=$(_sanitize_string <<<"$name")
    menu_file="$temp_dir/$APP_NAME-${action_name}.desktop"
    {
        printf "%s\n" "[Desktop Entry]"
        printf "%s\n" "Type=Service"
        printf "%s\n" "X-KDE-ServiceTypes=KonqPopupMenu/Plugin"
        if [[ -n "$min_items" ]]; then
            printf "%s\n" "X-KDE-MinNumberOfUrls=$min_items"
        fi
        if [[ -n "$max_items" ]]; then
            printf "%s\n" "X-KDE-MaxNumberOfUrls=$max_items"
        fi
        printf "%s\n" "Actions=$action_name;"
        printf "%s\n" "MimeType=$mime_type"
        printf "%s\n" "Icon=$icon"
        printf "%s\n" "Encoding=UTF-8"
        printf "%s\n" "X-KDE-Submenu=$submenu"
        _i18n_print_desktop_name "X-KDE-Submenu" "$submenu"
        printf "\n"
        printf "%s\n" "[Desktop Action $action_name]"
        printf "%s\n" "Name=$name"
        _i18n_print_desktop_name "Name" "$name"
        printf "%s\n" "Icon=$icon"
        printf "%s\n" "Exec=bash \"$filename\" %F"
    } >"$menu_file" || return 1
    chmod +x -- "$menu_file"
}
