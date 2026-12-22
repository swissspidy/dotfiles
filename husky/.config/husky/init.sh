# shellcheck shell=sh
# Husky v9+ user initialization (replaces ~/.huskyrc).
# See https://typicode.github.io/husky/how-to.html#node-version-managers-and-guis

# Homebrew (load before fnm so fnm's Node takes precedence over Homebrew's).
if [ -x /opt/homebrew/bin/brew ]; then
	eval "$(/opt/homebrew/bin/brew shellenv sh)"
elif [ -x /usr/local/bin/brew ]; then
	eval "$(/usr/local/bin/brew shellenv sh)"
fi

# fnm (Fast Node Manager).
if command -v fnm >/dev/null 2>&1; then
	eval "$(fnm env --shell bash)"
fi

# Globally installed Composer packages and user-local binaries.
[ -d "$HOME/.composer/vendor/bin" ] && PATH="$HOME/.composer/vendor/bin:$PATH"
[ -d "$HOME/.local/bin" ] && PATH="$HOME/.local/bin:$PATH"
export PATH
