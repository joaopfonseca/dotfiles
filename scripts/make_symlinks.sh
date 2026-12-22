#!/usr/bin/env bash
# Recreate only the dotfile symlinks.
exec bash "$(dirname "${BASH_SOURCE[0]}")/setup.sh" dotfiles
