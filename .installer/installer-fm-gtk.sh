#!/usr/bin/env bash
# =============================================================================
# Description: Provide shared installer functions for GTK-based file managers.
# Sourced by 'install.sh'. Do not run directly.
# =============================================================================

_create_links() {
    local dst_dir=$1
    local dst_dir_sub="$dst_dir${INSTALL_SUBCATEGORY:+/$INSTALL_SUBCATEGORY}"

    mkdir --parents -- "$dst_dir_sub"

    # Reset the modification timestamp, to mark the files as "old".
    find "$dst_dir" -type l -lname "$INSTALL_DIR/*" \
        ! -name '[0-9]*' -exec touch -h -d '@0' -- {} +

    # Files from an old installer:
    # Reset the modification timestamp, to mark the files as "old".
    find "$dst_dir" -type l -lname "$HOME/.local/share/scripts/*" \
        ! -name '[0-9]*' -exec touch -h -d '@0' -- {} +

    ln -sfn -- "$INSTALL_DIR/.po" "$dst_dir/.po"

    local dir=""
    local name=""
    local relative_path=""

    # Process all files and directories recursively.
    local file_path=""
    while IFS= read -r -d '' file_path; do
        relative_path="${file_path#"$INSTALL_DIR"/}"
        dir=$(dirname -- "$relative_path")
        name=$(basename -- "$file_path")

        # Create translated directory path.
        local translated_dir=""
        translated_dir=$(_i18n_translate_path "$dir")

        # Create destination path.
        local destination_path=$dst_dir_sub
        if [[ -n "$translated_dir" ]]; then
            destination_path="$dst_dir_sub/$translated_dir"
        fi

        if [[ -d "$file_path" ]]; then
            # Create translated directory.
            mkdir --parents -- "$destination_path/$(_i18n "$name")"
        else
            # Create parent directories and link file.
            mkdir --parents -- "$destination_path"
            ln -sf -- "$file_path" "$destination_path/$(_i18n "$name")"
        fi
    done < <(find -L "$INSTALL_DIR" -mindepth 1 \
        "${IGNORE_FIND_PATHS[@]}" -print0 2>/dev/null)

    # Delete only the files that still have the old date.
    find "$dst_dir" -type l ! -newermt '@1' -delete 2>/dev/null

    # Remove broken symlinks.
    find "$dst_dir" -type l -xtype l -delete 2>/dev/null

    # Remove empty directories.
    find "$dst_dir" -type d -empty -delete 2>/dev/null

    # Move shared files to the parent directory if a sub-category is used.
    if [[ -n "$INSTALL_SUBCATEGORY" ]]; then
        mv -- "$dst_dir_sub/.common-functions.sh" "$dst_dir_sub/.."
        mv -- "$dst_dir_sub/.pkg-map.sh" "$dst_dir_sub/.."
    fi
}

# Escape a file path for use in a GTK accel path, the same way Nemo and Caja
# do for script actions:
#   "/" -> "\\s"
#   "&" -> "\\a"
#   Any byte outside the set that GLib keeps -> "%XX" (percent-encoding).
#
# References:
# - Nemo: escape_action_name() in src/nemo-view.c
#   See: https://github.com/linuxmint/nemo/blob/master/src/nemo-view.c
#
# - Caja: escape_action_name() in src/file-manager/fm-directory-view.c
#   See: https://github.com/mate-desktop/caja/blob/master/src/file-manager/fm-directory-view.c
#
# - GLib: g_filename_to_uri() in glib/gconvert.c builds the URI used by Nemo
#   and Caja. It calls g_escape_uri_string().
#   See: https://github.com/GNOME/glib/blob/main/glib/gconvert.c
#
# - GTK 3: accel_map_print() in gtk/gtkaccelmap.c doubles backslashes with
#   g_strescape() when saving the accel path.
#   See: https://github.com/GNOME/gtk/blob/gtk-3-24/gtk/gtkaccelmap.c
_escape_accel_path() {
    local string=$1
    local c=""
    local i=0

    # In the C locale, each character is one byte (and ranges are ASCII-only).
    # So multibyte characters become "%C3%A9", etc.
    local LC_ALL=C

    for ((i = 0; i < ${#string}; i++)); do
        c=${string:i:1}
        case "$c" in
        [a-zA-Z0-9\!\$\'\(\)*+,.:=@_~-]) printf "%s" "$c" ;;
        "/") printf "%s" '\\s' ;;
        "&") printf "%s" '\\a' ;;
        *) printf "%%%02X" "'$c" ;;
        esac
    done
}

_install_accels_gnome2() {
    local accels_file=$1
    local scripts_installed_dir=$2${INSTALL_SUBCATEGORY:+/$INSTALL_SUBCATEGORY}

    mkdir --parents -- "$(dirname -- "$accels_file")"

    # Write to a temporary file first, then replace the destination.
    local accels_tmp=""
    accels_tmp=$(mktemp --tmpdir="$TEMP_DIR")

    {
        # Disable the shortcut <Control><Shift>O (OpenAlternate).
        printf "%s\n" '(gtk_accel_path "<Actions>/DirViewActions/OpenAlternate" "")'
        # Disable the shortcut <Control><Shift>O (OpenInNewTab).
        printf "%s\n" '(gtk_accel_path "<Actions>/DirViewActions/OpenInNewTab" "")'

        local filename=""
        while IFS= read -r -d '' filename; do
            local keyboard_shortcut=""
            keyboard_shortcut=$(_get_par_value \
                "$filename" "install_keyboard_shortcut")
            keyboard_shortcut=${keyboard_shortcut//Control/Primary}

            if [[ -n "$keyboard_shortcut" ]]; then
                filename=$(_escape_accel_path "$filename")

                printf "%s\n" '(gtk_accel_path "<Actions>/ScriptsGroup/script_file:\\s\\s'"$filename"'" "'"$keyboard_shortcut"'")'
            fi
        done < <(_list_installed_links "$scripts_installed_dir")

    } | _tee_file "$accels_tmp"

    _replace_file "$accels_tmp" "$accels_file"
}

_list_installed_links() {
    local dir=$1
    find "$dir" -mindepth 2 -type l -lname "$INSTALL_DIR/*" \
        "${IGNORE_FIND_PATHS[@]}" \
        -print0 2>/dev/null | sort --zero-terminated
}
