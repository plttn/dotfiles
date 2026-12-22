#set -g EZA_CONFIG_DIR "$HOME/.config/eza"

# nano everywhere; VS Code inside its own terminal. git, jj, and chezmoi
# follow these instead of setting their own editor.
set -gx EDITOR nano
set -gx VISUAL nano
if test "$TERM_PROGRAM" = vscode
    set -gx VISUAL "code --wait"
end

# setup homebrew
if test -x /opt/homebrew/bin/brew
    /opt/homebrew/bin/brew shellenv fish | source
end

if status is-interactive
    # Commands to run in interactive sessions can go here
    set -gx LS_COLORS (vivid generate molokai)
    projj shell-setup fish | source # fish
    atuin init fish | source
    zoxide init fish | source

    abbr -a ll eza -l
    abbr -a la eza -la

    scheme set monokai
    if test -x ~/.local/bin/mise
        ~/.local/bin/mise activate fish | source
    end
end

# eval "$(atuin hex init)"
# zoxide is set up by the zoxide.fish plugin

set --export EXA_COLORS "da=1;34"
set --export BAT_THEME "Monokai Extended Origin"
set --export GOPATH "$HOME/go"

# Lix's fish hook sets fish_user_paths globally, which hides the universal
# one and stops fish_add_path from persisting. Move its paths onto PATH
# directly and drop the global.
if set -qg fish_user_paths
    set -l nix_paths $fish_user_paths
    set -eg fish_user_paths
    fish_add_path --path --prepend $nix_paths
end

set --export CLAUDE_CODE_PLUGIN_PREFER_HTTPS 1

# pnpm
set -gx PNPM_HOME "$HOME/Library/pnpm"
if not string match -q -- $PNPM_HOME $PATH
    set -gx PATH "$PNPM_HOME" $PATH
end
# pnpm end

test -f ~/.config/op/plugins.sh; and source ~/.config/op/plugins.sh

direnv hook fish | source

# Commands that currently have registered completions. Only used by the function below.
function __registered_completion_cmds
    complete | string replace -rf -- '^complete(?: -[a-zA-Z]| --[a-z-]+)* (\'[^\']*\'|\S+).*' '$1' | string unescape | sort -u
end

# direnv 2.38.2's function, plus: re-source completions fish drops when the path changes.
# fish 4.10 fixed this for most commands (#13049), but not for completion scripts that run
# `complete -c CMD -e` on themselves, as Cobra's do (gh, chezmoi, docker, ...). Leave until
# that changes: https://github.com/fish-shell/fish-shell/issues/13147
function __direnv_update_fish_complete_path
    set -l desired
    for p in $fish_complete_path
        contains -- $p $__direnv_fish_complete_paths
        or set -a desired $p
    end

    set -l added
    for dir in (string split ':' -- $XDG_DATA_DIRS)
        test -n "$dir"; or continue
        set -l completions_dir (string replace -r '([^/])/$' '$1' -- $dir)/fish/vendor_completions.d
        if test -d "$completions_dir"; and not contains -- $completions_dir $desired
            set -a desired $completions_dir
            set -a added $completions_dir
        end
    end
    set -g __direnv_fish_complete_paths $added

    if test (count $desired) -ne (count $fish_complete_path); or test "$desired" != "$fish_complete_path"
        set -l before (__registered_completion_cmds)
        set -g fish_complete_path $desired
        set -l after (__registered_completion_cmds)
        for cmd in $before
            contains -- $cmd $after; and continue
            set -l f (path filter -f -- $fish_complete_path/$cmd.fish)
            if set -q f[1]
                source $f[1]
            else
                status get-file completions/$cmd.fish 2>/dev/null | source # bundled in the fish binary
            end
        end
    end
end

set -g fish_transient_prompt 1
fish_default_key_bindings

set -g tide_jj_show_description true

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :

# Added by LM Studio CLI (lms)
set -gx PATH $PATH "$HOME/.lmstudio/bin"
# End of LM Studio CLI section

if status is-interactive
end
