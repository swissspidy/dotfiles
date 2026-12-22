# shellcheck shell=bash
#
# Interactive shell configuration.
# Sourced by ~/.bash_profile for login shells and directly by Bash for
# non-login interactive shells.

[[ $- == *i* ]] || return 0

# Homebrew Bash does not source /etc/bashrc for non-login interactive shells
# (login shells already get it via /etc/profile).
if ! shopt -q login_shell && [[ -r /etc/bashrc ]]; then
	# shellcheck source=/dev/null
	. /etc/bashrc
fi

# Ensure Homebrew is available when launched from a minimal non-login environment.
if [[ -z "${HOMEBREW_PREFIX:-}" ]]; then
	if [[ -x /opt/homebrew/bin/brew ]]; then
		eval "$(/opt/homebrew/bin/brew shellenv bash)"
	elif [[ -x /usr/local/bin/brew ]]; then
		eval "$(/usr/local/bin/brew shellenv bash)"
	fi
fi

# History and shell options.
shopt -s histappend checkwinsize cmdhist cdspell
if (( BASH_VERSINFO[0] >= 4 )); then
	shopt -s globstar dirspell
fi
HISTSIZE=64000
HISTFILESIZE=64000
: "${HISTTIMEFORMAT:=[%F %T %z] }"
HISTCONTROL="ignoreboth:erasedups"

# Needed by GPG pinentry in terminal sessions.
if [[ -t 0 ]]; then
	GPG_TTY="$(tty)"
	export GPG_TTY
fi

# Load functions before aliases so aliases don't expand inside function bodies.
# Load ~/.extra after both so it can override them and set DEFAULT_USERNAME / CNF_AI_CMD.
for _file in "$HOME/.functions" "$HOME/.aliases" "$HOME/.extra" "$HOME/.bash_prompt"; do
	# shellcheck source=/dev/null
	[[ -r "$_file" ]] && . "$_file"
done
unset _file

# Bash completion (user completions in ~/.local/share/bash-completion/completions/
# are lazy-loaded automatically by bash-completion@2).
if [[ -n "${HOMEBREW_PREFIX:-}" ]]; then
	if [[ -r "${HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh" ]]; then
		# shellcheck source=/dev/null
		. "${HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh"
	else
		for _completion in "${HOMEBREW_PREFIX}/etc/bash_completion.d/"*; do
			# shellcheck source=/dev/null
			[[ -r "$_completion" ]] && . "$_completion"
		done
		unset _completion
	fi
fi

# Reuse git completion for the `g` alias.
if declare -F __git_complete >/dev/null; then
	__git_complete g __git_main
fi

# fnm (Fast Node Manager). Strip any inherited multishell dir first to avoid
# accumulating stale entries across nested shells.
if command -v fnm >/dev/null 2>&1; then
	if [[ -n "${FNM_MULTISHELL_PATH:-}" ]]; then
		_p=":$PATH:"
		_p="${_p//":${FNM_MULTISHELL_PATH}/bin:"/:}"
		_p="${_p#:}"
		PATH="${_p%:}"
		unset _p
	fi
	eval "$(fnm env --use-on-cd --shell bash)"
fi

# chruby (Ruby version switcher; auto-switches on .ruby-version once per prompt
# instead of via auto.sh's DEBUG trap, which runs before every command).
if [[ -n "${HOMEBREW_PREFIX:-}" && -r "${HOMEBREW_PREFIX}/opt/chruby/share/chruby/chruby.sh" ]]; then
	# shellcheck source=/dev/null
	. "${HOMEBREW_PREFIX}/opt/chruby/share/chruby/chruby.sh"
	if [[ -r "${HOMEBREW_PREFIX}/opt/chruby/share/chruby/auto.sh" ]]; then
		_prev_debug_trap="$(trap -p DEBUG)"
		# shellcheck source=/dev/null
		. "${HOMEBREW_PREFIX}/opt/chruby/share/chruby/auto.sh"
		if [[ -n "$_prev_debug_trap" ]]; then
			eval "$_prev_debug_trap"
		else
			trap - DEBUG
		fi
		unset _prev_debug_trap
		# Preserve PROMPT_COMMAND's existing type (string vs. array) so tools like
		# bash-preexec that install via a string PROMPT_COMMAND keep working.
		_chruby_auto_hook() {
			local rc=$?
			chruby_auto
			return "$rc"
		}
		if [[ " ${PROMPT_COMMAND[*]:-} " != *["; "]_chruby_auto_hook["; "]* ]]; then
			if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a"* ]]; then
				PROMPT_COMMAND+=(_chruby_auto_hook)
			else
				# shellcheck disable=SC2128,SC2178 # PROMPT_COMMAND is a string in this branch.
				PROMPT_COMMAND="_chruby_auto_hook${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
			fi
		fi
	fi
fi

# direnv.
if command -v direnv >/dev/null 2>&1; then
	eval "$(direnv hook bash)"
fi

# fzf (fuzzy Ctrl+R history, Ctrl+T files, Alt+C dirs, and ** completion).
if command -v fzf >/dev/null 2>&1; then
	eval "$(fzf --bash)"
fi

# Command-not-found handler.
# Override the AI binary via CNF_AI_CMD in ~/.extra (set CNF_AI_CMD="" to disable),
# or define the function there directly.
if ! declare -F command_not_found_handle >/dev/null; then
	command_not_found_handle() {
		# Only offer to forward 3+-word commands to an AI CLI in an interactive TTY.
		if [[ $# -ge 3 && $- == *i* && -t 0 && -t 1 ]]; then
			local ai_cmd="${CNF_AI_CMD-gemini}"
			if [[ -n "$ai_cmd" ]] && command -v "$ai_cmd" >/dev/null 2>&1; then
				local reply=""
				read -r -n 1 -p "bash: $1: command not found. Ask ${ai_cmd##*/} instead? [y/N] " reply
				[[ -n "$reply" ]] && printf '\n' >&2
				if [[ $reply =~ ^[Yy]$ ]]; then
					"$ai_cmd" --prompt-interactive="$*"
					return $?
				fi
				return 127
			fi
		fi

		# Delegate to Homebrew's handler inside a subshell so sourcing it can
		# never overwrite this function if called directly.
		local handler="${HOMEBREW_REPOSITORY:-}/Library/Homebrew/command-not-found/handler.sh"
		if [[ -r "$handler" ]]; then
			(
				# shellcheck source=/dev/null
				. "$handler"
				if declare -F homebrew_command_not_found_handle >/dev/null; then
					homebrew_command_not_found_handle "$1"
					exit $?
				fi
				printf 'bash: %s: command not found\n' "$1" >&2
				exit 127
			)
			return $?
		fi

		printf 'bash: %s: command not found\n' "$1" >&2
		return 127
	}
fi

# zoxide (smarter `cd` via `z` and `zi`; keep at the end of ~/.bashrc).
if command -v zoxide >/dev/null 2>&1; then
	eval "$(zoxide init bash)"
	# Also trigger fnm's automatic Node switching after jumping with z / zi.
	if declare -F __fnm_use_if_file_found >/dev/null; then
		z() { __zoxide_z "$@" && __fnm_use_if_file_found; }
		zi() { __zoxide_zi "$@" && __fnm_use_if_file_found; }
	fi
fi
