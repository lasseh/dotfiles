# .bashrc
# Source global definitions
if [ -f /etc/bashrc ]; then
    . /etc/bashrc
fi

# Uncomment the following line if you don't like systemctl's auto-paging feature:
export SYSTEMD_PAGER=

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
    if [ -f /usr/share/bash-completion/bash_completion ]; then
        . /usr/share/bash-completion/bash_completion
    elif [ -f /etc/bash_completion ]; then
        . /etc/bash_completion
    fi
fi

# Some more alias to avoid making mistakes:
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'
alias mkdir='mkdir -p'
alias grep="grep --color=auto"
alias df="df -h"               # Human-readable sizes
alias du="du -h --max-depth=1" # Human-readable sizes

# ==> Default overrides
alias .='pwd'
alias ..='cd ..'
alias tmuxad='tmux attach -d -t main'
tmuxf() {
  local s
  s=$(tmux list-sessions -F '#{session_name}' | fzf) || return
  tmux attach -d -t "$s"
}

# Git shortcuts
alias gs="git status"
alias gc="git commit"
alias gp="git push"
alias gl="git pull"
alias gd="git diff"
alias ga="git add"
alias gco="git checkout"
alias gb="git branch"
# ==> Git
alias ga='git add'
alias gpush='git push origin master'
alias gpull='git pull'
alias gd='git diff --color --no-ext-diff'
alias gdstat='git diff --color --stat'
alias gits='git status -sb'
alias gg='git log --graph --pretty=format:"%C(#d70087)%h%Creset -%C(#af00d7)%d%Creset %C(#c0caf5)%s%Creset %C(#565f89)(%cr) <%an>%Creset" --abbrev-commit'
alias gcm='git commit --message'
alias gitbranches="git for-each-ref --sort='-authordate' --format='%(authordate)%09%(objectname:short)%09%(refname)' refs/heads | sed -e 's-refs/heads/--'"
alias gcpush='git commit -a -m && git push origin'
alias gundo='git reset --soft HEAD~1'
alias gupdatesubm='git pull --recurse-submodules && git submodule update --recursive --remote'

# Sudo aliases to preserve user environment and colorscheme
alias svim='sudo -E vim'
alias scat='sudo -E batcat'
alias stail='sudo -E tail'
alias shtop='sudo -E htop'
alias sbtop='sudo -E btop'

# Set default editor
export EDITOR="vim"
export VISUAL="vim"
export PAGER="less"

# XDG base directories (macOS doesn't set this by default)
export XDG_CONFIG_HOME="$HOME/.config"

# Add local bin to PATH
export PATH="$HOME/.local/bin:$PATH"

# ==> Grep colors
GREP_OPTIONS='--color=auto'
alias grep="grep $GREP_OPTIONS"
export GREP_COLORS="38;5;230:sl=38;5;240:cs=38;5;100:mt=38;5;161:fn=38;5;197:ln=38;5;212:bn=38;5;44:se=38;5;166"

# Load dircolors
if [ -x "$(command -v dircolors)" ]; then
    [[ -f ~/.dircolors ]] && eval "$(dircolors ~/.dircolors)"
fi

# List directory contents using exa if available, otherwise ls
if command -v eza >/dev/null 2>&1; then
    alias ls="eza --group-directories-first --git -mghas Name --long"
    alias lst="eza --group-directories-first --git --tree -mghs Name --long --ignore-glob .git -a"
elif \ls --group-directories-first . >/dev/null 2>&1; then   # GNU coreutils (Linux)
    alias ls="\\ls --color=auto --group-directories-first -lhA"
    alias lst="tree -C --du --si -L 5 --dirsfirst --prune"
else                                            # BSD ls (macOS)
    alias ls="\\ls -lhAG"
    alias lst="tree -C --du --si -L 5 --dirsfirst --prune"
fi

# replace `cat` with `bat` if installed
if which bat &>/dev/null; then
    alias cat="bat"
    alias batdiff="bat --diff"
    alias batgrep="bat --grep"
    alias batless="bat --less='-R'"
fi
# replace `cat` with `batcat` if installed
if which batcat &>/dev/null; then
    alias cat="batcat"
    alias batdiff="batcat --diff"
    alias batgrep="batcat --grep"
    alias batless="batcat --less='-R'"
fi

# Run  ls after changing directory
function cd() {
    builtin cd $@
    ls
}

# Lasse PS1 prompt
PS1='\[\e[0;38;5;32m\]\u\[\e[0;38;5;163m\]@\[\e[0;38;5;35m\]\H\[\e[0;38;5;163m\]:\[\e[m\] \[\e[0;38;5;32m\]\w\[\e[m\] \[\e[0;2m\]$(git branch 2>/dev/null | grep '"'"'^*'"'"' | colrm 1 2)\[\e[m\]\n\[\e[0;38;5;163m\]>\[\e[m\] \[\e0'

# Tokyo Night theme
#PS1='\[\e[0;38;5;117m\]\u\[\e[0;38;5;141m\]@\[\e[0;38;5;111m\]\H\[\e[0;38;5;141m\]:\[\e[m\] \[\e[0;38;5;149m\]\w\[\e[m\] \[\e[0;38;5;179m\]$(git branch 2>/dev/null | grep '"'"'^*'"'"' | colrm 1 2)\[\e[m\]\n\[\e[0;38;5;210m\]>\[\e[m\] '

# ssh through jink (colorized output); names the tmux window after the host
cssh() {
    local arg host="" skip_next=false
    for arg in "$@"; do
        if $skip_next; then skip_next=false; continue; fi
        case "$arg" in
            -[BbcDEeFIiJLlmOoPpQRSWw]) skip_next=true ;; # options that take a value
            -*) ;;
            *) host="${arg##*@}"; host="${host%%:*}"; break ;;
        esac
    done

    echo -ne "\033]0;${host:-$*}\007"
    if [[ -n "$TMUX" && -n "$host" ]]; then
        local auto_rename rc
        auto_rename=$(tmux show-window-option -v automatic-rename 2>/dev/null)
        tmux rename-window "$host" 2>/dev/null
        TERM=xterm-256color jink /usr/bin/ssh "$@"
        rc=$?
        tmux set-window-option automatic-rename "${auto_rename:-on}" 2>/dev/null
        return $rc
    fi
    TERM=xterm-256color jink /usr/bin/ssh "$@"
}

# Load custom SSH completion
if [ -f ~/.bash_completion ]; then
    source ~/.bash_completion
fi

# Run motd script if it exists
# Moved this to real motd
#if [ -x .dotfiles/bin/motd.sh ]; then
#    .dotfiles/bin/motd.sh
#fi
