# Uses the nearest .claude-account directory above $PWD as the Claude Code
# config (and so the logged-in account), falling back to ~/.claude.
#
# If a session on a .claude-account config hits a usage limit, you are offered a
# switch to the ~/.claude account once you exit it.
claude() {
    local dir=$PWD config_dir="" label="default" state=~/.claude.json
    while [[ $dir != / ]]; do
        if [[ -d $dir/.claude-account ]]; then
            config_dir=$dir/.claude-account
            label=${dir:t}
            state=$config_dir/.claude.json
            break
        fi
        dir=${dir:h}
    done

    local account=$(_claude_account $state)
    print -u2 "Starting Claude with the $label config ($account)"

    if [[ -z $config_dir ]]; then
        command claude "$@"
        return
    fi

    # The hooks record a limit error in $marker, and clear it again if a later
    # turn succeeds.
    local marker=$(mktemp) rc
    local hooks='{"hooks": {
        "StopFailure": [{"matcher": "rate_limit|billing_error", "hooks": [{"type": "command",
            "command": "cat > \"$CLAUDE_LIMIT_MARKER\"; printf %s \"{\\\"terminalSequence\\\": \\\"\\\\u001b]9;Claude limit reached: /exit to switch account\\\\u0007\\\"}\""}]}],
        "Stop": [{"hooks": [{"type": "command", "command": ": > \"$CLAUDE_LIMIT_MARKER\""}]}]
    }}'

    CLAUDE_LIMIT_MARKER=$marker CLAUDE_CONFIG_DIR=$config_dir command claude --settings "$hooks" "$@"
    rc=$?

    if [[ -s $marker && -t 0 && -t 1 ]]; then
        _claude_offer_switch $marker
        rc=$?
    fi

    rm -f $marker
    return $rc
}

_claude_account() {
    local account=""
    [[ -f $1 ]] && account=$(jq -r '.oauthAccount.emailAddress // empty' "$1")
    print -r -- ${account:-not logged in}
}

_claude_offer_switch() {
    local transcript=$(jq -r '.transcript_path // empty' "$1")
    local reply

    print "\nClaude hit a usage limit. Switch to $(_claude_account ~/.claude.json)?"
    read -r "reply?[c]ontinue this conversation, [n]ew session, or Enter to stay: "

    case $reply in
        c|C) env -u CLAUDE_CONFIG_DIR claude --resume "$transcript" ;;
        n|N) env -u CLAUDE_CONFIG_DIR claude ;;
    esac
}
