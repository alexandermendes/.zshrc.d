# Uses the nearest .claude-account directory above $PWD as the Claude Code
# config (and so the logged-in account), falling back to ~/.claude.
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

    local account="not logged in"

    if [[ -f $state ]]; then
        account=$(jq -r '.oauthAccount.emailAddress // empty' "$state")
        account=${account:-not logged in}
    fi

    print -u2 "Starting Claude with the $label config ($account)"

    if [[ -n $config_dir ]]; then
        CLAUDE_CONFIG_DIR=$config_dir command claude "$@"
    else
        command claude "$@"
    fi
}
