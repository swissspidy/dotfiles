# Dotfiles

Personal macOS dotfiles for Bash (Homebrew Bash 5), Git, Ghostty, Husky, Composer, and Gemini.

## Highlights

* Fast Bash startup with a clean login (`.bash_profile`) / interactive (`.bashrc`) split, `fnm` for Node, `fzf` for fuzzy search, and `zoxide` (`z`/`zi`) for directory jumping
* Lazy-loaded user completions via `bash-completion@2` (`~/.local/share/bash-completion/completions/`)
* Useful aliases, functions, and a lightweight Git-aware prompt (`+` staged, `*` unstaged, `?` untracked)
* Nicer diffs (`diff-so-fancy`, `difftastic`, `mergiraf`, `podiff`)
* Ghostty config (`ghostty/.config/ghostty/config`) and a legacy Terminal.app theme (`terminal/swissspidy.terminal`)
* Sensible macOS defaults (`migration/configure_macos`)

## Setup

When switching computers, review and copy-paste the relevant steps from `./migration/backup_old_machine` on the old machine and `./migration/setup_new_machine` on the new machine (neither is meant to be executed directly). Run `./migration/configure_macos` to apply macOS defaults.

Homebrew packages are tracked in `Brewfile`. Check and update it with:

```bash
brew bundle check
brew bundle dump --force --no-vscode
```

Packages are symlinked with [GNU Stow](https://brandon.invergo.net/news/2012-05-26-using-gnu-stow-to-manage-your-dotfiles.html) using `--no-folding` so runtime state and secrets (such as `~/.composer/auth.json`) stay outside the repo:

```bash
mkdir -p ~/.composer ~/.config/husky ~/.config/ghostty ~/.gemini
stow --no-folding bash git composer husky ghostty
stow -t ~/.gemini --no-folding gemini
```

Machine-local and secret files (`bash/.extra`, `git/.gitconfig.local`, `gemini/extra.md`) are gitignored; keep `bash/.extra` and `~/.composer/auth.json` at mode `0600`.

## Linting

Shell scripts are checked in CI via [`.github/workflows/shellcheck.yml`](.github/workflows/shellcheck.yml). Run locally with:

```bash
shellcheck bash/.bash_profile bash/.bashrc bash/.bash_prompt bash/.exports bash/.aliases bash/.functions husky/.config/husky/init.sh bin/svn-p4merge.bash migration/*
```

## Credits

Inspired by:

* [paulirish](https://github.com/paulirish/dotfiles)
* [mathiasbynens](https://github.com/mathiasbynens/dotfiles/)
* [paulmillr](https://github.com/paulmillr/dotfiles)
* [gf3](https://github.com/gf3/dotfiles)
* [alrra](https://github.com/alrra/dotfiles)
