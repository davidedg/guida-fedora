#!/usr/bin/env python3
# Section 5.1.2: migrate the Brave profile from Windows to Brave Origin on Linux.
# Carries over bookmarks, history, extensions, settings and Local Storage and -- by
# re-encrypting them -- cookies/sessions, passwords and form data, and restores the
# open windows/tabs.
#
# Do NOT run it with sudo: it runs AS THE USER inside the graphical session (it needs
# an unlocked keyring -- KWallet or the freedesktop/GNOME Secret Service -- over D-Bus).
# Options and environment variables: run it with --help.
#   BRAVE_SRC, BRAVE_KEY, BRAVE_DPAPI_KEY, BRAVE_PROFILE, BRAVE_DEST (see --help).
#
# This is a thin launcher. The migrator itself is a separate project,
# https://github.com/davidedg/brave-win2linux, included here as the git submodule
# vendor/brave-win2linux. If you cloned the guide without --recurse-submodules,
# initialize it first:  git submodule update --init vendor/brave-win2linux
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
_TOOL = os.path.normpath(os.path.join(_HERE, "..", "vendor", "brave-win2linux"))

if not os.path.isdir(os.path.join(_TOOL, "brave_migrate")):
    sys.exit(
        "The Brave migrator is a git submodule that is not initialized.\n"
        "Run:  git submodule update --init vendor/brave-win2linux"
    )

sys.path.insert(0, _TOOL)
from brave_migrate.ui.cli import main  # noqa: E402

if __name__ == "__main__":
    sys.exit(main())
