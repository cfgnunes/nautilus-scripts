#!/usr/bin/env bash
# =============================================================================
# Description: Display a checklist menu in the terminal.
#
# Arguments: <tag> <item> <true|false> repeated for each option.
#
# Output (stdout): the selected tags, quoted and separated by spaces.
#
# Keyboard commands:
#                       <enter>: Confirms the current selection.
#                       <space>: Toggles the selected option.
#             <a> or <ctrl>+<a>: Toggles all options.
#                  <q> or <esc>: Exits the menu.
#                    <ctrl>+<c>: Exits the menu (interrupt signal).
# <up>, <left> or <shift>+<tab>: Moves the cursor up one option.
#      <down>, <right> or <tab>: Moves the cursor down one option.
#                        <home>: Moves the cursor to the first option.
#                         <end>: Moves the cursor to the last option.
#
# Returns:
#   0   if the selection was confirmed.
#   1   if the user quits with <q> or <esc>.
#   2   if the terminal is not interactive or input cannot be read.
#
# Example of usage:
#   source "checklist-menu.sh"
#   labels=("1" "Option A" true "2" "Option B" false)
#   choices=$(_checklist_menu "${labels[@]}") || return 1
#   echo "$choices"
# =============================================================================

_checklist_menu() {
    local -a tags=()
    local -a labels=()
    local -a initial_values=()
    while (($# >= 3)); do
        tags+=("$1")
        labels+=("$2")
        initial_values+=("${3,,}")
        shift 3
    done
    local labels_count=${#labels[@]}

    # Ensure that the terminal is interactive.
    [[ -t 0 ]] || return 2

    # Helper functions.
    # shellcheck disable=SC2317,SC2329
    __restore_terminal() {
        local stty=$1
        local row=$2

        [[ -n $row ]] && __cursor_to "$row"
        printf "\033[?25h" >&2 # Show the cursor.
        stty "$stty" 2>/dev/null
    }
    __cursor_to() {
        printf "\033[%s;%sH" "$1" "${2:-1}" >&2
    }
    __get_cursor_row() {
        local row=""

        IFS=";" read -rs -d "R" -p $'\E[6n' row _ || return 1
        printf "%s" "${row#*[}"
    }
    __get_key_cmd() {
        local key=""

        IFS="" read -rs -n 1 key &>/dev/null || return 1
        case "$key" in
        "") printf "confirm" ;;                     # <enter>
        " ") printf "toggle_opt" ;;                 # <space>
        $'\t') printf "down" ;;                     # <tab>
        "a" | "A" | $'\x01') printf "toggle_all" ;; # <a> or <ctrl>+<a>
        "q" | "Q") printf "quit" ;;                 # <q>
        $'\033')                                    # <esc>
            key=""
            IFS="" read -rs -n 2 -t 0.05 key &>/dev/null
            case "$key" in
            "") printf "quit" ;;               # <esc>
            "[A" | "[D" | "[Z") printf "up" ;; # <up>, <left> or <shift>+<tab>
            "[B" | "[C") printf "down" ;;      # <down> or <right>
            "[H") printf "home" ;;             # <home>
            "[F") printf "end" ;;              # <end>
            esac
            ;;
        esac
    }
    __print_menu() {
        local i_cursor=$1
        local prefix=""

        local i
        for i in "${!labels[@]}"; do
            prefix="[ ]"
            [[ ${values[i]} == "true" ]] && prefix=$'[\033[0;32m*\033[0m]'

            __cursor_to "$((start_row + i))"
            if ((i == i_cursor)); then
                printf "%s \033[7m%s\033[27m" "$prefix" "${labels[i]}" >&2
            else
                printf "%s %s" "$prefix" "${labels[i]}" >&2
            fi
        done
    }

    # Save the original terminal state to restore later.
    local old_stty=""
    old_stty=$(stty -g)

    # Turn off echoing of characters typed on the terminal.
    stty -echo

    local last_row=""
    local start_row=""

    # Restore the terminal on any exit.
    # shellcheck disable=SC2064
    trap "__restore_terminal '$old_stty'" EXIT

    # Process the 'initial_values' parameter.
    local -a values=()
    local i=""
    for i in "${!labels[@]}"; do
        values+=("${initial_values[i]:-false}")
        printf "\n" >&2
    done

    # Determine the current screen position for overwriting the options.
    printf '\033[6n' >&2
    last_row=$(__get_cursor_row) || return 1
    start_row=$((last_row - labels_count))
    # shellcheck disable=SC2064
    trap "__restore_terminal '$old_stty' '$last_row'" EXIT

    # Main loop of the menu.
    i=0
    local key_cmd=""
    printf "\033[?25l" >&2 # Hide the cursor.
    while true; do
        __print_menu "$i"

        key_cmd=$(__get_key_cmd) || return 1

        case $key_cmd in
        "confirm")
            __print_menu -1
            break
            ;;
        "toggle_opt")
            if [[ ${values[i]} == "true" ]]; then
                values[i]="false"
            else
                values[i]="true"
            fi
            ;;
        "toggle_all")
            if [[ ${values[i]} == "true" ]]; then
                values=("${values[@]/*/false}")
            else
                values=("${values[@]/*/true}")
            fi
            ;;
        "quit") return 1 ;;
        "up") i=$(((i - 1 + labels_count) % labels_count)) ;;
        "down") i=$(((i + 1) % labels_count)) ;;
        "home") i=0 ;;
        "end") i=$((labels_count - 1)) ;;
        esac
    done

    # Output the selected tags.
    local -a result=()
    for i in "${!tags[@]}"; do
        [[ ${values[i]} == "true" ]] && result+=("\"${tags[i]}\"")
    done
    printf "%s" "${result[*]}"
}
