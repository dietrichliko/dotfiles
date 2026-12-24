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
