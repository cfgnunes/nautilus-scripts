#!/usr/bin/env bash
# =============================================================================
# Description: Test the functions defined in '.common-functions.sh'.
# =============================================================================

# Source the file '.common-functions.sh'.
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)
ROOT_DIR=$(grep --only-matching "^.*scripts[^/]*" <<<"$SCRIPT_DIR")
source "$ROOT_DIR/.common-functions.sh"

set -u

# -----------------------------------------------------------------------------
# SECTION: Constants
# -----------------------------------------------------------------------------

_TEMP_DIR=$(mktemp --directory)
_TEMP_DIR_TEST="$_TEMP_DIR/test"
_TEMP_FILE1="$_TEMP_DIR_TEST/file1"
_TEMP_FILE2="$_TEMP_DIR_TEST/file2"
_TEMP_FILE3="$_TEMP_DIR_TEST/file3"
_TEMP_FILE1_CONTENT="File 1 test."
_TEMP_FILE2_CONTENT="File 2 test."
_TEMP_FILE3_CONTENT="File 3 test."

readonly \
    _TEMP_DIR \
    _TEMP_DIR_TEST \
    _TEMP_FILE1 \
    _TEMP_FILE2 \
    _TEMP_FILE3 \
    _TEMP_FILE1_CONTENT \
    _TEMP_FILE2_CONTENT \
    _TEMP_FILE3_CONTENT

# Remove '_TEMP_DIR' on any exit, then run the cleanup defined in
# '.common-functions.sh'.
__cleanup_tests() {
    rm -rf -- "$_TEMP_DIR"
    _cleanup_on_exit
}
trap __cleanup_tests EXIT
trap 'exit 130' INT TERM

# -----------------------------------------------------------------------------
# SECTION: Global variables
# -----------------------------------------------------------------------------

_TOTAL_TESTS=0
_TOTAL_FAILED=0

# -----------------------------------------------------------------------------
# SECTION: Main
# -----------------------------------------------------------------------------

_main() {
    printf "Running the unit tests...\n"

    __run_source_common_functions

    __run_add_path_env
    __run_check_output
    __run_command_exists
    __run_convert_delimited_string_to_text
    __run_convert_text_to_delimited_string
    __run_delete_items
    __run_deps_get_dependency_value
    __run_deps_is_package_installed
    __run_directory_push_pop
    __run_find_filtered_files
    __run_get_available_app
    __run_get_available_file_manager
    __run_get_dirname
    __run_get_filename_extension
    __run_get_filename_next_suffix
    __run_get_filenames_file_manager
    __run_get_files
    __run_get_max_procs
    __run_get_output_dir
    __run_get_output_filename
    __run_get_script_name
    __run_get_session_type
    __run_get_working_directory
    __run_i18n
    __run_i18n_initialize
    __run_is_directory_empty
    __run_log_error
    __run_logs_consolidate
    __run_make_temp_dir
    __run_make_temp_dir_local
    __run_make_temp_file
    __run_move_file
    __run_move_file_errors
    __run_parse_parameters
    __run_precompiled_resolve_url
    __run_recent_scripts_add
    __run_run_function_parallel
    __run_run_task_parallel
    __run_session_environment
    __run_storage_text
    __run_storage_text_edge_cases
    __run_str_collapse_char
    __run_str_human_readable_path
    __run_str_sort
    __run_strip_filename_extension
    __run_text_remove_empty_lines
    __run_text_remove_pwd
    __run_text_uri_decode
    __run_url_grep
    __run_validate_files_count
    __run_xdg_get_default_app

    _command_exists "file" && __run_get_file_encoding
    _command_exists "file" && __run_get_file_mime
    _command_exists "file" && __run_validate_file_mime
    _command_exists "file" && __run_validate_file_mime_parallel
    _command_exists "gio" && __run_gio_translate_path
    _command_exists "tar" && _command_exists "gzip" && __run_tarball_extract
    _command_exists "bwrap" && __run_run_in_sandbox

    rm -rf -- "$_TEMP_DIR"

    printf "\nFinished! "
    printf "Results: %s tests, %s failed.\n" "$_TOTAL_TESTS" "$_TOTAL_FAILED"

    if ((_TOTAL_FAILED > 0)); then
        exit 1
    fi
}

# -----------------------------------------------------------------------------
# SECTION: Test framework
# -----------------------------------------------------------------------------

__print_test_header() {
    local passed=$1
    local function_name=$2
    local description=$3

    if [[ "$passed" == "true" ]]; then
        printf "\033[90m[ PASS ]\033[0m "
    else
        printf "\033[91m[ FAIL ]\033[0m "
        ((_TOTAL_FAILED++))
    fi
    printf "\033[90mFunction:\033[0m "
    printf "%s" "$function_name"
    printf "\n         \033[90mComments:\033[0m "
    printf "%s" "$description" | sed -z "s|\n|\\\\n|g" | cat -A
    printf "\n"
}

__create_temp_files() {
    rm -rf "$_TEMP_DIR_TEST"
    mkdir -p "$_TEMP_DIR_TEST"
    printf "%s" "$_TEMP_FILE1_CONTENT" >"$_TEMP_FILE1"
    printf "%s" "$_TEMP_FILE2_CONTENT" >"$_TEMP_FILE2"
    printf "%s" "$_TEMP_FILE3_CONTENT" >"$_TEMP_FILE3"
}

__clean_temp_files() {
    rm -rf "$_TEMP_DIR_TEST"
}

__test_equal() {
    local description=$1
    local expected_output=$2
    local output=$3
    local passed="false"

    ((_TOTAL_TESTS++))
    [[ "$expected_output" == "$output" ]] && passed="true"

    __print_test_header "$passed" "${FUNCNAME[1]}" "$description"

    if [[ "$passed" == "false" ]]; then
        printf "\033[91mExpected output: "
        printf "%s" "$expected_output" | sed -z "s|\n|\\\\n|g" | cat -A
        printf "\033[0m\n"
        printf "         \033[91mOutput: "
        printf "%s" "$output" | sed -z "s|\n|\\\\n|g" | cat -A
        printf "\033[0m\n"
    fi
}

__test_exit_code() {
    local description=$1
    local expected_exit_code=$2
    local exit_code=0
    local passed="false"

    shift 2
    "$@" || exit_code=$?

    ((_TOTAL_TESTS++))
    ((expected_exit_code == exit_code)) && passed="true"

    __print_test_header "$passed" "${FUNCNAME[1]}" "$description"

    if [[ "$passed" == "false" ]]; then
        printf "\033[91mExpected exit code:\033[0m %s\n" "$expected_exit_code"
        printf "         \033[91mExit code:\033[0m %s\n" "$exit_code"
    fi
}

__test_path_exists() {
    local description=$1
    local expected_exists=$2
    local path=$3
    local exists="false"

    [[ -e "$path" ]] && exists="true"

    __test_equal "$description" "$expected_exists" "$exists"
}

__save_script_env() {
    local dest=$1
    local var=""

    printf "" >"$dest"
    while IFS= read -r var; do
        declare -p "$var" >>"$dest"
    done < <(compgen -v -X '!*_SCRIPT_*')
}

__restore_script_env() {
    local dest=$1
    local var=""

    while IFS= read -r var; do
        unset "$var"
    done < <(compgen -v -X '!*_SCRIPT_*')

    if [[ -s "$dest" ]]; then
        # shellcheck disable=SC1090
        source "$dest"
    fi
}

__invoke_guarded() {
    local message_file=$1
    shift

    (
        # Overridden only for this subshell; ShellCheck cannot see the calls.
        # shellcheck disable=SC2317,SC2329
        _display_error_box() {
            printf "%s" "$1" >"$message_file"
        }
        # shellcheck disable=SC2317,SC2329
        _exit_script() {
            exit 2
        }
        "$@"
    )
}

# -----------------------------------------------------------------------------
# SECTION: Tests (same order as in _main)
# -----------------------------------------------------------------------------
__run_source_common_functions() {
    __test_equal "Check ITEM_SEP." "$ITEM_SEP" $'\r'
    __test_equal "Check PREFIX_OUTPUT_DIR." "Output" "$PREFIX_OUTPUT_DIR"
    __test_equal "Check PREFIX_ERROR_LOG_FILE." "Errors" "$PREFIX_ERROR_LOG_FILE"
    # shellcheck disable=SC2153
    __test_path_exists "Check TEMP_DIR exists." "true" "$TEMP_DIR"
    __test_path_exists "Check TEMP_DIR_LOGS exists." "true" "$TEMP_DIR_LOGS"
    __test_path_exists "Check TEMP_DIR_TASK exists." "true" "$TEMP_DIR_TASK"
}

__run_add_path_env() {
    local saved_path=$PATH
    local path_dir="$_TEMP_DIR/binpath"

    mkdir -p "$path_dir"
    __test_exit_code "Add a new directory to PATH." 0 _add_path_env "$path_dir"
    __test_equal "PATH starts with the new directory." "$path_dir" "${PATH%%:*}"
    __test_exit_code "Directory already in PATH." 1 _add_path_env "$path_dir"
    __test_exit_code "Missing directory is rejected." 1 \
        _add_path_env "$_TEMP_DIR/missing_binpath"
    PATH=$saved_path
    rm -rf -- "$path_dir"
}

__run_check_output() {
    local temp_output="$_TEMP_DIR/check_output.txt"

    rm -f -- "${TEMP_DIR_LOGS:?}/"* 2>/dev/null
    __create_temp_files
    printf "content" >"$temp_output"

    __test_exit_code "Success with existing output file." 0 \
        _check_output "0" "" "$_TEMP_FILE1" "$temp_output"

    __test_exit_code "Failure on non-zero exit code." 1 \
        _check_output "1" "error output" "$_TEMP_FILE1" "$temp_output"

    __test_exit_code "Failure when output file is missing." 1 \
        _check_output "0" "" "$_TEMP_FILE1" "$_TEMP_DIR/missing.txt"

    __test_exit_code "Success without output file check." 0 \
        _check_output "0" "" "$_TEMP_FILE1" ""

    rm -f -- "${TEMP_DIR_LOGS:?}/"* 2>/dev/null
    __clean_temp_files
}

__run_command_exists() {
    __test_exit_code "Existing command 'bash'." 0 _command_exists "bash"
    __test_exit_code "Existing command 'test'." 0 _command_exists "test"
    __test_exit_code "Non-existent command." 1 \
        _command_exists "__nonexistent_command_xyz__"
}

__run_convert_delimited_string_to_text() {
    local input=""
    local expected_output=""
    local output=""

    input=""
    expected_output=""
    output=$(_convert_delimited_string_to_text "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="a${ITEM_SEP}b${ITEM_SEP}c"
    expected_output="a"$'\n'"b"$'\n'"c"
    output=$(_convert_delimited_string_to_text "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="only"
    expected_output="only"
    output=$(_convert_delimited_string_to_text "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="a"$'\n'"b${ITEM_SEP}c"
    expected_output="a'\$'\\n''b"$'\n'"c"
    output=$(_convert_delimited_string_to_text "$input")
    __test_equal "Newline inside an item is escaped." "$expected_output" "$output"
}

__run_convert_text_to_delimited_string() {
    local input=""
    local expected_output=""
    local output=""

    input=""
    expected_output=""
    output=$(_convert_text_to_delimited_string "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="a"$'\n'"b"$'\n'"c"
    expected_output="a${ITEM_SEP}b${ITEM_SEP}c"
    output=$(_convert_text_to_delimited_string "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="only"
    expected_output="only"
    output=$(_convert_text_to_delimited_string "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="a${ITEM_SEP}${ITEM_SEP}b"
    expected_output="a${ITEM_SEP}b"
    output=$(_convert_text_to_delimited_string "$input")
    __test_equal "Collapse duplicate separators." "$expected_output" "$output"

    input="a"$'\n'$'\n'"b"$'\n'
    expected_output="a${ITEM_SEP}b"
    output=$(_convert_text_to_delimited_string "$input")
    __test_equal "Collapse blank lines and a trailing newline." \
        "$expected_output" "$output"
}

__run_delete_items() {
    local -a items=()
    local info_file="$_TEMP_DIR/delete_info"

    # Always use 'rm' and never the real trash. Answer comes from the argument.
    __delete_with() {
        local answer=$1
        shift
        # shellcheck disable=SC2317,SC2329
        _command_exists() { return 1; }
        # shellcheck disable=SC2317,SC2329
        _display_question_box() { [[ "$answer" == "yes" ]]; }
        # shellcheck disable=SC2317,SC2329
        _display_info_box() { printf "%s" "$1" >"$info_file"; }
        # shellcheck disable=SC2317,SC2329
        _get_working_directory() { printf "%s" "$_TEMP_DIR_TEST"; }
        _delete_items "$@"
    }

    __create_temp_files
    items=("$_TEMP_FILE1" "$_TEMP_FILE2")
    (__delete_with "no" "${items[@]}")
    __test_path_exists "Declining keeps the first file." "true" "$_TEMP_FILE1"
    __test_path_exists "Declining keeps the second file." "true" "$_TEMP_FILE2"

    rm -f "$info_file"
    (__delete_with "yes" "${items[@]}")
    __test_path_exists "Confirming deletes the first file." "false" "$_TEMP_FILE1"
    __test_path_exists "Confirming deletes the second file." "false" "$_TEMP_FILE2"
    __test_path_exists "Unselected file is kept." "true" "$_TEMP_FILE3"
    __test_path_exists "Success message is shown." "true" "$info_file"
    __test_equal "Caller's array is not changed." \
        "$_TEMP_FILE1|$_TEMP_FILE2" "$(IFS="|" && printf "%s" "${items[*]}")"

    # Relative names are resolved against the working directory.
    __create_temp_files
    items=("file1" "file2")
    (__delete_with "yes" "${items[@]}")
    __test_path_exists "Relative item is deleted (file1)." "false" "$_TEMP_FILE1"
    __test_path_exists "Relative item is deleted (file2)." "false" "$_TEMP_FILE2"
    __test_path_exists "Other file is kept with relative items." "true" \
        "$_TEMP_FILE3"

    unset -f __delete_with
    __clean_temp_files
}

__run_deps_get_dependency_value() {
    local expected_output=""
    local output=""

    output=$(_deps_get_dependency_value "exiftool" "dnf" "PKG_MAP")
    expected_output="perl-Image-ExifTool"
    __test_equal "Resolve dnf package for 'exiftool'." "$expected_output" "$output"

    output=$(_deps_get_dependency_value "exiftool" "pkgx" "PKG_MAP")
    expected_output="exiftool.org"
    __test_equal "Resolve pkgx package for 'exiftool'." "$expected_output" "$output"

    output=$(_deps_get_dependency_value "nonexistent_key_xyz" "dnf" "PKG_MAP")
    expected_output=""
    __test_equal "Unknown key returns empty." "$expected_output" "$output"

    __test_exit_code "Unknown key returns 0." 0 \
        _deps_get_dependency_value "nonexistent_key_xyz" "dnf" "PKG_MAP"

    output=$(_deps_get_dependency_value "exiftool" "nix-env" "PKG_MAP")
    expected_output="exiftool"
    __test_equal "Map nix to nix-env." "$expected_output" "$output"

    output=$(_deps_get_dependency_value "exiftool" "xbps-install" "PKG_MAP")
    expected_output="exiftool"
    __test_equal "Map xbps to xbps-install." "$expected_output" "$output"

    output=$(_deps_get_dependency_value "clamscan" "dnf" "POST_INSTALL")
    expected_output='rm -f /var/log/clamav/freshclam.log; sed -i "/^NotifyClamd/d" /etc/clamav/freshclam.conf 2>/dev/null; freshclam --quiet'
    __test_equal "Wildcard package manager in POST_INSTALL." \
        "$expected_output" "$output"
}

__run_deps_is_package_installed() {
    __test_exit_code "Unknown package manager returns 1." 1 \
        _deps_is_package_installed "unknown-manager" "pkg"
    __test_exit_code "Missing precompiled package returns 1." 1 \
        _deps_is_package_installed "precompiled" "no-such-package-xyz"
    __test_exit_code "Missing precompiled package with '~' returns 1." 1 \
        _deps_is_package_installed "precompiled" "install~no-such-package-xyz"
}

__run_directory_push_pop() {
    local original_dir=""
    local output=""
    local exit_code=0

    __create_temp_files
    original_dir=$(pwd)

    __test_exit_code "Push valid directory." 0 _directory_push "$_TEMP_DIR_TEST"
    output=$(pwd)
    __test_equal "Current directory after push." "$_TEMP_DIR_TEST" "$output"

    __test_exit_code "Pop directory." 0 _directory_pop
    output=$(pwd)
    __test_equal "Current directory after pop." "$original_dir" "$output"

    __test_exit_code "Push invalid directory." 1 \
        _directory_push "$_TEMP_DIR/nonexistent_dir"

    (
        dirs -c
        _directory_pop
    ) || exit_code=$?
    __test_equal "Pop empty directory stack." "1" "$exit_code"

    __clean_temp_files
}

__find_filtered_files_output() {
    local -a found_items=("$1")
    shift
    _find_filtered_files "found_items" "$@"
    printf "%s\n" "${found_items[@]}"
}

__run_find_filtered_files() {
    local input=""
    local expected_output=""
    local output=""
    local txt_file=""
    local pdf_file=""

    __create_temp_files
    txt_file="$_TEMP_DIR_TEST/file.txt"
    pdf_file="$_TEMP_DIR_TEST/file.pdf"
    printf "text" >"$txt_file"
    printf "pdf" >"$pdf_file"
    mkdir -p "$_TEMP_DIR_TEST/subdir"
    printf "nested" >"$_TEMP_DIR_TEST/subdir/nested.txt"

    input=$_TEMP_DIR_TEST
    output=$(__find_filtered_files_output "$input" "file" "txt" "" "")
    __test_equal "Filter by txt extension." "true" \
        "$(grep --quiet "$txt_file" <<<"$output" && echo true || echo false)"
    __test_equal "Exclude pdf when selecting txt." "false" \
        "$(grep --quiet "$pdf_file" <<<"$output" && echo true || echo false)"

    output=$(__find_filtered_files_output "$input" "file" "" "pdf" "")
    __test_equal "Skip pdf extension." "true" \
        "$(grep --quiet "$txt_file" <<<"$output" && echo true || echo false)"
    __test_equal "Skipped pdf file." "false" \
        "$(grep --quiet "$pdf_file" <<<"$output" && echo true || echo false)"

    output=$(__find_filtered_files_output "$input" "directory" "" "" "")
    __test_equal "Find directories." "true" \
        "$(grep --quiet "$_TEMP_DIR_TEST/subdir" <<<"$output" && echo true || echo false)"

    printf "upper" >"$_TEMP_DIR_TEST/File.TXT"
    ln -s -- "$txt_file" "$_TEMP_DIR_TEST/link.txt"
    mkdir -p "$_TEMP_DIR_TEST/.git"
    printf "git" >"$_TEMP_DIR_TEST/.git/config"

    output=$(__find_filtered_files_output "$input" "file" "txt" "" "-maxdepth 1")
    __test_equal "Extension match is case-insensitive." "true" \
        "$(grep --quiet "$_TEMP_DIR_TEST/File.TXT" <<<"$output" && echo true || echo false)"
    __test_equal "Symlink is included for files." "true" \
        "$(grep --quiet "$_TEMP_DIR_TEST/link.txt" <<<"$output" && echo true || echo false)"
    __test_equal "Max depth skips nested files." "false" \
        "$(grep --quiet "$_TEMP_DIR_TEST/subdir/nested.txt" <<<"$output" &&
            echo true || echo false)"

    output=$(__find_filtered_files_output "$input" "file" "" "" "")
    __test_equal "Paths inside .git are ignored." "false" \
        "$(grep --quiet "$_TEMP_DIR_TEST/.git/config" <<<"$output" &&
            echo true || echo false)"

    __clean_temp_files
}

__run_get_available_app() {
    local output=""
    local -a apps=("missing_cmd_xyz" "bash")
    local -a missing=("missing_cmd_a" "missing_cmd_b")

    output=$(_get_available_app "${apps[@]}")
    __test_equal "Return the first available command." "bash" "$output"
    __test_exit_code "No command from the list exists." 1 \
        _get_available_app "${missing[@]}"
}

__run_get_available_file_manager() {
    local output=""
    local exit_code=0

    __fm_with() {
        # Names differ from the locals of the tested function (dynamic scope).
        local stub_default=$1
        local stub_available=$2
        # shellcheck disable=SC2317,SC2329
        _xdg_get_default_app() { printf "%s" "$stub_default"; }
        # shellcheck disable=SC2317,SC2329
        _get_available_app() { printf "%s" "$stub_available"; }
        _get_available_file_manager
    }

    output=$(__fm_with "org.kde.dolphin" "thunar")
    __test_equal "Known default wins over installed apps." "dolphin" "$output"

    output=$(__fm_with "" "thunar")
    __test_equal "Installed app is used without a default." "thunar" "$output"

    output=$(__fm_with "custom-fm" "")
    __test_equal "Unknown default is the last resort." "custom-fm" "$output"

    output=$(__fm_with "custom-fm" "caja")
    __test_equal "Installed app wins over an unknown default." "caja" "$output"

    output=$(__fm_with "" "") || exit_code=$?
    __test_equal "No file manager prints nothing." "" "$output"
    __test_equal "No file manager returns 1." "1" "$exit_code"

    unset -f __fm_with
}

__run_get_dirname() {
    local input=""
    local expected_output=""
    local output=""

    input="$_TEMP_FILE1"
    expected_output=$(dirname -- "$_TEMP_FILE1")
    expected_output=$(cd -- "$expected_output" &>/dev/null && pwd)
    output=$(_get_dirname "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp"
    expected_output="/"
    output=$(_get_dirname "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/"
    expected_output="/"
    output=$(_get_dirname "$input")
    __test_equal "$input" "$expected_output" "$output"
}

__run_get_filename_extension() {
    local input=""
    local expected_output=""
    local output=""

    input=""
    expected_output=""
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.txt"
    expected_output=".txt"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input=".File.txt"
    expected_output=".txt"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.tar.gz"
    expected_output=".tar.gz"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.txt.tar.gz"
    expected_output=".tar.gz"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.txt.gpg"
    expected_output=".gpg"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File"
    expected_output=""
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/File.txt"
    expected_output=".txt"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/.File.txt"
    expected_output=".txt"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/.File"
    expected_output=""
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/File.thisisnotanextension"
    expected_output=""
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/File"
    expected_output=""
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/File !@#$%&*()_"$'\n'"+.txt"
    expected_output=".txt"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="Archive.TAR.GZ"
    expected_output=".TAR.GZ"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.a_b-c"
    expected_output=".a_b-c"
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File."
    expected_output="."
    output=$(_get_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"
}

__run_get_filename_next_suffix() {
    local input=""
    local expected_output=""
    local output=""

    __create_temp_files
    input="$_TEMP_DIR_TEST/new_file.txt"
    expected_output="$_TEMP_DIR_TEST/new_file.txt"
    output=$(_get_filename_next_suffix "$input")
    __test_equal "New file without conflict." "$expected_output" "$output"

    input="$_TEMP_FILE1"
    expected_output="$_TEMP_DIR_TEST/file1 (2)"
    output=$(_get_filename_next_suffix "$input")
    __test_equal "Existing file adds suffix." "$expected_output" "$output"
    __clean_temp_files

    __create_temp_files
    mkdir -p "$_TEMP_DIR_TEST/existing_dir"
    input="$_TEMP_DIR_TEST/existing_dir"
    expected_output="$_TEMP_DIR_TEST/existing_dir (2)"
    output=$(_get_filename_next_suffix "$input")
    __test_equal "Existing directory adds suffix." "$expected_output" "$output"
    __clean_temp_files

    __create_temp_files
    printf "x" >"$_TEMP_DIR_TEST/doc.txt"
    printf "x" >"$_TEMP_DIR_TEST/doc (2).txt"
    input="$_TEMP_DIR_TEST/doc.txt"
    expected_output="$_TEMP_DIR_TEST/doc (3).txt"
    output=$(_get_filename_next_suffix "$input")
    __test_equal "Occupied suffix advances to the next free name." \
        "$expected_output" "$output"
    __clean_temp_files

    __create_temp_files
    mkdir -p "$_TEMP_DIR_TEST/a" "$_TEMP_DIR_TEST/b"
    output=$(_get_filename_next_suffix "$_TEMP_DIR_TEST/a/doc.txt")
    __test_equal "First directory keeps the plain name." \
        "$_TEMP_DIR_TEST/a/doc.txt" "$output"
    output=$(_get_filename_next_suffix "$_TEMP_DIR_TEST/b/doc.txt")
    __test_equal "Same basename in another directory stays free." \
        "$_TEMP_DIR_TEST/b/doc.txt" "$output"
    __clean_temp_files
}

__run_get_filenames_file_manager() {
    local output=""
    local -a found_items=()
    local expected_output=""
    local saved_input_files=$INPUT_FILES
    local saved_script_env="$_TEMP_DIR/filenames_env.sh"

    __save_script_env "$saved_script_env"
    _unset_global_variables_file_manager

    INPUT_FILES="a${ITEM_SEP}${ITEM_SEP}b"
    expected_output="a${ITEM_SEP}b"
    _get_filenames_file_manager "found_items"
    output=$(
        IFS=$ITEM_SEP
        printf "%s" "${found_items[*]}"
    )
    __test_equal "Fallback collapses standard input." "$expected_output" "$output"

    NAUTILUS_SCRIPT_SELECTED_URIS=""
    INPUT_FILES="plain"
    expected_output="plain"
    _get_filenames_file_manager "found_items"
    output=$(
        IFS=$ITEM_SEP
        printf "%s" "${found_items[*]}"
    )
    __test_equal "Empty selection falls back to standard input." \
        "$expected_output" "$output"

    NAUTILUS_SCRIPT_SELECTED_URIS=$'file:///tmp/my%20file.txt\nfile:///tmp/b.txt'
    expected_output=$'/tmp/my file.txt\r/tmp/b.txt'
    _get_filenames_file_manager "found_items"
    output=$(
        IFS=$ITEM_SEP
        printf "%s" "${found_items[*]}"
    )
    __test_equal "Decode file:// selections." "$expected_output" "$output"

    INPUT_FILES=$saved_input_files
    __restore_script_env "$saved_script_env"
}

__get_files_joined() {
    local -a input_files=()
    local IFS=$ITEM_SEP
    _get_files "$1" "input_files"
    printf "%s" "${input_files[*]}"
}

__run_get_files() {
    local output=""
    local expected_output=""
    local saved_input_files=$INPUT_FILES
    local saved_script_env="$_TEMP_DIR/get_files_env.sh"
    local message_file="$_TEMP_DIR/get_files_message"

    __save_script_env "$saved_script_env"
    _unset_global_variables_file_manager
    __create_temp_files
    printf "upper" >"$_TEMP_DIR_TEST/File.TXT"
    printf "pdf" >"$_TEMP_DIR_TEST/file.pdf"
    printf "x" >"$_TEMP_DIR_TEST/file2.txt"
    printf "x" >"$_TEMP_DIR_TEST/file10.txt"
    mkdir -p "$_TEMP_DIR_TEST/nested"
    printf "nested" >"$_TEMP_DIR_TEST/nested/nested.txt"

    INPUT_FILES="$_TEMP_DIR_TEST/file10.txt${ITEM_SEP}$_TEMP_DIR_TEST/file2.txt"
    expected_output="$_TEMP_DIR_TEST/file2.txt${ITEM_SEP}$_TEMP_DIR_TEST/file10.txt"
    output=$(__get_files_joined 'par_type="file"; par_sort_list="true"')
    __test_equal "Sort the selected files." "$expected_output" "$output"

    INPUT_FILES="$_TEMP_DIR_TEST/file2.txt${ITEM_SEP}$_TEMP_DIR_TEST/file.pdf"
    expected_output="$_TEMP_DIR_TEST/file2.txt"
    output=$(__get_files_joined 'par_type="file"; par_select_extension="txt"')
    __test_equal "Keep only the selected extension." "$expected_output" "$output"

    INPUT_FILES=$_TEMP_DIR_TEST
    output=$(__get_files_joined \
        'par_type="file"; par_recursive="true"; par_select_extension="txt"')
    __test_equal "Recursive search includes nested files." "true" \
        "$(grep --quiet "$_TEMP_DIR_TEST/nested/nested.txt" <<<"$output" &&
            echo true || echo false)"
    __test_equal "Recursive search drops pdf files." "false" \
        "$(grep --quiet "$_TEMP_DIR_TEST/file.pdf" <<<"$output" &&
            echo true || echo false)"

    INPUT_FILES=$_TEMP_DIR_TEST
    expected_output=$_TEMP_DIR_TEST
    output=$(__get_files_joined 'par_type="directory"')
    __test_equal "Non-recursive directory selection." "$expected_output" "$output"

    INPUT_FILES="$_TEMP_FILE1"
    expected_output=$_TEMP_DIR_TEST
    output=$(__get_files_joined 'par_type="directory"; par_max_items="1"')
    __test_equal "File selection falls back to the working directory." \
        "$expected_output" "$output"

    _unset_global_variables_file_manager

    INPUT_FILES="$_TEMP_FILE1${ITEM_SEP}$_TEMP_FILE2"
    printf "" >"$message_file"
    __test_exit_code "Rejected MIME type stops the script." 2 \
        __invoke_guarded "$message_file" \
        __get_files_joined 'par_type="file"; par_select_mime="image/"'
    output=$(<"$message_file")
    expected_output="$(_i18n "Invalid input file!")"
    __test_equal "Rejected MIME type reports an invalid file." \
        "$expected_output" "$output"

    INPUT_FILES=$saved_input_files
    __restore_script_env "$saved_script_env"
    __clean_temp_files
}

__run_get_max_procs() {
    local output=""
    local expected_min=1
    local result="false"

    output=$(_get_max_procs)
    ((output >= expected_min)) && result="true"
    __test_equal "Returns a positive integer." "true" "$result"
}

__run_get_output_dir() {
    local output=""
    local expected_output=""
    local saved_input_files=$INPUT_FILES
    local saved_script_env="$_TEMP_DIR/output_dir_env.sh"

    __save_script_env "$saved_script_env"
    _unset_global_variables_file_manager
    __create_temp_files
    INPUT_FILES="$_TEMP_FILE1"
    rm -f -- "$TEMP_CONTROL_BATCH_ENABLED"

    expected_output=$_TEMP_DIR_TEST
    output=$(_get_output_dir 'par_use_same_dir="true"')
    __test_equal "Use the working directory." "$expected_output" "$output"

    touch -- "$TEMP_CONTROL_BATCH_ENABLED"
    expected_output="$_TEMP_DIR_TEST/$PREFIX_OUTPUT_DIR"
    output=$(_get_output_dir 'par_use_same_dir="true"')
    __test_equal "Batch mode creates an output directory." \
        "$expected_output" "$output"
    __test_path_exists "Output directory exists." "true" "$output"
    rm -f -- "$TEMP_CONTROL_BATCH_ENABLED"

    expected_output="$_TEMP_DIR_TEST/$PREFIX_OUTPUT_DIR (2)"
    output=$(_get_output_dir 'par_use_same_dir="false"')
    __test_equal "Existing output directory gets the next suffix." \
        "$expected_output" "$output"

    INPUT_FILES=$saved_input_files
    __restore_script_env "$saved_script_env"
    rm -f -- "$TEMP_CONTROL_BATCH_ENABLED"
    __clean_temp_files
}

__run_get_output_filename() {
    local input_file=""
    local output_dir=""
    local expected_output=""
    local output=""

    __create_temp_files
    output_dir="$_TEMP_DIR_TEST/output"
    mkdir -p "$output_dir"
    input_file="$_TEMP_DIR_TEST/document.pdf"

    expected_output="$output_dir/document.pdf"
    output=$(_get_output_filename "$input_file" "$output_dir" \
        'par_extension_opt="preserve"')
    __test_equal "Preserve extension." "$expected_output" "$output"

    expected_output="$output_dir/document"
    output=$(_get_output_filename "$input_file" "$output_dir" \
        'par_extension_opt="strip"')
    __test_equal "Strip extension." "$expected_output" "$output"

    expected_output="$output_dir/document.txt"
    output=$(_get_output_filename "$input_file" "$output_dir" \
        'par_extension_opt="replace"; par_extension="txt"')
    __test_equal "Replace extension." "$expected_output" "$output"

    expected_output="$output_dir/document.pdf.zip"
    output=$(_get_output_filename "$input_file" "$output_dir" \
        'par_extension_opt="append"; par_extension="zip"')
    __test_equal "Append extension." "$expected_output" "$output"

    expected_output="$output_dir/prefix document backup.pdf"
    output=$(_get_output_filename "$input_file" "$output_dir" \
        'par_extension_opt="preserve"; par_prefix="prefix"; par_suffix="backup"')
    __test_equal "Prefix and suffix." "$expected_output" "$output"

    mkdir -p "$_TEMP_DIR_TEST/incoming"
    expected_output="$output_dir/incoming"
    output=$(_get_output_filename "$_TEMP_DIR_TEST/incoming" "$output_dir" \
        'par_extension_opt="strip"')
    __test_equal "Directory input." "$expected_output" "$output"

    mkdir -p "$output_dir/new_subdir"
    expected_output="$output_dir/new_subdir (2)"
    output=$(_get_output_filename "$output_dir/new_subdir" "$output_dir" \
        'par_extension_opt="strip"')
    __test_equal "Existing directory gets the next suffix." \
        "$expected_output" "$output"

    expected_output="$output_dir/new_subdir.zip"
    output=$(_get_output_filename "$output_dir/new_subdir" "$output_dir" \
        'par_extension_opt="append"; par_extension="zip"')
    __test_equal "Append extension to a directory." "$expected_output" "$output"

    expected_output="$output_dir/document backup"
    output=$(_get_output_filename "$input_file" "$output_dir" \
        'par_extension_opt="strip"; par_suffix="backup"')
    __test_equal "Suffix with the extension stripped." "$expected_output" "$output"

    touch -- "$output_dir/document.pdf"
    expected_output="$output_dir/document (2).pdf"
    output=$(_get_output_filename "$input_file" "$output_dir" \
        'par_extension_opt="preserve"')
    __test_equal "Existing output file gets the next suffix." \
        "$expected_output" "$output"

    __clean_temp_files
}

__run_get_script_name() {
    local expected_output=""
    local output=""

    expected_output="tests-functions.sh"
    output=$(_get_script_name)
    __test_equal "$expected_output" "$expected_output" "$output"
}

__run_get_session_type() {
    local output=""

    output=$(XDG_SESSION_TYPE="wayland" _get_session_type)
    __test_equal "Wayland from XDG_SESSION_TYPE." "wayland" "$output"

    output=$(XDG_SESSION_TYPE="x11" _get_session_type)
    __test_equal "X11 from XDG_SESSION_TYPE." "x11" "$output"

    output=$(XDG_SESSION_TYPE="" WAYLAND_DISPLAY="" DISPLAY=":0" _get_session_type)
    __test_equal "X11 fallback from DISPLAY." "x11" "$output"

    output=$(XDG_SESSION_TYPE="" WAYLAND_DISPLAY="wayland-0" DISPLAY="" _get_session_type)
    __test_equal "Wayland fallback from WAYLAND_DISPLAY." "wayland" "$output"

    output=$(XDG_SESSION_TYPE="" WAYLAND_DISPLAY="" DISPLAY="" _get_session_type)
    __test_equal "No display variables returns empty." "" "$output"

    output=$(XDG_SESSION_TYPE="tty" WAYLAND_DISPLAY="wayland-0" DISPLAY=":0" \
        _get_session_type)
    __test_equal "XDG_SESSION_TYPE wins over display variables." "tty" "$output"
}

__run_get_working_directory() {
    local expected_output=""
    local output=""
    local saved_input_files=""
    local saved_script_env="$_TEMP_DIR/working_directory_env.sh"

    saved_input_files=$INPUT_FILES
    __save_script_env "$saved_script_env"
    _unset_global_variables_file_manager

    __create_temp_files
    INPUT_FILES="$_TEMP_FILE1"
    expected_output=$(dirname -- "$_TEMP_FILE1")
    expected_output=$(cd -- "$expected_output" &>/dev/null && pwd)
    output=$(_get_working_directory)
    __test_equal "Working dir from first input file." "$expected_output" "$output"
    __clean_temp_files

    INPUT_FILES=""
    unset "NAUTILUS_SCRIPT_CURRENT_URI"
    output=$(_get_working_directory)
    __test_equal "Empty input files returns empty." "" "$output"

    NAUTILUS_SCRIPT_CURRENT_URI="file:///tmp/test%20dir"
    expected_output="/tmp/test dir"
    output=$(_get_working_directory)
    __test_equal "Decode file:// URI." "$expected_output" "$output"

    NAUTILUS_SCRIPT_CURRENT_URI="recent:///"
    output=$(_get_working_directory)
    __test_equal "Virtual recent:// URI returns empty." "" "$output"

    NAUTILUS_SCRIPT_CURRENT_URI="trash:///"
    output=$(_get_working_directory)
    __test_equal "Virtual trash:// URI returns empty." "" "$output"

    NAUTILUS_SCRIPT_CURRENT_URI="x-nautilus-search:///query"
    output=$(_get_working_directory)
    __test_equal "Search URI returns empty." "" "$output"

    unset "NAUTILUS_SCRIPT_CURRENT_URI"
    # Read indirectly by '_get_working_directory'.
    NEMO_SCRIPT_CURRENT_URI="file:///tmp/nemo%20dir"
    expected_output="/tmp/nemo dir"
    output=$(_get_working_directory)
    __test_equal "Nemo current URI is decoded." "$expected_output" "$output"

    INPUT_FILES=$saved_input_files
    __restore_script_env "$saved_script_env"
}

__run_i18n() {
    local expected_output=""
    local output=""
    local po_file="$_TEMP_DIR/test.po"
    declare -A saved_i18n_data=()

    # Backup and reset I18N_DATA.
    local key=""
    for key in "${!I18N_DATA[@]}"; do
        saved_i18n_data["$key"]="${I18N_DATA[$key]}"
    done
    I18N_DATA=()

    cat >"$po_file" <<'EOF'
msgid "Hello"
msgstr "Olá"

msgid "World"
msgstr "Mundo"

EOF

    _i18n_load_file "$po_file"

    expected_output="Olá"
    output=$(_i18n "Hello")
    __test_equal "Translated string." "$expected_output" "$output"

    expected_output="Untranslated"
    output=$(_i18n "Untranslated")
    __test_equal "Fallback to original." "$expected_output" "$output"

    expected_output=""
    output=$(_i18n "")
    __test_equal "Empty msgid." "$expected_output" "$output"

    cat >"$po_file" <<'EOF'
# comment
msgid "Keep"
msgstr "Sim"

msgid "Drop"
msgstr ""

msgid "Last"
msgstr "Fim"

EOF
    I18N_DATA=()
    _i18n_load_file "$po_file"

    expected_output="Sim"
    output=$(_i18n "Keep")
    __test_equal "Ignore comments." "$expected_output" "$output"

    expected_output="Drop"
    output=$(_i18n "Drop")
    __test_equal "Empty msgstr is ignored." "$expected_output" "$output"

    expected_output="Fim"
    output=$(_i18n "Last")
    __test_equal "Entry after an empty msgstr." "$expected_output" "$output"

    output=$(
        unset I18N_READY
        _i18n "Done!"
    )
    expected_output="Done!"
    __test_equal "Missing I18N_READY returns the msgid." "$expected_output" "$output"

    # Restore I18N_DATA.
    I18N_DATA=()
    for key in "${!saved_i18n_data[@]}"; do
        I18N_DATA["$key"]="${saved_i18n_data[$key]}"
    done
}

__run_i18n_initialize() {
    local expected_output=""
    local output=""
    declare -A saved_i18n_data=()
    local saved_lang="${LANG:-}"
    local key=""

    for key in "${!I18N_DATA[@]}"; do
        saved_i18n_data["$key"]="${I18N_DATA[$key]}"
    done

    I18N_DATA=()
    LANG="pt_BR.UTF-8"
    _i18n_initialize

    output=$(_i18n "Done!")
    expected_output="Concluído!"
    __test_equal "Load translation from locale file." "$expected_output" "$output"

    I18N_DATA=()
    LANG="xx_YY.UTF-8"
    _i18n_initialize
    output=$(_i18n "Done!")
    expected_output="Done!"
    __test_equal "Unknown locale falls back to msgid." "$expected_output" "$output"

    I18N_DATA=()
    unset "LANG"
    _i18n_initialize
    output=$(_i18n "Done!")
    expected_output="Done!"
    __test_equal "Unset LANG keeps msgid." "$expected_output" "$output"

    I18N_DATA=()
    LANG="de_AT.UTF-8"
    _i18n_initialize
    output=$(_i18n "Done!")
    expected_output="Fertig!"
    __test_equal "Unknown region falls back to the base language." \
        "$expected_output" "$output"

    I18N_DATA=()
    for key in "${!saved_i18n_data[@]}"; do
        I18N_DATA["$key"]="${saved_i18n_data[$key]}"
    done
    if [[ -n "$saved_lang" ]]; then
        LANG=$saved_lang
    else
        unset "LANG"
    fi
}

__run_is_directory_empty() {
    local empty_dir="$_TEMP_DIR/empty_dir"
    local non_empty_dir="$_TEMP_DIR/non_empty_dir"

    mkdir -p "$empty_dir" "$non_empty_dir"
    printf "x" >"$non_empty_dir/file"

    __test_exit_code "Empty directory returns 0." 0 _is_directory_empty "$empty_dir"
    __test_exit_code "Non-empty directory returns 1." 1 \
        _is_directory_empty "$non_empty_dir"

    printf "x" >"$empty_dir/.hidden"
    __test_exit_code "Hidden file makes the directory non-empty." 1 \
        _is_directory_empty "$empty_dir"
    __test_exit_code "Missing directory is treated as empty." 0 \
        _is_directory_empty "$_TEMP_DIR/missing_dir"

    rm -rf -- "$empty_dir" "$non_empty_dir"
}

__run_log_error() {
    local expected_output=""
    local output=""

    rm -f -- "${TEMP_DIR_LOGS:?}/"* 2>/dev/null
    _log_error "message" "input_file" "std_output" "output_file"
    output=$(cat -- "${TEMP_DIR_LOGS:?}/"* 2>/dev/null | tail -n +2)
    expected_output=" > Input file: input_file"$'\n'" > Output file: output_file"$'\n'" > Error: message"$'\n'" > Standard output:"$'\n'"std_output"

    __test_equal "Check the log error content." "$expected_output" "$output"

    rm -f -- "${TEMP_DIR_LOGS:?}/"* 2>/dev/null
    _log_error "only message" "" "" ""
    output=$(cat -- "${TEMP_DIR_LOGS:?}/"* 2>/dev/null | tail -n +2)
    expected_output=" > Error: only message"
    __test_equal "Omit empty log fields." "$expected_output" "$output"
    rm -f -- "${TEMP_DIR_LOGS:?}/"* 2>/dev/null
}

__run_logs_consolidate() {
    rm -f -- "${TEMP_DIR_LOGS:?}/"* 2>/dev/null
    __test_exit_code "No logs to consolidate." 0 _logs_consolidate ""
}

__run_make_temp_dir() {
    local temp_dir=""
    local output=""

    temp_dir=$(_make_temp_dir)
    __test_path_exists "Create temporary directory." "true" "$temp_dir"
    output=$(basename -- "$temp_dir")
    __test_equal "Directory is under TEMP_DIR_TASK." \
        "$TEMP_DIR_TASK" "$(dirname -- "$temp_dir")"
    rm -rf -- "$temp_dir"
}

__run_make_temp_dir_local() {
    local temp_dir=""
    local output=""

    __create_temp_files
    temp_dir=$(_make_temp_dir_local "$_TEMP_DIR_TEST" "local_test")
    __test_path_exists "Create local temporary directory." "true" "$temp_dir"
    output=$(basename -- "$temp_dir")
    __test_equal "Directory uses custom prefix." "local_test." \
        "${output:0:11}"
    output=$(cat -- "$TEMP_DIR_ITEMS_TO_REMOVE/"* 2>/dev/null)
    __test_equal "Directory is scheduled for removal." "true" \
        "$(grep --quiet --fixed-strings "$temp_dir" <<<"$output" &&
            echo true || echo false)"
    rm -rf -- "$temp_dir"
    __clean_temp_files
}

__run_make_temp_file() {
    local temp_file=""

    temp_file=$(_make_temp_file)
    __test_path_exists "Create temporary file." "true" "$temp_file"
    __test_equal "File is under TEMP_DIR_TASK." \
        "$TEMP_DIR_TASK" "$(dirname -- "$temp_file")"
    rm -f -- "$temp_file"
}

__run_move_file() {
    local expected_output=""
    local output=""

    __create_temp_files
    _move_file "" "$_TEMP_FILE1" "$_TEMP_FILE2"
    expected_output=$_TEMP_FILE1_CONTENT
    output=$(<"$_TEMP_FILE1")
    __test_equal "" "$expected_output" "$output"
    expected_output=$_TEMP_FILE2_CONTENT
    output=$(<"$_TEMP_FILE2")
    __test_equal "" "$expected_output" "$output"
    __clean_temp_files

    __create_temp_files
    _move_file "rename" "$_TEMP_FILE1" "$_TEMP_FILE1"
    expected_output=$_TEMP_FILE1_CONTENT
    output=$(<"$_TEMP_FILE1")
    __test_equal "skip" "$expected_output" "$output"
    __clean_temp_files

    __create_temp_files
    _move_file "skip" "$_TEMP_FILE1" "$_TEMP_FILE2"
    expected_output=$_TEMP_FILE1_CONTENT
    output=$(<"$_TEMP_FILE1")
    __test_equal "skip" "$expected_output" "$output"
    expected_output=$_TEMP_FILE2_CONTENT
    output=$(<"$_TEMP_FILE2")
    __test_equal "skip" "$expected_output" "$output"
    __clean_temp_files

    __create_temp_files
    _move_file "safe_overwrite" "$_TEMP_FILE1" "$_TEMP_FILE2"
    expected_output=$_TEMP_FILE1_CONTENT
    output=$(<"$_TEMP_FILE2")
    __test_equal "safe_overwrite" "$expected_output" "$output"
    __clean_temp_files

    __create_temp_files
    _move_file "rename" "$_TEMP_FILE1" "$_TEMP_FILE2"
    expected_output=$_TEMP_FILE2_CONTENT
    output=$(<"$_TEMP_FILE2")
    __test_equal "rename" "$expected_output" "$output"
    expected_output=$_TEMP_FILE1_CONTENT
    output=$(<"$_TEMP_FILE2 (2)")
    __test_equal "rename" "$expected_output" "$output"
    __clean_temp_files

    __create_temp_files
    _move_file "skip" "$_TEMP_FILE1" "$_TEMP_DIR_TEST/moved"
    expected_output=$_TEMP_FILE1_CONTENT
    output=$(<"$_TEMP_DIR_TEST/moved")
    __test_equal "skip moves when destination is free." "$expected_output" "$output"
    __test_path_exists "Source removed after skip move." "false" "$_TEMP_FILE1"
    __clean_temp_files

    __create_temp_files
    _move_file "rename" "$_TEMP_FILE1" "$_TEMP_DIR_TEST/renamed.txt"
    expected_output=$_TEMP_FILE1_CONTENT
    output=$(<"$_TEMP_DIR_TEST/renamed.txt")
    __test_equal "rename to a new name." "$expected_output" "$output"
    __test_path_exists "Source removed after rename." "false" "$_TEMP_FILE1"
    __clean_temp_files
}

__run_move_file_errors() {
    __test_exit_code "Missing source and destination." 1 _move_file "skip" "" ""
    __test_exit_code "Non-existent source file." 1 \
        _move_file "skip" "$_TEMP_DIR/missing_src" "$_TEMP_DIR/missing_dst"

    __create_temp_files
    cp -- "$_TEMP_FILE1" "$_TEMP_FILE2"
    __test_exit_code "Safe overwrite with identical files." 0 \
        _move_file "safe_overwrite" "$_TEMP_FILE1" "$_TEMP_FILE2"
    printf "" >"$_TEMP_FILE1"
    __test_exit_code "Safe overwrite with zero-byte source." 1 \
        _move_file "safe_overwrite" "$_TEMP_FILE1" "$_TEMP_FILE2"
    __clean_temp_files
}

__run_parse_parameters() {
    local par_a="default"
    local par_b=""
    local par_c=""
    local par_d=""
    local par_e=""
    local other=""
    _parse_parameters "par_b=plain
        par_c='single quoted'; par_d=\"double quoted\""
    __test_equal "Unquoted value." "plain" "$par_b"
    __test_equal "Single-quoted value." "single quoted" "$par_c"
    __test_equal "Double-quoted value, same line." "double quoted" "$par_d"
    __test_equal "Unset key keeps default." "default" "$par_a"
    par_b=""
    _parse_parameters "par_b='--column:Taux d'échantillonnage,'
        par_b+='--column:Canaux'"
    __test_equal "Apostrophe inside quoted value, with append." \
        "--column:Taux d'échantillonnage,--column:Canaux" "$par_b"
    _parse_parameters "par_c='\$HOME \$(touch $_TEMP_DIR/pwned) \`id\` \"x\" \\n'"
    __test_equal "Shell metacharacters stay literal." \
        "\$HOME \$(touch $_TEMP_DIR/pwned) \`id\` \"x\" \\n" "$par_c"
    __test_equal "No command was executed." "false" \
        "$([[ -e "$_TEMP_DIR/pwned" ]] && echo true || echo false)"
    _parse_parameters "par_d=l'élément"
    __test_equal "Unquoted value with apostrophe." "l'élément" "$par_d"
    _parse_parameters "other=1; par_e='a;b'"
    __test_equal "Value with ';' is kept." "a;b" "$par_e"
    __test_equal "Name without 'par_' prefix is accepted." "1" "$other"
}

__run_precompiled_resolve_url() {
    local output=""
    local exit_code=0

    # Stub the network call; the subshell keeps the real function intact.
    __resolve_with_stub() {
        # shellcheck disable=SC2317,SC2329
        _url_grep() {
            printf "%s\n" "$1" >>"$_TEMP_DIR/url_grep_args"
            case "$1" in
            *"/releases.atom") printf "/releases/tag/v1" ;;
            *) printf "%s" "$__STUB_RESULT" ;;
            esac
        }
        _precompiled_resolve_url "$1"
    }

    output=$(_precompiled_resolve_url "https://example.com/app.tar.gz")
    __test_equal "Plain URL is returned unchanged." \
        "https://example.com/app.tar.gz" "$output"

    __STUB_RESULT="/o/r/releases/download/v1/app.tgz"
    rm -f -- "$_TEMP_DIR/url_grep_args"
    output=$(__resolve_with_stub "github|owner/repo|https.*/app.*tgz")
    __test_equal "GitHub spec returns the resolved URL." \
        "https://github.com$__STUB_RESULT" "$output"
    __test_equal "GitHub spec queries the release Atom feed and assets." \
        "https://github.com/owner/repo/releases.atom
https://github.com/owner/repo/releases/expanded_assets/v1" \
        "$(<"$_TEMP_DIR/url_grep_args")"

    __STUB_RESULT="/files/app.tar.xz"
    output=$(__resolve_with_stub "url_regex|https://example.com/dl/page|/files/.*xz")
    __test_equal "Relative match gets scheme and host." \
        "https://example.com/files/app.tar.xz" "$output"

    __STUB_RESULT="https://cdn.example.com/app.tar.xz"
    output=$(__resolve_with_stub "url_regex|https://example.com/dl|https.*xz")
    __test_equal "Absolute match is kept." "$__STUB_RESULT" "$output"

    __STUB_RESULT=""
    exit_code=0
    output=$(__resolve_with_stub "github|owner/repo|nomatch") || exit_code=$?
    __test_equal "No match returns 1." "1" "$exit_code"
    __test_equal "No match prints nothing." "" "$output"

    unset -f __resolve_with_stub
    unset __STUB_RESULT
}

__run_recent_scripts_add() {
    local fake_root="$_TEMP_DIR_TEST/root"
    local recent_dir=""
    local script_name=""
    local running_script=""
    local output=""
    local i=0

    # '_recent_scripts_add' links the running script ('$0'), so the tests
    # expect a link to this file. 'ROOT_DIR' is changed only in subshells to
    # keep the real "Accessed recently" directory untouched.
    __recent_add() {
        (
            ROOT_DIR=$fake_root
            _recent_scripts_add
        )
    }
    __recent_list() {
        find "$recent_dir" -mindepth 1 -printf '%f\n' |
            LC_ALL=C sort | tr '\n' '|'
    }

    script_name=$(_get_script_name)
    running_script=$(readlink -f -- "$SCRIPT_DIR/$(basename -- "$0")")

    __create_temp_files
    mkdir -p "$fake_root"
    recent_dir="$fake_root/$(_i18n 'Accessed recently')"

    __recent_add
    __test_equal "Creates the directory and one numbered link." \
        "01 $script_name|" "$(__recent_list)"
    __test_equal "The link points to the running script." \
        "$running_script" "$(readlink -f -- "$recent_dir/01 $script_name")"

    __recent_add
    __test_equal "Running again does not duplicate the link." \
        "01 $script_name|" "$(__recent_list)"

    # The running script goes first and the older entries are renumbered.
    ln -s -- "$_TEMP_FILE1" "$recent_dir/02 other1"
    ln -s -- "$_TEMP_FILE2" "$recent_dir/03 other2"
    __recent_add
    __test_equal "Running script goes first, others are renumbered." \
        "01 $script_name|02 other1|03 other2|" "$(__recent_list)"

    # A script that is already in the list moves to the top.
    rm -f -- "$recent_dir/01 $script_name"
    ln -s -- "$running_script" "$recent_dir/03 $script_name"
    __recent_add
    __test_equal "Existing entry moves to the top." \
        "01 $script_name|02 other1|03 other2|" "$(__recent_list)"

    # Broken links are removed.
    ln -s -- "$_TEMP_DIR_TEST/missing" "$recent_dir/09 broken"
    __recent_add
    __test_equal "Broken links are removed." \
        "01 $script_name|02 other1|03 other2|" "$(__recent_list)"

    # Only the most recent links are kept.
    rm -rf -- "$recent_dir"
    mkdir -p "$recent_dir"
    for ((i = 1; i <= 20; i++)); do
        ln -s -- "$_TEMP_FILE1" "$recent_dir/$(printf '%02d' "$i") old$i"
    done
    __recent_add
    __test_equal "Keeps at most ACCESSED_RECENTLY_LINKS_TO_KEEP links." \
        "$ACCESSED_RECENTLY_LINKS_TO_KEEP" \
        "$(find "$recent_dir" -maxdepth 1 -type l | wc -l)"
    __test_path_exists "Newest link is kept at the top." "true" \
        "$recent_dir/01 $script_name"
    __test_path_exists "Oldest links are removed." "false" "$recent_dir/20 old20"

    # A read-only directory returns 1 (root ignores permissions).
    if ((EUID != 0)); then
        chmod a-w "$recent_dir"
        output=$(
            ROOT_DIR=$fake_root
            _recent_scripts_add
            printf "%s" "$?"
        )
        chmod u+w "$recent_dir"
        __test_equal "Read-only directory returns 1." "1" "$output"
    fi

    unset -f __recent_add __recent_list
    __clean_temp_files
}

__run_run_function_parallel() {
    local output=""

    _storage_text_clean
    export -f __parallel_test_task _storage_text_write
    local -a items=("alpha" "beta")
    _run_function_parallel "items" "2" "__parallel_test_task"
    output=$(_storage_text_read_all)
    _storage_text_clean

    __test_equal "Parallel task writes first item." "true" \
        "$(grep --quiet "alpha" <<<"$output" && echo true || echo false)"
    __test_equal "Parallel task writes second item." "true" \
        "$(grep --quiet "beta" <<<"$output" && echo true || echo false)"

    _storage_text_clean
    items=()
    _run_function_parallel "items" "1" "__parallel_test_task"
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Empty item list runs nothing." "" "$output"
}

_main_task() {
    _storage_text_write "$1|$2"
}

__run_run_task_parallel() {
    local output=""

    _storage_text_clean
    export -f _main_task
    local -a items=()
    _run_task_parallel "items" "$_TEMP_DIR/out" "1"
    output=$(_storage_text_read_all)
    __test_equal "Empty task list runs nothing." "" "$output"

    _storage_text_clean
    items=("alpha" "beta")
    _run_task_parallel "items" "$_TEMP_DIR/o'ut" "2"
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Parallel task receives the first item." "true" \
        "$(grep --quiet "alpha|$_TEMP_DIR/o'ut" <<<"$output" &&
            echo true || echo false)"
    __test_equal "Parallel task receives the second item." "true" \
        "$(grep --quiet "beta|$_TEMP_DIR/o'ut" <<<"$output" &&
            echo true || echo false)"
}

__is_gui_session_with() {
    DISPLAY=$1 WAYLAND_DISPLAY=$2 _is_gui_session
}

__is_qt_desktop_with() {
    XDG_CURRENT_DESKTOP=$1 _is_qt_desktop
}

__run_session_environment() {
    local saved_script_env="$_TEMP_DIR/session_env.sh"

    __test_exit_code "DISPLAY marks a GUI session." 0 \
        __is_gui_session_with ":1" ""
    __test_exit_code "WAYLAND_DISPLAY marks a GUI session." 0 \
        __is_gui_session_with "" "wayland-0"
    __test_exit_code "No display is not a GUI session." 1 \
        __is_gui_session_with "" ""

    __test_exit_code "KDE is a Qt desktop." 0 __is_qt_desktop_with "KDE"
    __test_exit_code "LXQt is a Qt desktop." 0 __is_qt_desktop_with "lxqt"
    __test_exit_code "GNOME is not a Qt desktop." 1 __is_qt_desktop_with "GNOME"
    __test_exit_code "Empty desktop is not Qt." 1 __is_qt_desktop_with ""

    __save_script_env "$saved_script_env"
    _unset_global_variables_file_manager
    __test_exit_code "No file manager variables." 1 _is_file_manager_session

    NAUTILUS_SCRIPT_SELECTED_URIS="file:///tmp/a"
    __test_exit_code "Nautilus selection marks a file manager session." 0 \
        _is_file_manager_session

    FOO_SCRIPT_BAR="1"
    __UNIT_TEST_KEEP_VALUE="kept"
    _unset_global_variables_file_manager
    __test_equal "File manager variables are unset." "true" \
        "$([[ -z ${FOO_SCRIPT_BAR:-} && -z ${NAUTILUS_SCRIPT_SELECTED_URIS:-} ]] &&
            echo true || echo false)"
    __test_equal "Unrelated variables stay set." "kept" "$__UNIT_TEST_KEEP_VALUE"
    unset "__UNIT_TEST_KEEP_VALUE"

    __test_exit_code "Session ended after unsetting variables." 1 \
        _is_file_manager_session

    __restore_script_env "$saved_script_env"
}

__run_storage_text() {
    # Test all functions related to the storage text feature:
    # '_storage_text_clean'
    # '_storage_text_read_all'
    # '_storage_text_write'

    local expected_output=""
    local output=""

    _storage_text_write "Line"
    _storage_text_write "Line"
    _storage_text_write "Line"

    expected_output="Line${ITEM_SEP}Line${ITEM_SEP}Line"
    expected_output+=$ITEM_SEP
    output=$(_storage_text_read_all)
    _storage_text_clean

    __test_equal "Write/read the compiled result." "$expected_output" "$output"

}

__run_storage_text_edge_cases() {
    local output=""
    local file_count=0

    _storage_text_clean
    _storage_text_write ""
    _storage_text_write $'\n'
    file_count=$(find "$TEMP_DIR_STORAGE_TEXT" -type f 2>/dev/null | wc -l)
    __test_equal "Empty write creates no files." "0" "$file_count"

    _storage_text_write "alpha"
    _storage_text_clean
    output=$(_storage_text_read_all)
    __test_equal "Clean removes stored text." "" "$output"

    _storage_text_clean
    _storage_text_write "a"
    _storage_text_write "ccc"
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Larger chunks are read first." \
        "ccc${ITEM_SEP}a${ITEM_SEP}" "$output"
}

__run_str_collapse_char() {
    local input=""
    local expected_output=""
    local output=""

    input=""
    expected_output=""
    output=$(_str_collapse_char "$input" "x")
    __test_equal "$input" "$expected_output" "$output"

    input="x123xx123x"
    expected_output="123x123"
    output=$(_str_collapse_char "$input" "x")
    __test_equal "$input" "$expected_output" "$output"

    input="xxx"
    expected_output=""
    output=$(_str_collapse_char "$input" "x")
    __test_equal "$input" "$expected_output" "$output"

    input="abc"
    expected_output="abc"
    output=$(_str_collapse_char "$input" "x")
    __test_equal "$input" "$expected_output" "$output"

    input="xabcx"
    expected_output="abc"
    output=$(_str_collapse_char "$input" "x")
    __test_equal "$input" "$expected_output" "$output"
}

__run_str_human_readable_path() {
    local input=""
    local expected_output=""
    local output=""
    local saved_input_files=""

    __create_temp_files
    saved_input_files=$INPUT_FILES
    INPUT_FILES="$_TEMP_FILE1"

    input="$_TEMP_FILE1"
    expected_output="file1"
    output=$(_str_human_readable_path "$input")
    __test_equal "Relative path in working directory." "$expected_output" "$output"

    if [[ -n "$HOME" ]]; then
        input="$HOME/Documents/file.txt"
        expected_output=$'~/Documents/file.txt'
        output=$(_str_human_readable_path "$input")
        __test_equal "Home directory shortened." "$expected_output" "$output"

        input=$HOME
        expected_output=$HOME
        output=$(_str_human_readable_path "$input")
        __test_equal "Bare home directory stays absolute." \
            "$expected_output" "$output"
    fi

    input="./file.txt"
    expected_output="file.txt"
    output=$(_str_human_readable_path "$input")
    __test_equal "Leading dot slash is removed." "$expected_output" "$output"

    INPUT_FILES=$saved_input_files
    __clean_temp_files
}

__run_str_sort() {
    local input=""
    local expected_output=""
    local output=""
    local separator=$'\r'

    input=""
    expected_output=""
    output=$(_str_sort "$input" "$separator" "false")
    __test_equal "$input" "$expected_output" "$output"

    input="Line1"$'\r'"Line2"
    expected_output="Line1"$'\r'"Line2"
    output=$(_str_sort "$input" "$separator" "false")
    __test_equal "$input" "$expected_output" "$output"

    input="Line2"$'\r'"Line1"
    expected_output="Line1"$'\r'"Line2"
    output=$(_str_sort "$input" "$separator" "false")
    __test_equal "$input" "$expected_output" "$output"

    input="10"$'\r'"2"
    expected_output="2"$'\r'"10"
    output=$(_str_sort "$input" "$separator" "false")
    __test_equal "$input" "$expected_output" "$output"

    input="10"$'\r'"2"$'\r'"2"
    expected_output="2"$'\r'"10"
    output=$(_str_sort "$input" "$separator" "true")
    __test_equal "$input" "$expected_output" "$output"

    input="10"$'\r'"2"$'\r'"2"
    expected_output="2"$'\r'"2"$'\r'"10"
    output=$(_str_sort "$input" "$separator" "false")
    __test_equal "Keep duplicates." "$expected_output" "$output"
}

__run_strip_filename_extension() {
    local input=""
    local expected_output=""
    local output=""

    input=""
    expected_output=""
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.txt"
    expected_output="File"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input=".File.txt"
    expected_output=".File"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.tar.gz"
    expected_output="File"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.txt.tar.gz"
    expected_output="File.txt"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File.txt.gpg"
    expected_output="File.txt"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="File"
    expected_output="File"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/File.txt"
    expected_output="/tmp/File"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/.File.txt"
    expected_output="/tmp/.File"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/.File"
    expected_output="/tmp/.File"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/File.thisisnotanextension"
    expected_output="/tmp/File.thisisnotanextension"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/File"
    expected_output="/tmp/File"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/tmp/File !@#$%&*()_"$'\n'"+.txt"
    expected_output="/tmp/File !@#$%&*()_"$'\n'"+"
    output=$(_strip_filename_extension "$input")
    __test_equal "$input" "$expected_output" "$output"
}

__run_text_remove_empty_lines() {
    local input=""
    local expected_output=""
    local output=""

    input=""
    expected_output=""
    output=$(_text_remove_empty_lines "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="Line1"$'\n'"Line2"
    expected_output="Line1"$'\n'"Line2"
    output=$(_text_remove_empty_lines "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="Line1"$'\n'"Line2"$'\n'
    expected_output="Line1"$'\n'"Line2"
    output=$(_text_remove_empty_lines "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="Line1"$'\n'"Line2"$'\n'$'\n'
    expected_output="Line1"$'\n'"Line2"
    output=$(_text_remove_empty_lines "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="Line1"$'\n'$'\n'"Line2"
    expected_output="Line1"$'\n'"Line2"
    output=$(_text_remove_empty_lines "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="Line1"$'\n'"  "$'\n'"Line2"
    expected_output="Line1"$'\n'"Line2"
    output=$(_text_remove_empty_lines "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="Line1"$'\n'" "$'\t'$'\n'"Line2"
    expected_output="Line1"$'\n'"Line2"
    output=$(_text_remove_empty_lines "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="Line1"$'\n'$'\r'$'\n'"Line2"
    expected_output="Line1"$'\n'"Line2"
    output=$(_text_remove_empty_lines "$input")
    __test_equal "$input" "$expected_output" "$output"
}

__run_text_remove_pwd() {
    local input=""
    local expected_output=""
    local output=""
    local saved_input_files=""

    __create_temp_files
    saved_input_files=$INPUT_FILES
    INPUT_FILES="$_TEMP_FILE1"

    input="$_TEMP_FILE1"
    expected_output="file1"
    output=$(_text_remove_pwd "$input")
    __test_equal "Replace working directory prefix." "$expected_output" "$output"

    input="/other/path/file.txt"
    expected_output="/other/path/file.txt"
    output=$(_text_remove_pwd "$input")
    __test_equal "Unrelated path unchanged." "$expected_output" "$output"

    input="${_TEMP_DIR_TEST}/a ${_TEMP_DIR_TEST}/b"
    expected_output="a b"
    output=$(_text_remove_pwd "$input")
    __test_equal "Replace every working directory prefix." \
        "$expected_output" "$output"

    INPUT_FILES=$saved_input_files
    __clean_temp_files
}

__run_text_uri_decode() {
    local input=""
    local expected_output=""
    local output=""

    input="file:///home/user%20name/file%20name.txt"
    expected_output="/home/user name/file name.txt"
    output=$(_text_uri_decode "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="file:///tmp/test.txt"
    expected_output="/tmp/test.txt"
    output=$(_text_uri_decode "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="/plain/path"
    expected_output="/plain/path"
    output=$(_text_uri_decode "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="file:///tmp/50%25.pdf"
    expected_output="/tmp/50%.pdf"
    output=$(_text_uri_decode "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="file:///tmp/100%25%20complete.txt"
    expected_output="/tmp/100% complete.txt"
    output=$(_text_uri_decode "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="file:///tmp/report%25s.txt"
    expected_output="/tmp/report%s.txt"
    output=$(_text_uri_decode "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="file:///home/u/100% real.txt"
    expected_output="/home/u/100% real.txt"
    output=$(_text_uri_decode "$input")
    __test_equal "$input" "$expected_output" "$output"

    input="file:///tmp/100%zz.txt"
    expected_output="/tmp/100%zz.txt"
    output=$(_text_uri_decode "$input")
    __test_equal "$input" "$expected_output" "$output"

    input='file:///tmp/a\nb\tc.txt'
    expected_output='/tmp/a\nb\tc.txt'
    output=$(_text_uri_decode "$input")
    __test_equal "Literal backslash-n and backslash-t." "$expected_output" "$output"

    input='file:///tmp/a\\b.txt'
    expected_output='/tmp/a\\b.txt'
    output=$(_text_uri_decode "$input")
    __test_equal "Literal double backslash." "$expected_output" "$output"

    input="file:///tmp/a%5Cnb.txt"
    expected_output='/tmp/a\nb.txt'
    output=$(_text_uri_decode "$input")
    __test_equal "Encoded backslash followed by n." "$expected_output" "$output"

    input="file:///tmp/%C3%A9%e3%81%82.txt"
    expected_output="/tmp/éあ.txt"
    output=$(_text_uri_decode "$input")
    __test_equal "UTF-8 and lowercase hex." "$expected_output" "$output"

    input=""
    expected_output=""
    output=$(_text_uri_decode "$input")
    __test_equal "Empty URI." "$expected_output" "$output"

    input="file://"
    expected_output=""
    output=$(_text_uri_decode "$input")
    __test_equal "file:// without a path." "$expected_output" "$output"
}

__run_url_grep() {
    __test_exit_code "Empty URL returns 1." 1 _url_grep "" "regex"
    __test_exit_code "Empty regex returns 1." 1 _url_grep "https://example.com" ""
}

__run_validate_files_count() {
    local message_file="$_TEMP_DIR/validate_count_message"
    local -a items=("a" "b")
    local -a empty_items=()
    local output=""

    __test_exit_code "Count within the default limits." 0 \
        _validate_files_count "${#items[@]}" "file" "" "" "" "" ""
    __test_exit_code "Count equal to the minimum." 0 \
        _validate_files_count "${#items[@]}" "file" "" "" "2" "" ""
    __test_exit_code "Count equal to the maximum." 0 \
        _validate_files_count "${#items[@]}" "file" "" "" "" "2" ""

    printf "" >"$message_file"
    __test_exit_code "No files exits." 2 \
        __invoke_guarded "$message_file" \
        _validate_files_count "${#empty_items[@]}" "file" "" "" "" "" ""
    output=$(<"$message_file")
    __test_equal "No files message." \
        "$(_i18n "You must select") $(_i18n "files")!" "$output"

    __test_exit_code "No directories exits." 2 \
        __invoke_guarded "$message_file" \
        _validate_files_count "${#empty_items[@]}" "directory" "" "" "" "" ""
    output=$(<"$message_file")
    __test_equal "No directories message." \
        "$(_i18n "You must select") $(_i18n "directories")!" "$output"

    __test_exit_code "No files or directories exits." 2 \
        __invoke_guarded "$message_file" \
        _validate_files_count "${#empty_items[@]}" "all" "" "" "" "" ""
    output=$(<"$message_file")
    __test_equal "No files or directories message." \
        "$(_i18n "You must select") $(_i18n "files or directories")!" "$output"

    __test_exit_code "Empty type exits." 2 \
        __invoke_guarded "$message_file" \
        _validate_files_count "${#empty_items[@]}" "" "" "" "" "" ""
    output=$(<"$message_file")
    __test_equal "Empty type message." \
        "$(_i18n "Invalid input file!")" "$output"

    __test_exit_code "MIME filter with no matches exits." 2 \
        __invoke_guarded "$message_file" \
        _validate_files_count "${#empty_items[@]}" "file" "" "text/" "" "" ""
    output=$(<"$message_file")
    __test_equal "MIME filter message." \
        "$(_i18n "Invalid input file!")" "$output"

    __test_exit_code "Extension filter with no matches exits." 2 \
        __invoke_guarded "$message_file" \
        _validate_files_count "${#empty_items[@]}" "file" "txt|pdf" "" "" "" ""
    output=$(<"$message_file")
    __test_equal "Extension filter message." \
        "$(_i18n "You must select files with the extension:") txt, pdf!" \
        "$output"

    __test_exit_code "Below the minimum exits." 2 \
        __invoke_guarded "$message_file" \
        _validate_files_count "${#items[@]}" "file" "" "" "3" "" ""
    output=$(<"$message_file")
    __test_equal "Minimum message." \
        "$(_i18n "You must select at least") 3 $(_i18n "files")!" "$output"

    items=("a" "b" "c")
    __test_exit_code "Above the maximum exits." 2 \
        __invoke_guarded "$message_file" \
        _validate_files_count "${#items[@]}" "file" "" "" "" "1" ""
    output=$(<"$message_file")
    __test_equal "Maximum message." \
        "$(_i18n "You must select up to") 1 $(_i18n "files")!" "$output"
}

__run_xdg_get_default_app() {
    local message_file="$_TEMP_DIR/xdg_message"
    local exit_code=0

    # Hide the MIME tools so that no default application is found.
    # shellcheck disable=SC2329
    __xdg_without_tools() {
        # shellcheck disable=SC2317,SC2329
        (
            _command_exists() { return 1; }
            "$@"
        )
    }

    __test_exit_code "Quiet mode returns 1 without a default." 1 \
        __xdg_without_tools _xdg_get_default_app "x-test/none" "true"

    rm -f "$message_file"
    __invoke_guarded "$message_file" __xdg_without_tools \
        _xdg_get_default_app "x-test/none" "false" || exit_code=$?
    __test_equal "Non-quiet mode exits the script." "2" "$exit_code"
    __test_equal "Non-quiet mode shows the MIME type in the error." \
        "true" "$([[ "$(<"$message_file")" == *"'x-test/none'"* ]] &&
            printf true || printf false)"

    unset -f __xdg_without_tools
}

__run_get_file_encoding() {
    local expected_output=""
    local output=""

    __create_temp_files
    output=$(_get_file_encoding "$_TEMP_FILE1")
    __test_equal "Encoding is not empty." "false" \
        "$([[ -z "$output" ]] && echo true || echo false)"

    output=$(_get_file_encoding "$_TEMP_DIR/nonexistent_file")
    expected_output=""
    __test_equal "Non-existent file returns empty." "$expected_output" "$output"

    __clean_temp_files
}

__run_get_file_mime() {
    local expected_output=""
    local output=""

    __create_temp_files
    output=$(_get_file_mime "$_TEMP_FILE1")
    __test_equal "MIME type is not empty." "false" "$([[ -z "$output" ]] && echo true || echo false)"
    __test_equal "MIME type contains text." "true" \
        "$(grep --quiet "text" <<<"$output" && echo true || echo false)"

    output=$(_get_file_mime "$_TEMP_DIR/nonexistent_file")
    expected_output=""
    __test_equal "Non-existent file returns empty." "$expected_output" "$output"

    output=$(_get_file_mime "$_TEMP_DIR_TEST")
    expected_output="inode/directory"
    __test_equal "Directory MIME type." "$expected_output" "$output"

    __clean_temp_files
}

__run_validate_file_mime() {
    local output=""

    _storage_text_clean
    __create_temp_files

    _validate_file_mime "$_TEMP_FILE1" "text/" ""
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Valid text file passes MIME check." "true" \
        "$(grep --quiet "$_TEMP_FILE1" <<<"$output" && echo true || echo false)"

    _validate_file_mime "$_TEMP_FILE1" "image/" ""
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Invalid MIME type is rejected." "" "$output"

    _validate_file_mime "$_TEMP_FILE1" "text+plain" ""
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Plus in a MIME pattern is literal." "" "$output"

    _validate_file_mime "$_TEMP_FILE1" "" "us-ascii"
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Matching skip encoding is rejected." "" "$output"

    _validate_file_mime "$_TEMP_FILE1" "" "image/"
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Unmatched skip encoding is accepted." "true" \
        "$(grep --quiet "$_TEMP_FILE1" <<<"$output" && echo true || echo false)"

    _validate_file_mime "$_TEMP_FILE1" "" ""
    output=$(_storage_text_read_all)
    _storage_text_clean
    __test_equal "Empty patterns accept the file." "true" \
        "$(grep --quiet "$_TEMP_FILE1" <<<"$output" && echo true || echo false)"

    __clean_temp_files
}

__parallel_test_task() {
    _storage_text_write "$1"
}

__run_validate_file_mime_parallel() {
    local -a files=()
    local file=""
    local found_1="false"
    local found_2="false"
    _storage_text_clean
    __create_temp_files
    files=("$_TEMP_FILE1" "$_TEMP_FILE2")
    _validate_file_mime_parallel "files" "text/" ""
    _storage_text_clean
    __test_equal "Parallel MIME validation keeps text files." "2" \
        "${#files[@]}"
    for file in "${files[@]}"; do
        [[ "$file" == "$_TEMP_FILE1" ]] && found_1="true"
        [[ "$file" == "$_TEMP_FILE2" ]] && found_2="true"
    done
    __test_equal "First file is valid." "true" "$found_1"
    __test_equal "Second file is valid." "true" "$found_2"
    _storage_text_clean
    files=("$_TEMP_FILE1" "$_TEMP_FILE2")
    _validate_file_mime_parallel "files" "image/" ""
    _storage_text_clean
    __test_equal "Parallel MIME validation rejects non-images." "0" \
        "${#files[@]}"
    __clean_temp_files
}

__run_gio_translate_path() {
    local output=""
    local exit_code=0

    __create_temp_files

    output=$(_gio_translate_path "$_TEMP_FILE1") || exit_code=$?
    __test_equal "Local path is kept." "$_TEMP_FILE1" "$output"
    __test_equal "Local path returns 0." "0" "$exit_code"

    exit_code=0
    output=$(_gio_translate_path "$_TEMP_DIR_TEST/missing") || exit_code=$?
    __test_equal "Missing path is returned unchanged." \
        "$_TEMP_DIR_TEST/missing" "$output"
    __test_equal "Missing path returns 1." "1" "$exit_code"

    __clean_temp_files
}

__run_tarball_extract() {
    local src="$_TEMP_DIR_TEST/src"
    local out="$_TEMP_DIR_TEST/out"

    __create_temp_files

    __test_exit_code "Unsupported extension returns 1." 1 \
        _tarball_extract "$_TEMP_FILE1" "$out"

    # Archive with a top-level directory: the directory is stripped.
    mkdir -p "$src/top"
    printf "a" >"$src/top/a.txt"
    tar --create --gzip --file="$_TEMP_DIR_TEST/top.tar.gz" \
        --directory="$src" top
    _tarball_extract "$_TEMP_DIR_TEST/top.tar.gz" "$out"
    __test_path_exists "Top-level directory is stripped." "true" "$out/a.txt"
    __test_path_exists "Top-level directory is not recreated." "false" "$out/top"
    __test_path_exists "Source is kept by default." "true" \
        "$_TEMP_DIR_TEST/top.tar.gz"

    # Flat archive: nothing is stripped.
    rm -rf "$out"
    tar --create --gzip --file="$_TEMP_DIR_TEST/flat.tgz" \
        --directory="$src/top" a.txt
    _tarball_extract "$_TEMP_DIR_TEST/flat.tgz" "$out" "true"
    __test_path_exists "Flat archive is extracted." "true" "$out/a.txt"
    __test_path_exists "Source is removed with par_remove." "false" \
        "$_TEMP_DIR_TEST/flat.tgz"

    __clean_temp_files
}

__run_run_in_sandbox() {
    local output=""
    local out_dir="$_TEMP_DIR/sandbox_out"
    mkdir --parents -- "$out_dir"
    output=$(_run_in_sandbox "" "false" echo "ok")
    __test_equal "Sandbox runs a simple command." "ok" "$output"
    _run_in_sandbox "$out_dir" "false" touch "$out_dir/a" 2>/dev/null
    __test_equal "Sandbox allows writing in the output directory." \
        "true" "$([[ -e "$out_dir/a" ]] && echo true || echo false)"
    _run_in_sandbox "" "false" touch "$HOME/sandbox_test" 2>/dev/null
    __test_equal "Sandbox blocks writing in the home directory." \
        "false" "$([[ -e "$HOME/sandbox_test" ]] && echo true || echo false)"
    rm -f -- "$HOME/sandbox_test"

    local home_dir=""
    home_dir=$(mktemp --directory --tmpdir="$HOME" ".sandbox_test.XXXXXX")
    touch -- "$home_dir/secret" "$home_dir/input"
    _run_in_sandbox "" "false" touch "$home_dir/input_new" 2>/dev/null
    __test_equal "Sandbox exposes the input directory as read-only." \
        "false" "$([[ -e "$home_dir/input_new" ]] && echo true || echo false)"
    _run_in_sandbox "$home_dir" "false" touch "$home_dir/output_new"
    __test_equal "Sandbox allows writing in the output directory under home." \
        "true" "$([[ -e "$home_dir/output_new" ]] && echo true || echo false)"
    rm -rf -- "$home_dir"

    # Without network, only the loopback interface exists (2 header lines).
    output=$(_run_in_sandbox "" "false" bash -c "wc -l </proc/net/dev")
    __test_equal "Sandbox blocks the network." "3" "$output"

    # Fallback when the sandbox is not available.
    SANDBOX_AVAILABLE="false" _run_in_sandbox "" "false" \
        touch "$HOME/sandbox_test" 2>/dev/null
    __test_equal "Command runs without sandbox when it is not available." \
        "true" "$([[ -e "$HOME/sandbox_test" ]] && echo true || echo false)"
    rm -f -- "$HOME/sandbox_test"
}
_main "$@"
