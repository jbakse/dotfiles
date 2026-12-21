#!/bin/zsh
# SwiftBar plugin: backup/system status from bin/status. Refreshes every minute
# (the ".1m." in the file name). SwiftBar's plugin folder is this directory.
# <swiftbar.title>Status</swiftbar.title>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideLastUpdated>true</swiftbar.hideLastUpdated>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>
# <swiftbar.hideSwiftBar>false</swiftbar.hideSwiftBar>
exec "$HOME/dotfiles/bin/status" --swiftbar
