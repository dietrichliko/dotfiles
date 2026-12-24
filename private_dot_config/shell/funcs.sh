# ~/.config/shell/funcs.sh — shell functions for zsh and bash
# Managed by chezmoi. Sourced from ~/.zshrc and ~/.bashrc.

# showpath [VAR] — print a colon-separated variable, one entry per line
showpath() {
    local _var=${1:-PATH} _val
    eval "_val=\${$_var-}"
    echo "$_var="
    [ -n "$_val" ] && printf '%s\n' "$_val" | tr ':' '\n' | sed 's/^/    /'
    return 0
}
path()      { showpath PATH; }
pypath()    { showpath PYTHONPATH; }
py27path()  { showpath PYTHON27PATH; }
py3path()   { showpath PYTHON3PATH; }
ldpath()    { showpath LD_LIBRARY_PATH; }
cmakepath() { showpath CMAKE_MODULE_PATH; }

# CERN / CMS environments from CVMFS
lcg-view-setup() {
    . /cvmfs/sft.cern.ch/lcg/views/setupViews.sh "${1:-LCG_101}" "${2:-x86_64-centos7-gcc11-opt}"
}
rucio-setup() { . /cvmfs/cms.cern.ch/rucio/setup-py3.sh; }
crab-setup()  { . /cvmfs/cms.cern.ch/crab3/crab.sh; }

# tmux-where — tell on which node tmux is running. Nodes are noted in
# ~/.local/state/tmux-nodes by a hook in ~/.tmux.conf (not in $XDG_STATE_HOME,
# which is local to the node on AFS homes). The entry of this node is
# corrected here; other nodes cannot be checked, so theirs is only a hint and
# is dropped after 30 days.
tmux-where() {
    command -v tmux >/dev/null 2>&1 || return 0
    local _dir="$HOME/.local/state/tmux-nodes" _here _sessions _node
    _here=$(hostname -s)
    _sessions=$(tmux list-sessions -F '#{session_name}' 2>/dev/null | paste -sd ' ' -)
    if [ -n "$_sessions" ]; then
        mkdir -p "$_dir" && touch "$_dir/$_here"
        echo "tmux: running on this node ($_here): $_sessions"
    else
        rm -f "$_dir/$_here"
    fi
    [ -d "$_dir" ] || return 0
    find "$_dir" -type f -mtime +30 -exec rm -f {} +
    command ls "$_dir" | while read -r _node; do
        [ "$_node" = "$_here" ] ||
            echo "tmux: probably running on $_node (last seen $(date -r "$_dir/$_node" '+%d %b %H:%M'))"
    done
}

# in-iterm2 — true if the terminal is iTerm2. Servers do not accept iTerm2's
# variables over ssh, so there the terminal itself is asked: iTerm2 answers the
# first query, every terminal the second. Gives up after 1 s without an answer.
in-iterm2() {
    [ "$TERM_PROGRAM" != "vscode" ] || return 1
    if [ -n "$TMUX" ]; then
        # plain tmux discards the codes, only control mode (-CC) passes them on
        tmux list-clients -t "$TMUX_PANE" -F '#{client_control_mode}' 2>/dev/null | grep -q 1
        return
    fi
    [ -z "$ITERM_SESSION_ID" ] || return 0
    [ -n "$SSH_CONNECTION" ] && [ -t 0 ] && [ -t 1 ] || return 1
    local _tty _char _reply=""
    _tty=$(stty -g) || return 1
    stty raw -echo min 0 time 10
    printf '\033[1337n\033[5n'
    while _char=$(dd bs=1 count=1 2>/dev/null) && [ -n "$_char" ]; do
        _reply="$_reply$_char"
        case "$_reply" in *"[0n") break ;; esac
    done
    stty "$_tty"
    case "$_reply" in *ITERM2*) return 0 ;; *) return 1 ;; esac
}
