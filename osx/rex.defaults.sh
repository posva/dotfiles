# Rex
# Shortcuts: ~/.config/rex/init.lua. UI shortcuts take priority over Lua.
# Hidden pane headers require the vertical sidebar on the left.
# Imported Ghostty palettes: Alien Blood (dark), Catppuccin Latte (light).
defaults write com.superlogical.rex Workspace.customThemes -data "$(xxd -p "${HOME}/dotfiles/.config/rex/themes.json" | tr -d '\n')"
# Activity list order (priority or recency)
defaults write com.superlogical.rex Workspace.activityGrouping -string priority
# Dynamic icon
defaults write com.superlogical.rex Workspace.appIcon -string default
defaults write com.superlogical.rex Workspace.balancesSplitsOnCreation -bool false
defaults write com.superlogical.rex Workspace.cursorShader -string comet
defaults write com.superlogical.rex Workspace.cursorShadersEnabled -bool true
defaults write com.superlogical.rex Workspace.darkThemeID -string custom-F391B396-8EF3-412E-AB73-55BD5DF12FB1
# Use theme colors for 16–255 instead of the xterm palette
defaults write com.superlogical.rex Workspace.darkUsesExtendedThemePalette -bool true
defaults write com.superlogical.rex Workspace.lightUsesExtendedThemePalette -bool true
defaults write com.superlogical.rex Workspace.focusFollowsMouse -bool false
# Inactive panes fade both content and surface
defaults write com.superlogical.rex Workspace.inactivePaneFadeMode -string both
defaults write com.superlogical.rex Workspace.interfaceStyle -string useTheme
defaults write com.superlogical.rex Workspace.lightThemeID -string custom-FC70270A-B7CC-4EE1-84D9-9F69EF52BF26
defaults write com.superlogical.rex Workspace.paneDensity -string compact
defaults write com.superlogical.rex Workspace.paneHeaderVisibility -string never
defaults write com.superlogical.rex Workspace.prefersGeneratedTitles -bool true
defaults write com.superlogical.rex Workspace.sidebarCollapsed -bool false
defaults write com.superlogical.rex Workspace.sidebarPosition -string left
defaults write com.superlogical.rex Workspace.smoothResizeEnabled -bool false
# Toolbar layout: Above
defaults write com.superlogical.rex Workspace.tabBarEdge -string top
defaults write com.superlogical.rex Workspace.tabIconCount -int 3
defaults write com.superlogical.rex Workspace.tabIconTintMode -string off
defaults write com.superlogical.rex Workspace.tabStyle -string horizontal
defaults write com.superlogical.rex Workspace.tabsFillAvailableSpace -bool false
defaults write com.superlogical.rex Workspace.terminalAllowsLigatures -bool false
defaults write com.superlogical.rex Workspace.terminalCellHeightPercent -float 0.0
defaults write com.superlogical.rex Workspace.terminalCursorBlinkIntervalMilliseconds -int 500
defaults write com.superlogical.rex Workspace.terminalCursorBlinkUsesCustomInterval -bool false
defaults write com.superlogical.rex Workspace.terminalFontName -string 'JetBrainsMonoNL Nerd Font Mono'
defaults write com.superlogical.rex Workspace.terminalFontPointSize -float 16.0
defaults write com.superlogical.rex Workspace.terminalFontSmoothing -bool true
defaults write com.superlogical.rex Workspace.terminalImproveTextContrast -bool true
defaults write com.superlogical.rex Workspace.terminalSmoothScrolling -bool true
# Force theme palette for text
defaults write com.superlogical.rex Workspace.terminalUseThemePalette -bool false
defaults write com.superlogical.rex Workspace.terminalUsesDisplayP3 -bool true
# Interface style: Glass
defaults write com.superlogical.rex Workspace.usesPaneGlass -bool true
# Use system appearance when a window is inactive
defaults write com.superlogical.rex Workspace.usesStandardInactiveWindowPaneStyles -bool true
# Disable automatic session names from agents
# To update installed agent integrations, run rex skill setup --session-naming=false.
defaults write com.superlogical.rex rex.agents.names-sessions -bool false
# Let other clients perform actions in this app
defaults write com.superlogical.rex rex.client.remoteControl -bool false
defaults write com.superlogical.rex rex.developer-mode-enabled -bool true
defaults write com.superlogical.rex rex.server.automatic-restart-enabled -bool true
defaults write com.superlogical.rex rex.server.block-plugin-reload-enabled -bool false
# Server comes from the app bundle (bundled, downloaded or source)
defaults write com.superlogical.rex rex.server.run-mode -string bundled
# Serve over Tailscale
defaults write com.superlogical.rex rex.server.tailnet-enabled -bool true
defaults write com.superlogical.rex rex.server.version-channel -string stable
