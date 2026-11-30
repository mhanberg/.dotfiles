default:
  @just --list

# update all flake inputs flake.lock
update-flake-inputs:
  #!/usr/bin/env bash
  set -euxo pipefail
  nix flake update
  if git diff --exit-code flake.lock > /dev/null 2>&1; then
    echo "no changes to flake.lock"
  else
    echo "committing flake.lock"
    git add flake.lock
    git commit -m "chore(nix): update flake.lock"
  fi

# update one input in flake.lock
update-flake-input input:
  #!/usr/bin/env bash
  set -euxo pipefail
  nix flake update {{ input }}
  if git diff --exit-code flake.lock > /dev/null 2>&1; then
    echo "no changes to flake.lock"
  else
    echo "committing flake.lock"
    git add flake.lock
    git commit -m "chore(nix): update {{ input }} flake.lock"
  fi

# run home-manager switch
hm:
  home-manager switch --flake ~/.dotfiles -b backup

# rebuild nix darwin
[macos]
rebuild:
  nix flake archive ~/.dotfiles
  sudo darwin-rebuild switch --flake ~/.dotfiles

# rebuild nixos
[linux]
rebuild:
  sudo nixos-rebuild switch --flake ~/.dotfiles

# update and upgrade homebrew packages
[macos]
update-brew:
  brew update && brew upgrade

# fix shell files. this happens sometimes with nix-darwin
[macos]
fix-shell-files:
  #!/usr/bin/env bash
  set -euxo pipefail

  sudo mv /etc/zshenv /etc/zshenv.before-nix-darwin
  sudo mv /etc/zshrc /etc/zshrc.before-nix-darwin
  sudo mv /etc/bashrc /etc/bashrc.before-nix-darwin

# updates brew, darwin, and runs home-manager
[macos]
update: update-brew hm rebuild

news:
  home-manager news --flake .
  

