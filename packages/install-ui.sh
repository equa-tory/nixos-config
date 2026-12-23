#!/usr/bin/env bash
# Small keyboard-driven interface. Non-interactive sessions keep the text interface.

ui_init() {
    UI_ACTIVE=0 UI_NOTICE='' UI_DETAILS=''
    if [[ -t 0 && -t 1 && ${TERM:-dumb} != dumb ]]; then UI_ACTIVE=1; fi
}

ui_header() {
    local title=$1 tip=$2
    printf '\033[H\033[2J\033[1;36m  TORII INSTALLER\033[0m\n\n'
    printf '\033[1m  %s\033[0m\n' "$title"
    [[ -z $tip ]] || printf '\033[90m  %s\033[0m\n' "$tip"
    if [[ -n ${UI_NOTICE:-} ]]; then printf '\n\033[1;31m  %s\033[0m\n' "$UI_NOTICE"; fi
    UI_NOTICE=''
    if [[ -n ${UI_DETAILS:-} ]]; then printf '\n%s\n' "$UI_DETAILS"; fi
    echo
}

# read -n handles terminal mode internally, so interrupts cannot leave it in raw mode.
ui_key() {
    local first next last
    UI_KEY=''
    IFS= read -rsn1 first || { UI_KEY=QUIT; return; }
    case "$first" in
        '') UI_KEY=ENTER ;;
        $'\e')
            if IFS= read -rsn1 -t 0.1 next; then
                if [[ $next == '[' || $next == 'O' ]] && IFS= read -rsn1 -t 0.1 last; then
                    case "$last" in A) UI_KEY=UP ;; B) UI_KEY=DOWN ;; C) UI_KEY=RIGHT ;; D) UI_KEY=LEFT ;; *) UI_KEY=OTHER ;; esac
                else UI_KEY=OTHER; fi
            else UI_KEY=BACK; fi ;;
        $'\177'|$'\b') UI_KEY=BACKSPACE ;;
        $'\004') UI_KEY=QUIT ;;
        $'\t') UI_KEY=TAB ;;
        *) UI_KEY=$first ;;
    esac
}

# Sets UI_ACTION to select/back/quit and UI_INDEX to the selected option.
ui_select() {
    local title=$1 tip=$2 index=$3; shift 3
    local -a options=("$@")
    local i rows columns details_lines=0 visible first last
    read -r rows columns < <(stty size 2>/dev/null || true) || true
    [[ ${rows:-} =~ ^[0-9]+$ ]] && (( rows >= 12 )) || rows=24
    if [[ -n ${UI_DETAILS:-} ]]; then details_lines=$(printf '%s\n' "$UI_DETAILS" | wc -l); fi
    visible=$((rows - 12 - details_lines)); (( visible >= 3 )) || visible=3
    (( index >= 0 && index < ${#options[@]} )) || index=0
    while :; do
        ui_header "$title" "$tip"
        first=0
        if (( index >= visible )); then first=$((index - visible + 1)); fi
        last=$((first + visible)); (( last <= ${#options[@]} )) || last=${#options[@]}
        if (( first > 0 )); then printf '\033[90m    ... more above\033[0m\n'; fi
        for ((i=first; i<last; i++)); do
            if (( i == index )); then printf '\033[1;36m  > %s\033[0m\n' "${options[$i]}"
            else printf '    %s\n' "${options[$i]}"; fi
        done
        if (( last < ${#options[@]} )); then printf '\033[90m    ... more below\033[0m\n'; fi
        printf '\n\033[90m  Up/Down: move   Enter/Space: select   Esc: back\033[0m\n'
        ui_key
        case "$UI_KEY" in
            UP|k) index=$(( (index + ${#options[@]} - 1) % ${#options[@]} )) ;;
            DOWN|TAB|j) index=$(( (index + 1) % ${#options[@]} )) ;;
            ENTER|' ') UI_ACTION=select; UI_INDEX=$index; return 0 ;;
            BACK|b) UI_ACTION=back; UI_INDEX=$index; return 0 ;;
            QUIT|q) UI_ACTION=quit; UI_INDEX=$index; return 0 ;;
        esac
    done
}

# Text field with keyboard-accessible Continue, Back and Quit buttons.
ui_input() {
    local title=$1 tip=$2 value=$3 focus=0 replace=1 label i
    local -a buttons=('Continue' 'Back' 'Quit')
    while :; do
        ui_header "$title" "$tip"
        if (( focus == 0 )); then printf '\033[1;36m  > %s_\033[0m\n\n' "$value"; else printf '    %s\n\n' "$value"; fi
        for i in 1 2 3; do
            label=${buttons[i-1]}
            if (( focus == i )); then printf '\033[1;36m  [%s]\033[0m' "$label"; else printf '  [%s]' "$label"; fi
        done
        printf '\n\n\033[90m  Type and press Enter. Tab/arrows: buttons   Esc: back\033[0m\n'
        ui_key
        case "$UI_KEY" in
            BACK) UI_ACTION=back; return 0 ;;
            QUIT) UI_ACTION=quit; return 0 ;;
            UP) focus=0 ;;
            DOWN) if (( focus == 0 )); then focus=1; fi ;;
            TAB) focus=$(( (focus + 1) % 4 )) ;;
            LEFT) if (( focus > 1 )); then ((focus-=1)); fi ;;
            RIGHT) if (( focus > 0 && focus < 3 )); then ((focus+=1)); fi ;;
            ENTER)
                case "$focus" in
                    0|1) UI_ACTION=select; UI_VALUE=$value; return 0 ;;
                    2) UI_ACTION=back; return 0 ;;
                    3) UI_ACTION=quit; return 0 ;;
                esac ;;
            BACKSPACE) if (( focus == 0 )); then value=${value%?}; replace=0; fi ;;
            OTHER) ;;
            *)
                if (( focus == 0 )) && [[ ${#UI_KEY} == 1 && $UI_KEY == [[:print:]] ]]; then
                    if (( replace )); then value=''; replace=0; fi
                    value+=$UI_KEY
                fi ;;
        esac
    done
}

# A simple selection screen with explicit Back and Quit buttons.
installer_ui_choice() {
    local title=$1 tip=$2 default=$3; shift 3
    local -a items=("$@")
    local count=${#items[@]}
    UI_DETAILS=''
    ui_select "$title" "$tip" "$default" "${items[@]}" '[ Back ]' '[ Quit ]'
    if [[ $UI_ACTION == select ]]; then
        if (( UI_INDEX == count )); then UI_ACTION=back
        elif (( UI_INDEX == count + 1 )); then UI_ACTION=quit; fi
    fi
}

# Confirmation defaults to Back, so Enter alone cannot apply changes.
installer_ui_confirm() {
    local title=$1 tip=$2 details=$3 button=$4
    UI_DETAILS=$details
    ui_select "$title" "$tip" 0 '[ Back ]' "$button" '[ Quit ]'
    if [[ $UI_ACTION == select ]]; then
        case "$UI_INDEX" in 0) UI_ACTION=back ;; 2) UI_ACTION=quit ;; esac
    fi
    UI_DETAILS=''
}
