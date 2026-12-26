## aliases

source $HOME/.zsh/git_aliases.zsh

alias init-completion="rm -f $HOME/.zcompdump; compinit"
alias dotfiles="cd $DOTFILES"
alias workspace="cd $WORKSPACE"
alias fucking='sudo'

alias lessf="less +F"

alias sl='ls' # I often screw this up.
alias s="sudo"
alias c=clear
alias v='vim'

alias editor='$EDITOR'

alias ..="cd .."
alias ...="cd ../../"
alias ....="cd ../../../"
alias .....="cd ../../../../"

alias neomutt="stty discard undef && neomutt"
alias unread="neomutt -f 'notmuch://?query=tag:me and tag:unread'"
alias inbox="neomutt -f 'notmuch://?query=tag:inbox'"
alias me="neomutt -f 'notmuch://?query=tag:me'"
alias archived="neomutt -f 'notmuch://?query=tag:archived'"

# python
alias plocal="poetry env use $(pyenv which python)"
alias u="uv"
alias us="uv sync"
alias ua="uv add"
alias ur="uv run"
alias py="python"

# if exa exist, alias to ls
if (( ${+commands[eza]} )); then
    alias ls='eza'
    alias l='ls'
    alias ll='eza -l'
    alias lll='eza -l | less'
    alias lla='eza -la'
    alias llt='eza -T'
    alias llfu='eza -bghHliS --git'
else
    alias l='ls -1A'         # Lists in one column, hidden files.
    alias ll='ls -lh'        # Lists human readable sizes.
    alias lr='ll -R'         # Lists human readable sizes, recursively.
    alias la='ll -A'         # Lists human readable sizes, hidden files.
    alias lm='la | "$PAGER"' # Lists human readable sizes, hidden files through pager.
    alias lx='ll -XB'        # Lists sorted by extension (GNU only).
    alias lk='ll -Sr'        # Lists sorted by size, largest last.
    alias lt='ll -tr'        # Lists sorted by date, most recent last.
    alias lc='lt -c'         # Lists sorted by date, most recent last, shows change time.
    alias lu='lt -u'         # Lists sorted by date, most recent last, shows access time.
fi

if (( $+commands[nvim] )); then
    alias vim="nvim"
fi

if (( $+commands[emacsclient] )); then
    alias e='emacsclient -c -n -a ""'
fi
emacs="emacsclient -n -c"

alias grep='grep --color=auto'

if (( $+commands[brew] )); then
    brewfile() {cd $HOME/dotfiles && brew bundle "$1" }
    alias tailf="tail -f"
fi

if [[ $+commands[emacs] && -f "$WORKSPACE/blog/org_to_hugo.el" ]]; then
    blog-gen() {
        cd $HOME/workspace/blog/ && emacs \
            --batch \
            -l ~/.emacs.d/init.el \
            -l $HOME/workspace/blog/org_to_hugo.el \
            --eval "(benmezger/org-roam-export-all)"
    }
fi

if (( $+commands[tmuxinator] )); then
    alias mux="tmuxinator"
    alias m="tmuxinator"
fi


if (( $+commands[gist] )); then
    alias gist="gist -p"
fi

if (( $+commands[chezmoi] )); then
    alias cza="chezmoi apply -v"
    alias czadd="chezmoi add -v"
    alias czd="chezmoi diff"
    alias czl="chezmoi git log"
fi

if (( $+commands[pacman] )); then
	alias pac='pacman -S'   # install
	alias pacu='pacman -Syu'    # update, add 'a' to the list of letters to update AUR packages if you use yaourt
	alias pacr='pacman -Rs'   # remove
	alias pacs='pacman -Ss'      # search
	alias paci='pacman -Si'      # info
	alias paclo='pacman -Qdt'    # list orphans
	alias pacro='paclo && sudo pacman -Rns $(pacman -Qtdq)' # remove orphans
	alias pacc='pacman -Scc'    # clean cache
	alias paclf='pacman -Ql'   # list files
fi

if (( $+commands[ledger] )); then
	alias led="ledger --strict -f $LEDGER/main.ledger.gpg --price-db $LEDGER/pricedb.ledger"
	alias bal="led bal"
	alias reg="led reg"
fi

# desktop
alias resurrect-lenin-from-router="ssh benmezger@gt-ax11000-pro-58e0 'ether-wake -i br0 e8:9c:25:38:4e:a0'"
alias resurrect-lenin="wakeonlan e8:9c:25:38:4e:a0"
alias unlock-lenin="ssh grub"
alias lenin="ssh lenin"

export-cv() {
  local cv_dir="$HOME/workspace/org/cv"
  local upload=0 pids pid marker generated html

  case "$1" in
    "") ;;
    --upload) upload=1 ;;
    *) echo "usage: export-cv [--upload]" >&2; return 2 ;;
  esac

  marker=$(mktemp) || return 1

  # Prints the PIDs of the async export processes, so the shell waits instead of Emacs
  pids=$(emacsclient --eval "
    (with-current-buffer
        (find-file-noselect \"$cv_dir/cv.org\")
      (benmezger/cv-export)
      (mapconcat (lambda (process) (number-to-string (process-id process)))
                 (seq-filter (lambda (process)
                               (and (string-prefix-p \"org-export-process\" (process-name process))
                                    (process-live-p process)))
                             (process-list))
                 \" \"))
  ") || { rm -f "$marker"; return 1; }

  for pid in ${(z)${pids//\"/}}; do
    while kill -0 "$pid" 2>/dev/null; do
      sleep 0.2
    done
  done

  generated=$(find "$cv_dir/out" -type f -newer "$marker" | sort)
  rm -f "$marker"
  print -r -- "$generated"

  (( upload )) || return 0

  # Never upload a stale HTML file left over from a failed export
  for html in "$cv_dir"/out/*_cv.html(N); do
    if [[ $'\n'$generated$'\n' != *$'\n'"$html"$'\n'* ]]; then
      echo "export-cv: ${html:t} was not regenerated, not uploading" >&2
      return 1
    fi
  done

  "$cv_dir/scripts/upload.sh"
}

alias lower='tr "[:upper:]" "[:lower:]"'
alias upper='tr "[:lower:]" "[:upper:]"'

_boot-lenin() {
  local machine_ip="192.168.50.2"
  local router_ip="$1"
  local final_ssh_target="$2"

  echo "Waking up machine..."
  ssh benmezger@"$router_ip" 'ether-wake -i br0 e8:9c:25:38:4e:a0' || return 1

  echo "Waiting for machine to be up..."
  until ssh benmezger@"$router_ip" "ping -c1 -W1 $machine_ip" &>/dev/null; do
    echo "Not up yet, retrying..."
    sleep 5
  done

  echo "SSHing in for LUKS crypt..."
  ssh -A -t benmezger@"$router_ip" "ssh root@$machine_ip"

  echo "Waiting for machine's sshd..."
  until ssh -o ConnectTimeout=5 -o BatchMode=yes \
	    "$final_ssh_target" echo ok 2>/dev/null; do
    echo "Not up yet..."
    sleep 5
  done

  echo "Machine is up"
}

boot-lenin-remote() {
  # Use tailscale
  _boot-lenin "gt-ax11000-pro-58e0" "seds@lenin"
}

boot-lenin-local()  {
  # from local network
  _boot-lenin "192.168.50.1" "seds@192.168.50.2"
}

alias claude-work='CLAUDE_CONFIG_DIR=~/.claude-work claude --settings ~/.claude/work_settings.json'
