# Dotfiles

This repo is designed to manage dotfiles with [GNU Stow](https://www.gnu.org/software/stow/stow.html).

Stow allows you to easily manage collections of symlinks, which is perfect for dotfiles.

This repo stores multiple configurations, each for a particular program or collections of tightly integrated programs (such as `hyprland`, `hyprlock`, `hypridle` and `hyprpaper`, which are all included in the [hyprland](./hyprland) configuration).

The configurations are stored in separate directories in the root of the repo. You "install" a configuration by running `stow <config dir name>` from within the repo, which will create symlinks for all files in the specified directory in the target directory. Each configuration's directory is structured to mirror a home directory with the expectation that your own home directory is the target.

Note that Stow's default target is actually the parent directory of the current working directory, so it's easiest to clone this repo directly into your home directory. Otherwise you'll need to include the `--target $HOME` flag in your `stow` commands to specify your home directory as the target. Your choice :)

## Get started

1. Install GNU Stow

2. Clone this repo to your home directory

3. Install configurations with `stow <configuration directory name>`. For example:

   ```sh
   stow neovim # Symlinks everything in 'neovim' directory
   stow git    # Symlinks everything in the 'git' directory
   ```

   You can install multiple packages at once:

   ```sh
   stow neovim zsh git alacritty # Symlinks everything in the 'neovim', 'zsh', 'git' and 'alacritty' directories
   ```

## Important notes about each config

### Ghostty

If Ghostty doesn't include the theme in the bundle, you'll need to install it like so:

```sh
mkdir -p ~/.config/ghostty/themes
curl -fL "https://raw.githubusercontent.com/mbadolato/iTerm2-Color-Schemes/master/ghostty/Catppuccin%20Mocha" -o "$HOME/.config/ghostty/themes/Catppuccin Mocha"
```

> It seems to be included by default in the bundle on MacOS, but not when installing on Fedora (via Terra).

### Neovim

A modern configuration of Neovim, requiring at least 0.12.x as it uses the new built-in `vim.pack` package manager.

More information/documentation [available here](neovim/.config/nvim/README.md).

### LazyVim

A separate LazyVim distribution install at `~/.config/lazyvim/`. This was what I was using while I learnt Neovim, before writing my own config from scratch.

Customisations from the OOTB LazyVim experience include:

- Replaces the large LAZYVIM ASCII header with "Welcome"
- Dashboard shows root/CWD, git status, git log, and Neovim/LazyVim versions
- Sets conceal level to zero — this was extremely annoying when writing Markdown
- Explorer shows hidden files with normal font colour; git-ignored files appear greyed out
- Files picker shows hidden files but not git-ignored files
- `<leader>l*` keymaps for Lazy, LazyHealth, config, and extras
- Opens the Snacks dashboard when the last buffer is deleted
- Git blame in ghost text on the current line
- Sidekick for AI-assisted programming (via LazyVim extra)
- Language extras: Go, PHP, Python, TypeScript, Terraform, Docker, JSON, TOML, Tailwind, and more
- Disables inlay hints by default

This can be launched with `NVIM_APPNAME=lazyvim nvim`, or `lazyvim` if the ZSH config from this repo is being used.

### Neovim plugin cache

Managing multiple installations of Neovim can be messy if not done properly. If things get messy you can clear all installed plugins and their cache like so:

```sh
# Dlete HTTP/LSP downloads, logs and package caches
rm -r ~/.cache/nvim
# Deletes Shada (history, registers), swap files, and undo history
rm -r ~/.local/state/nvim
# Dletes installed plugins, treesitter parsers and LSP servers
rm -r ~/.local/share/nvim
```

### Alacritty

Alacritty expects the Fira Code Nerd Font to be installed and available.

#### How to install Fira Code Nerd Font on Linux

NOTE: This will be different on MacOS

1. Download the Fira Code Nerd Font

https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/FiraCode.zip

2. Create a fonts directory (if it doesn't exist):

```sh
# For system-wide
sudo mkdir -p /usr/local/share/fonts/nerd-fonts/FiraCode

# For your user only
mkdir -p ~/.local/share/fonts/FiraCode
```

3. Copy or move the font files (e.g., .ttf or .otf) into that directory.

4. Grant correct permissions if system-wide:

```sh
sudo chown -R root: /usr/local/share/fonts/nerd-fonts/FiraCode
sudo chmod 644 /usr/local/share/fonts/nerd-fonts/FiraCode/*
```

5. Rebuild the font cache

```sh
fc-cache -fv
```

6. Verify the font is installed

```sh
fc-list | grep -i "FiraCode"
```

### ZSH

To make ZSH your default shell, run the following. Note that if you use `sudo`, it will change the default shell for the root user instead of your user.

```sh
chsh -s $(which zsh)
```

Shared config is split into modules under `~/.zsh/`. `.zshrc` sources each module, then an optional host overlay, then plugins. Create `~/.zsh` as a real directory before `stow zsh` (or clone plugins first) so Stow does not fold the whole `.zsh` tree into one symlink; plugins and `extra.zsh` should live beside the stowed modules, not inside the repo.

ZSH expects that the following plugins are cloned to `~/.zsh/*` (not stowed):

```sh
git clone https://github.com/zsh-users/zsh-autosuggestions.git ~/.zsh/zsh-autosuggestions
git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ~/.zsh/zsh-syntax-highlighting
git clone https://github.com/zsh-users/zsh-history-substring-search.git ~/.zsh/zsh-history-substring-search
```

It also sources `~/.zsh/extra.zsh` for host-specific additional config, aliases, functions, etc. That file is intentionally untracked (same idea as `.gitconfig.local`). If a host needs `GITHUB_TOKEN` in the environment, set it there (for example `export GITHUB_TOKEN=$(gh auth token)`). Example snippets I put in `extra.zsh` on some machines:

Start SSH agent:

```sh
if [ -z "$SSH_AUTH_SOCK" ]; then
  # Check for a currently running instance of the agent
  RUNNING_AGENT="`ps -ax | grep 'ssh-agent -s' | grep -v grep | wc -l | tr -d '[:space:]'`"
  if [ "$RUNNING_AGENT" = "0" ]; then
    # Launch a new instance of the agent
    ssh-agent -s &> $HOME/.ssh/ssh-agent
  fi
  eval `cat $HOME/.ssh/ssh-agent`
fi
```

Set keyboard brightness on the Lenovo laptop:

```sh
brightnessctl --device='platform::kbd_backlight' set 1
```

### Git

Similar to how ZSH sources `~/.zsh/extra.zsh` (which is not committed) for host-specific config, the Git config points to a `~/.gitconfig.local` file for any additional host-specific or sensitive Git config you'd like to apply, such as GPG config. Create this file to use it as it's not committed.

The global config sets `editor = nvim`, uses `main` as the default branch, rebases on pull, and includes a global gitignore for editor and OS junk files.

### OpenCode

Requires `GITHUB_PERSONAL_ACCESS_TOKEN` for the GitHub MCP server

Final config can be verified with `opencode --standalone debug config`.

### Hyprland

My Hyprland config depends on my Quickshell config for a bar, launcher and notifications.

I have Hyprland installed alongside KDE Plasma on my Arch machine. I want the Hyprland session to use the same wallet, so I have it configured to start `/usr/lib/pam_kwallet_init` on start. See: https://wiki.archlinux.org/title/KDE_Wallet?utm_source=chatgpt.com#Unlocking_KWallet_automatically_in_a_window_manager

The flow goes:

1. Plasma Login Manager: Password authentication through PAM
2. pam_kwallet5.so: Passes wallet-unlock credentials to KWallet
3. Hyprland starts: Runs pam_kwallet_init to complete integration
4. Applications open with KWallet 6: Existing sessions and info in wallet remain accessible

## Notes for new machines

### Mac OS

```sh
# Disable the hold key for accented alternatives
defaults write -g ApplePressAndHoldEnabled -bool false
```
