# Uses the nearest .claude-account directory above $PWD as the Claude Code
# config (and so the logged-in account), falling back to ~/.claude.
#
# If a .claude-account config has no usage left, you are offered a switch to the
# ~/.claude account, either at launch or once you exit a session that hit a limit.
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

    if _claude_is_interactive "$@" && _claude_is_out_of_usage $config_dir; then
        local reply
        print "\n$account has no usage left. Switch to $(_claude_account ~/.claude.json)?"
        read -r "reply?[y]es, or Enter to stay: "
        if [[ $reply == [yY]* ]]; then
            env -u CLAUDE_CONFIG_DIR claude "$@"
            return
        fi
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

# Whether the arguments open a session, rather than print and exit or run a
# subcommand such as `claude mcp`. A quoted prompt has spaces; a subcommand doesn't.
_claude_is_interactive() {
    [[ -t 0 && -t 1 ]] || return 1
    [[ -z ${argv[(r)(-p|--print|-v|--version|-h|--help)]} ]] || return 1
    [[ -z $1 || $1 == -* || $1 == *[[:space:]]* ]]
}

# /usage costs no tokens and refreshes the figures cached in .claude.json, unless
# they are under a minute or so old. Older figures mean the refresh failed, so
# they are ignored.
#
# Plans with session and weekly windows can carry on past them on usage credits
# (.spend). Usage-based seats have no windows, only the spend cap.
_claude_is_out_of_usage() {
    CLAUDE_CONFIG_DIR=$1 command claude -p /usage --safe-mode --no-session-persistence \
        </dev/null &>/dev/null

    jq -e '.cachedUsageUtilization
        | select(.fetchedAtMs / 1000 > now - 300)
        | .utilization
        | (.spend.percent // 0) >= 100 as $capped
        | [.five_hour, .seven_day | .utilization // empty] as $windows
        | if $windows == [] then $capped
          else any($windows[]; . >= 100) and ($capped or (.spend.enabled | not))
          end' $1/.claude.json &>/dev/null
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
