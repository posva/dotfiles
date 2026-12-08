#!/bin/sh

if [ -n "${ZSH_VERSION:-}" ]; then
  defaults_script=${(%):-%x}
else
  defaults_script=${BASH_SOURCE:-$0}
fi
defaults_dir=$(dirname -- "$defaults_script")

. "$defaults_dir/dock.defaults.sh"
. "$defaults_dir/system.defaults.sh"
. "$defaults_dir/safari.defaults.sh"
. "$defaults_dir/finder.defaults.sh"
. "$defaults_dir/siri.defaults.sh"
. "$defaults_dir/rex.defaults.sh"

# Restart affected apps
killall SystemUIServer
killall Safari
killall Dock
killall Finder
# Last: this closes the terminal when the script runs in Rex. Sessions stay on the server.
killall Rex
