#!/usr/bin/env zsh

# Set macOS defaults
if ! "$DOTFILES_ROOT/macos/set-defaults.sh"; then
	echo "Failed to set macOS defaults" >&2
	exit 1
fi

# Set default file handlers
"$DOTFILES_ROOT/macos/set-file-handlers.sh"

# Extend default key bindings
echo "Extending default key bindings..."
if ! [[ -d "$HOME/Library/KeyBindings" ]]; then
	mkdir "$HOME/Library/KeyBindings"
else
	echo "  KeyBindings directory already exists, skipping creation"
fi
ln -sf "$DOTFILES_ROOT/macos/DefaultKeyBinding.dict" "$HOME/Library/KeyBindings/DefaultKeyBinding.dict"
echo "  Default key bindings extended successfully"

# Install keyboard layout with German Umlauts
# https://github.com/patrick-zippenfenig/us-with-german-umlauts
# * option + a => ä
# * option + o => ö
# * option + u => ü
# * option + s => ß
# * option + shift + a => Ä
# * option + shift + o => Ö
# * option + shift + u => Ü
# * option + shift + s => ẞ
# * option + e => €
echo "Installing keyboard layout with German Umlauts..."
sudo cp -R "$DOTFILES_ROOT/macos/US-with-German-Umlauts.bundle" "/Library/Keyboard Layouts/"
echo "  Keyboard layout installed successfully"

# Don't show last login message in terminal
echo "Configuring terminal to not show last login message..."
if ! [[ -f "$HOME/.hushlogin" ]]; then
	touch "$HOME/.hushlogin"
	echo "  .hushlogin created successfully"
else
	echo "  .hushlogin already exists, skipping creation"
fi

# Use Touch ID for sudo
echo "Configuring Touch ID for sudo..."
if ! grep -q "pam_tid.so" /etc/pam.d/sudo; then
	sudo cp /etc/pam.d/sudo /etc/pam.d/sudo.bak
	sudo sed -i "1a auth       sufficient     pam_tid.so" /etc/pam.d/sudo
	echo "  Added Touch ID to sudo"
else
	echo "  Touch ID already configured for sudo, skipping"
fi

# Make SF Mono available outside of Terminal.app
echo "Installing SF Mono font..."
cp -R /System/Applications/Utilities/Terminal.app/Contents/Resources/Fonts/ /Library/Fonts/

# Build AddToRecent Swift tool
echo "Building AddToRecent..."
if swiftc "$DOTFILES_ROOT/macos/AddToRecent.swift" -o "$DOTFILES_ROOT/macos/AddToRecent" 2>/dev/null; then
	echo "  AddToRecent built successfully"
else
	echo "  Failed to build AddToRecent" >&2
fi

# Start the tmux server at GUI login so ssh tmux sessions keep keychain access
echo "Installing tmux server LaunchAgent..."
mkdir -p "$HOME/Library/LaunchAgents"
cp "$DOTFILES_ROOT/macos/com.nnguyen2.tmux-server.plist" "$HOME/Library/LaunchAgents/"
launchctl bootout "gui/$(id -u)/com.nnguyen2.tmux-server" 2>/dev/null
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.nnguyen2.tmux-server.plist"

# Serve the local Vercel Board (vb serve) at http://127.0.0.1:4100 for board-tui and agents
echo "Installing Board server LaunchAgent..."
cp "$DOTFILES_ROOT/macos/com.nnguyen2.board-serve.plist" "$HOME/Library/LaunchAgents/"
launchctl bootout "gui/$(id -u)/com.nnguyen2.board-serve" 2>/dev/null
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.nnguyen2.board-serve.plist"

# Allow apps downloaded from anywhere
echo "Allowing apps downloaded from anywhere..."
sudo spctl --master-disable
