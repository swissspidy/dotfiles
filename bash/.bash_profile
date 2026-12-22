# shellcheck shell=bash
#
# Login shell initialization.
# Sets environment variables and PATH (including for non-interactive `bash -lc`),
# then hands off interactive setup to ~/.bashrc.

_path_remove() {
	local p=":$PATH:"
	while [[ $p == *":$1:"* ]]; do
		p="${p//":$1:"/:}"
	done
	p="${p#:}"
	PATH="${p%:}"
}

_path_prepend() {
	[[ -d "$1" ]] || return 0
	_path_remove "$1"
	PATH="$1${PATH:+:$PATH}"
}

_path_dedupe() {
	local old_ifs="$IFS" entry new_path=""
	IFS=:
	for entry in $PATH; do
		[[ -z "$entry" ]] && continue
		case ":$new_path:" in
			*":$entry:"*) ;;
			*) new_path="${new_path:+$new_path:}$entry" ;;
		esac
	done
	IFS="$old_ifs"
	PATH="$new_path"
}

# Homebrew (Apple Silicon or Intel).
if [[ -z "${HOMEBREW_PREFIX:-}" ]]; then
	if [[ -x /opt/homebrew/bin/brew ]]; then
		eval "$(/opt/homebrew/bin/brew shellenv bash)"
	elif [[ -x /usr/local/bin/brew ]]; then
		eval "$(/usr/local/bin/brew shellenv bash)"
	fi
fi
if [[ -n "${HOMEBREW_PREFIX:-}" ]]; then
	_path_prepend "${HOMEBREW_PREFIX}/sbin"
	_path_prepend "${HOMEBREW_PREFIX}/bin"
fi

# Load the default .profile if present.
# shellcheck source=/dev/null
[[ -s "$HOME/.profile" ]] && . "$HOME/.profile"

# Shared environment variables.
# shellcheck source=/dev/null
[[ -r "$HOME/.exports" ]] && . "$HOME/.exports"

# Google Cloud SDK (completion is loaded via Homebrew's bash_completion.d).
if [[ -n "${HOMEBREW_PREFIX:-}" && -r "${HOMEBREW_PREFIX}/share/google-cloud-sdk/path.bash.inc" ]]; then
	# shellcheck source=/dev/null
	. "${HOMEBREW_PREFIX}/share/google-cloud-sdk/path.bash.inc"
	unset script_link apparent_sdk_dir sdk_dir bin_path
fi

# Emscripten (run before fnm so fnm's Node takes precedence).
if [[ -f "$HOME/Workspace/GitHub/emsdk/emsdk_env.sh" ]]; then
	export EMSDK_QUIET=1
	# shellcheck source=/dev/null
	. "$HOME/Workspace/GitHub/emsdk/emsdk_env.sh"
fi

# Rust.
# shellcheck source=/dev/null
[[ -s "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# pnpm (installs global binaries directly into PNPM_HOME).
export PNPM_HOME="$HOME/Library/pnpm"
_path_prepend "$PNPM_HOME"

# Globally installed Composer packages.
_path_prepend "$HOME/.composer/vendor/bin"

# Bun.
export BUN_INSTALL="$HOME/.bun"
_path_prepend "$BUN_INSTALL/bin"

# User-local binaries (WP-CLI, agy, llama.cpp, uv tools, etc.).
_path_prepend "$HOME/.local/bin"

_path_dedupe
export PATH
unset -f _path_remove _path_prepend _path_dedupe

if [[ $- == *i* ]]; then
	# Interactive login shell: ~/.bashrc loads fnm (with --use-on-cd), ~/.extra,
	# prompt, aliases, functions, and completions.
	# shellcheck source=/dev/null
	[[ -r "$HOME/.bashrc" ]] && . "$HOME/.bashrc"
else
	# Non-interactive login shell: still expose default fnm Node and local env vars.
	if command -v fnm >/dev/null 2>&1; then
		eval "$(fnm env --shell bash)"
	fi
	# shellcheck source=/dev/null
	[[ -r "$HOME/.extra" ]] && . "$HOME/.extra"
fi
