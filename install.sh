#!/usr/bin/env zsh

##############################################################################
#                                                                            #
# ./install.sh                                                               #
# This script creates symlinks from the home directory to any desired        #
# dotfiles in ~/dotfiles                                                     #
#                                                                            #
##############################################################################
# TODO LIST                                                                  #
# - use git repo for vim                                                     #
# - create a boostrap script                                                 #
# - symlink vim files and other in their proper scripts                      #
#                                                                            #
##############################################################################

show_help() {
  echo "$0 [-h] [-s|--shell] [--no-<something>..] [--only-<something>...]"
  echo "example: $0 --no-vim"
  echo "example: $0 --only-vim"
  echo ""
  echo "-s, --shell:\t equivalent to --only-backup --only-link --only-zsh"
  echo ""
  echo "The availables values for <something> are:"
  grep 'check_option' "$0" | grep 'return' | grep -v 'sed' | sed -e \
  's/.*check_option /\t/g' -e 's/ .*//g' | sort | uniq
}

add_option() {
  local option
  option=$(echo "$1" | sed 's/^--no-//')
  if [[ "$option" != "$1" ]]; then
    export declare "no_$option=YES"
  else
    option=$(echo "$1" | sed 's/^--only-//')
    if [[ "$option" != "$1" ]]; then
      global_no=YES
      export declare "only_$option=YES"
    else
      return 1
    fi
  fi
}

# check_option vim && return inside a function
check_option() {
  local tmp
  if [[ "$global_no" == "YES" ]]; then
    tmp="only_$1"
    [[ "${(P)tmp}" != "YES" ]]
    return "$?"
  else
    tmp="no_$1"
    [[ "${(P)tmp}" == "YES" ]]
    return "$?"
  fi
}

# Start off by parsing the options
while [[ "$#" > 0 ]]; do
  key="$1"

  case $key in
    -h|?|--help)
      show_help
      exit
      ;;
    -s|--shell)
      add_option --only-link
      add_option --only-backup
      add_option --only-zsh
      break
      ;;
    *)
      if add_option "$key"; then
        shift
      else
        echo "Unknown option $key"
        show_help
        exit 1
      fi
      ;;
  esac
done

# Variables

dir=~/dotfiles
olddir=~/dotfiles/__backup
# array of files to symlink in homedir
files=($(find rc-files -maxdepth 1 -name '.*' -type f | tr '\n' ' '))
folders=(".config" ".claude" ".codex" ".pi")

if ! source ${dir}/task-logger.sh/task-logger.sh 2>/dev/null; then
  echo "ERROR: install git submodules: git submodules init && git submodules update"
  exit 1
fi

# Get OS. Installing in windows is the same as in Linux
# because I use Cygwin
OSX=""
INSTALL="sudo apt-get install -y"
if [[ "$(uname)" = "Darwin" ]]; then
  OSX="YES"
  INSTALL="brew install"
  _brew_formulae=$(brew list --formula -1 2>/dev/null)
  _brew_casks=$(brew list --cask -1 2>/dev/null)
fi

fail() {
  ko
  bad "$@"
}

crash() {
  ko
  bad "$@"
  exit 1
}

# Install a brew formula or cask if not already installed
# Usage: brew_install [--cask] <pkg>
brew_install() {
  local cask=""
  if [[ "$1" == "--cask" ]]; then
    cask="--cask"
    shift
  fi
  local pkg="$1"
  working -n "Installing${cask:+ cask} $pkg"
  if <<< "$_brew_formulae" grep -qx "$pkg" || <<< "$_brew_casks" grep -qx "$pkg"; then
    echo $'\e[34m → skipped'"${RESET_COLOR}"
    return 0
  fi
  log_cmd "brew-$pkg" brew install $cask "$pkg" || fail "Failed to install $pkg. Check logs at $LOG_DIR/brew-$pkg.err"
}

####### Verifications and backup #######

# Verification of the install dir
check_install_dir() {
  working -n "Checking dotfiles dir"
  log_cmd -c install-dir test "$(cd "$(dirname "$0")" && pwd)" = "$dir" || crash  "The dotfiles path is wrong! It should be ${dir}"
  cd $dir || crash "Cannot access $dir"
}

_backup_and_symlink() {
  mkdir -p $olddir || return 1
  for f in "${files[@]}" "${folders[@]}"; do
    local name dest
    name="$(basename "$f")"
    dest=~/"$name"
    if [ -f "$dest" -o -d "$dest" -o -L "$dest" ]; then
      echo "Backing up $name"
      mv -f "$dest" "$olddir/" || return 1
    fi
    echo "Linking $f"
    ln -fs "${dir}/${f}" "$dest" || return 1
  done
}

backup_and_symlink() {
  check_option link && check_option backup && return 0
  local i tmp
  i=0
  tmp="$olddir"
  while [[ -d "$olddir" ]]; do
    ((i++))
    olddir="${tmp}-$i"
  done
  working -n "Backing up and symlinking dotfiles"
  log_cmd symlink _backup_and_symlink || crash "Symlink failed. Check logs at $LOG_DIR/symlink.err"
}

####### Functions #######

_install_worktree_commands() {
  local destination="$HOME/.local/bin" command_dir="$dir/posva-agent/worktrees/bin" name target
  mkdir -p "$destination" || return 1
  for name in git_create_worktree git_delete_worktree; do
    target="$destination/$name"
    if [[ -L "$target" && "${target:A}" == "$command_dir/$name" ]]; then
      continue
    fi
    ln -s "$command_dir/$name" "$target" || return 1
  done
}

install_worktree_commands() {
  check_option worktrees && return 0
  working -n "Installing worktree commands"
  log_cmd worktrees _install_worktree_commands || crash "Worktree command install failed. Check logs at $LOG_DIR/worktrees.err"
}

# Install Homebrew only for OSX
install_brew() {
  if [[ "$OSX" ]]; then
    if [[ ! -x $(which brew) ]]; then
      # we need to input the password, so it's better to install like this
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
  fi
}

_clone_prezto() {
  git clone --recursive https://github.com/posva/prezto.git "${ZDOTDIR:-$HOME}/.zprezto" || return 1
}

_install_prezto() {
  local rcfile dest
  setopt EXTENDED_GLOB
  for rcfile in "${ZDOTDIR:-$HOME}"/.zprezto/runcoms/^README.md(.N); do
    dest="${ZDOTDIR:-$HOME}/.${rcfile:t}"
    if [[ -L "$dest" && "$(readlink "$dest")" == "$rcfile" ]]; then
      continue
    fi
    if [[ -f "$dest" || -d "$dest" || -L "$dest" ]]; then
      mkdir -p "$olddir" || return 1
      echo "Backing up ${dest:t}"
      mv -f "$dest" "$olddir/" || return 1
    fi
    ln -s "$rcfile" "$dest" || return 1
  done
}

install_prezto() {
  check_option prezto && return 0
  if [[ ! -n "$ZSH_VERSION" ]]; then
    fail "prezto requires zsh but current shell is not zsh"
    return 1
  fi
  if [[ ! -d "${HOME}/.zprezto" ]]; then
    working -n "Cloning prezto"
    log_cmd clone_prezto  _clone_prezto || ko
  fi
  if [[ -d "${HOME}/.zprezto" ]]; then
    working -n "Symlinking prezto files"
    log_cmd install_prezto  _install_prezto || ko
  fi
}


install_font() {
  if [[ "$OSX" ]]; then
    cp "$1" ~/Library/Fonts/ || return 1
  else
    mkdir -p ~/.fonts
    cp "$1" ~/.fonts/ || return 1
  fi
  return 0
}

_install_powerfonts() {
  for f in $dir/powerline-fonts/*; do
    install_font "$f" || return 1
  done
}

check_installed_fonts() {
  # return as soon as we find a font that doesn't exist
  for f in $dir/powerline-fonts/*; do
    f=$(basename "$f")
    if [[ "$OSX" ]]; then
      [[ -f "~/Library/Fonts/$f" ]] || return 0
    else
      warning checking $f
      [[ -f "~/.fonts/$f" ]] || return 0
    fi
  done
  return 1
}

install_powerfonts() {
  check_option font && return 0
  if check_installed_fonts; then
    working -n "Copying powerline-fonts"
    log_cmd font-copy _install_powerfonts || fail "Could not copy the fonts. Check logs at $LOG_DIR"
    if [[ -z "$OSX" ]]; then
      working -n "Updating font cache"
      log_cmd font-cache fc-cache -fv || ko
    fi
    info "Remember to change the font to 'Liberation Mono for Powerline'"
  fi
}

install_powerline() {
  check_option powerline && return 0
  if [[ -x $(which pip) ]]; then
    if [[ ! -x $(which powerline) ]]; then
      working -n "Installing powerline-status"
      log_cmd $0 pip install powerline-status || ko
    fi
  else
    warning "powerline-status not installed because pip is missing"
  fi
}

# TODO: redo once I install python
install_python() {
  check_option python && return 0
  local cmd
  if [[ "$OSX" ]]; then
    working -n "Installing Python"
    log_cmd python "$INSTALL" python || ko
  else
    if ! dpkg -s python-dev >/dev/null 2>/dev/null; then
      working -n "Installing Python"
      log_cmd python "$INSTALL" python-dev || ko
    fi
  fi
}

install_pip() {
  check_option python && return 0
  # brew installs pip by default
  if [[ ! "$OSX" ]]; then
    if ! dpkg -s python-pip >/dev/null 2>/dev/null; then
      working -n "Installing pip"
      log_cmd pip $INSTALL python-pip || ko
    fi
  fi
}

install_rustup() {
  check_option rustup && return 0
  if command -v rustup &>/dev/null; then
    return 0
  fi
  working -n "Installing rustup"
  # we don't use log_cmd because installation is interactive
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
}


install_mise() {
  if [[ ! -x $(which mise) ]]; then
    brew_install mise
  fi
}

# TODO: must be launched in a new session
install_node() {
  if [[ ! -x $(which node) ]]; then
    working -n "Installing node"
    log_cmd node mise use -g node@lts || ko
  fi
}

install_node_globals_with_mise() {
  working -n "Installing node globals"
  log_cmd mise-globals mise use -g -y npm:@antfu/ni npm:fkill-cli npm:agent-browser npm:@openai/codex npm:portless || ko
}

install_mise_completions() {
  if [[ ! -d "${ZDOTDIR:-$HOME}/.zprezto" ]]; then
    crash "prezto must be installed before mise completions"
  fi
  local completions_dir="${ZDOTDIR:-$HOME}/.zprezto/modules/completion/external/src"
  mkdir -p "$completions_dir"
  working -n "Installing mise completions"
  log_cmd mise-completions bash -c "mise completion zsh > '$completions_dir/_mise'" || ko
}

# tmux reads ~/.tmux.conf.local from $HOME, not from .config
symlink_tmux_conf_local() {
  working -n "Symlinking tmux.conf.local"
  ln -fs ~/.config/tmux/tmux.conf.local ~/.tmux.conf.local && ok || ko
}

##### Call everything #####

important "Logs are at $LOG_DIR"

check_install_dir
backup_and_symlink
install_worktree_commands

install_brew

# must be done with zsh, included by default in osx
install_prezto

install_rustup

# Brew formulae
for pkg in catimg git-delta dust bat fd fzf zoxide tree chafa gh ripgrep nvim tmux lazygit; do
  brew_install "$pkg"
done

# Brew casks
for pkg in ghostty alfred coconutbattery discord keycastr iterm2 imageoptim spotify vlc notion rectangle font-jetbrains-mono-nerd-font font-lxgw-wenkai lm-studio; do
  brew_install --cask "$pkg"
done

# TODO: install lazy vim
# TODO: symlink nvim config

install_mise
install_mise_completions
install_node
install_node_globals_with_mise

symlink_tmux_conf_local

# TODO: add when needed
# Use pyenv? instead of everything else
# install_python
# install_pip

# install_powerline

# TODO:
# - copy iterm files
# - copy iterm themes
# - licenes
# - Setapp
# - vscode
# dank mono font

finish
