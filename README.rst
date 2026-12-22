Joao Fonseca's Dot Files
=======================

These are the configs I use to setup a system the way I like it. Feel free to use it
yourself, but make sure you know what you are modifying.

They are set up for Fedora Workstation with GNOME.

Installation
============

.. code-block:: bash

    git clone https://github.com/joaopfonseca/dotfiles.git ~/.dotfiles
    bash ~/.dotfiles/scripts/setup.sh

Then log out and back in. The script can be run again safely: existing dotfiles are
kept as ``.bak``, and a failed step does not stop the others. To run only some steps:

.. code-block:: bash

    bash ~/.dotfiles/scripts/setup.sh --list
    bash ~/.dotfiles/scripts/setup.sh gnome nvim

``vim`` and ``miniconda`` are optional steps that only run when named.

Keeping it up to date
=====================

- Software: edit the lists in ``packages/``.
- GNOME settings and shortcuts, prompt, Neovim plugin versions, VS Code settings: run
  ``bash ~/.dotfiles/scripts/export_settings.sh``, review ``git diff``, then commit.
  Only the GNOME sections listed in that script are exported, because this repo is public.

Manual steps
============

- Log in: ``sudo tailscale up``, ``gh auth login``, ``claude``
- Autenticação.gov: download the Flatpak from https://www.autenticacao.gov.pt
- Copy personal files and ``~/.ssh`` over separately

Toolbox
=======

``scripts/setup_toolbox.sh`` installs basic tools inside a toolbox container.
