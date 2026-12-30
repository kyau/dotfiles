# $KYAULabs: config-msys2.fish,v 1.0.3 2026/07/05 11:06:37 kyau Exp $

# Null the default fish greeting
set fish_greeting

# Set the platform variable
set -gx FISH_PLATFORM (uname -s)

# Set the window title
function fish_title
    set -l _fish_hostname (hostname)
    echo "$_fish_hostname:" $_ ' '
    dirs
end

# Aliases
function aliases -d "Command Aliases"
    alias c="clear"
    alias cd..="cd .."
    alias ..="cd .."
    alias ...="cd ../.."
    alias ....="cd ../../.."
    alias bc="bc -l"
    alias diff="colordiff -u"
    alias du="du -ch"
    alias edit="$EDITOR"
    alias g="grep"
    alias grep="grep --color=auto --exclude-dir=\.git --exclude-dir=\.svn --exclude-dir=\.hg"
    alias h="history"
    alias nssh="ssh -oUserKnownHostsFile=/dev/null -oStrictHostKeyChecking=no"
    alias scp="scp -q"
    alias nscp="scp -oUserKnownHostsFile=/dev/null -oStrictHostKeyChecking=no"
    alias tmux="tmux -2 -u"
    alias vi="$EDITOR"
    alias wget="wget -c"
    alias ls="ls --color=auto --file-type --group-directories-first"
    alias lsa="ls -A"
    alias lla="ls -Al --human-readable"
    alias lld="ls -At1"
    alias ll="ls -l --human-readable"
    alias cp="cp -i"
    alias k="kill"
    alias k1="kill -1"
    alias k2="kill -2"
    alias k9="kill -9"
    alias ln="ln -i"
    alias mkdir="mkdir -pv"
    alias mv="mv -i"
    alias rm="rm -I --preserve-root"
end
function aliases_git -d "Git Command Aliases"
    alias commit="git commit -S -a"
    alias gitad="git add -A -n ."
    alias gitadd="git add -A ."
    alias gitlog="git log --graph --all --format=format:'%C(bold red)%h%C(reset) %C(white)-%C(reset) %C(reset)%s %C(bold green)(%ar)%C(reset) %C(bold cyan)[%an]%C(reset)%C(bold yellow)%d%C(reset)%n''''    %C(white)%b%C(reset)' --no-abbrev-commit"
    alias gitls="git ls-files -o --exclude-standard"
    alias pull="git pull --ff-only origin"
    alias push="git push --force-with-lease origin"
end

# Environmental Variables
set -gx EDITOR "/usr/bin/vim"
set -gx MSYS2_PATH "/ucrt64/bin" "/mingw64/bin" "/clang64/bin" "/opt/bin" "/usr/local/bin" "/usr/bin"
set USER_PATH "$HOME/bin" "$HOME/.local/bin" "$HOME/.opencode/bin"
#set WIN_PATH (printf '"%s" ' (string split : (cygpath -up (powershell.exe -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','User')" | string trim)) | ))
set WIN_PATH (string split : (cygpath -up (powershell.exe -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','User')" | string trim)))
set -gx PATH $USER_PATH $MSYS2_PATH $WIN_PATH $ORIGINAL_PATH
set -gx PAGER 'less'
set -gx LESS '-RSM~gIsw'
set -gx MSYS 'winsymlinks:nativestrict enable_pcon'
set -gx OPENCODE_GIT_BASH_PATH '/c/msys64/ucrt64/bin/git'

# Interactive shell
if status is-interactive
    # environmental variables
    set -gx GPG_TTY (tty)
    set -gx SSH_AUTH_SOCK (gpgconf --list-dirs agent-ssh-socket)
    set -gx DOTNET_CLI_TELEMETRY_OPTOUT 1
    # load environment secrets
    if test -e "$HOME/.env"
        source "$HOME/.env"
    end
    # gpg-agent + scdaemon check
    ps -eaf | grep scdaemon >/dev/null 2>&1
    if test $status -eq 1
        set -l _gpg_pid (ps | grep -i gpg-agent | awk '{ print $1 }')
        if test -n "$_gpg_pid"
            kill -9 $_gpg_pid
            gpg --card-status >/dev/null 2>&1
        end
    end
    # command aliases
    aliases
    aliases_git
        # set starship host tag for prompt
        switch (hostname)
            case 'arrakis.kyaulabs.com'
                set -gx STARSHIP_HOST_TAG 'NYCB030'
            case 'blackbox.kyaulabs.com'
                set -gx STARSHIP_HOST_TAG 'NYCB006R'
            case 'chloe.kyaulabs.com'
                set -gx STARSHIP_HOST_TAG 'CHI2Z026'
            case 'eternal.kyaulabs.com'
                set -gx STARSHIP_HOST_TAG 'AMSD027'
            case 'helios.kyaulabs.com'
                set -gx STARSHIP_HOST_TAG 'US-WEST-OR-2'
        end
    starship init fish | source
end

# vim: ft=fish sts=4 sw=4 ts=4 et :
