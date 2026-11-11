{
  pkgs,
  lib,
  config,
  ...
}@args:
let
  myLib = import ../lib.nix args;
in
{
  nixpkgs.config.allowUnfree = true;
  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "23.11"; # Please read the comment before changing.

  imports = [
    ./packages.nix
    ./modules/fzf.nix
    ./tmux.nix
  ];

  services.home-manager.autoExpire = {
    enable = true;
    frequency = "weekly";
  };

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    ".bin".source = ../../bin;
    ".bin".recursive = true;
    ".config".source = ../../config;
    ".config".recursive = true;
    ".gitignore_global".source = ../../gitignore_global;
    ".xterm-256color.terminfo".source = ../../xterm-256color.terminfo;
  };

  home.activation = {
    neovim = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      main() {
        instances=$(${pkgs.neovim-remote}/bin/nvr --serverlist)
        theme="$(cat $HOME/.motchvim-theme)"

        for inst in $instances; do
          # fzf-lua starts remote nvim instances that don't need to be killed
          if [[ ! "$inst" =~ "fzf" ]]; then
            # echo "==> ${pkgs.neovim-remote}/bin/nvr --servername $inst --remote-send ':colorscheme $theme<cr>' --nostart"
            ${pkgs.neovim-remote}/bin/nvr --servername "$inst" --remote-send ":colorscheme $theme<cr>" --nostart
          fi
        done
      }

      run main
    '';
    tmux = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      main() {
        ${pkgs.tmux}/bin/tmux has-session || return 0

        run ${pkgs.tmux}/bin/tmux source-file $HOME/.config/tmux/tmux.conf
      }

      run main
    '';
  };

  xdg.enable = true;

  programs.rummage = {
    enable = true;
    settings = {
      search_paths = [
        (myLib.joinHome "/shared/notes")
        (myLib.joinHome "/.dotfiles")
      ];
      exclude_path_components = [
        ".git"
        ".direnv"
        "node_modules"
        "deps"
        "venv"
        "target"
      ];
      max_search_depth = 3;
      follow_links = true;
      workspace_definitions = [
        {
          name = "elixir";
          has_any_file = [ "mix.exs" ];
        }
        {
          name = "rust";
          has_any_file = [ "Cargo.toml" ];
        }
        {
          name = "code";
          has_any_file = [ ".git" ];
        }
        {
          name = "notes";
          has_any_file = [ ".zk" ];
        }
      ];
    };
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
  };

  programs.gh = {
    enable = true;
    extensions = with pkgs; [
      gh-stack
      gh-notify
    ];
  };

  programs.git = {
    enable = true;
    signing = {
      #   key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDckxDud0PGdGd60v/1SUa0pbWWe46FcVIbuTijwzeZR";
      format = "openpgp";
    };
    includes = [ { path = "~/.gitconfig.local"; } ];

    settings = {
      user = {
        name = "Mitchell Hanberg";
        email = "mitch@mitchellhanberg.com";
      };
      push.default = "simple";
      color.branch = "auto";
      core = {
        excludesFile = "~/.gitignore_global";
        editor = "nvim";
      };
      pull.ff = "only";
      init.defaultBranch = "main";
      gpg.format = "ssh";
      gpg.ssh.allowedSignersFile = "~/.ssh/allowed_signers";
      commit.gpgSign = true;
      rebase.updateRefs = true;
      rerere.enabled = true;
    };
  };

  programs.btop.enable = true;
  programs.btop.settings.theme_background = true;

  programs.zsh = {
    enable = true;
    autocd = true;
    dotDir = "${config.xdg.configHome}/zsh";
    enableVteIntegration = true;
    autosuggestion.enable = true;
    fastSyntaxHighlighting.enable = true;

    plugins = [
      {
        name = "ohmyzsh-key-bindings";
        src = pkgs.fetchFromGitHub {
          owner = "kytta";
          repo = "ohmyzsh-key-bindings";
          rev = "main";
          sha256 = "sha256-BXIYzHxmHHThMko+f87HL0/Vak53Mfdr/4VCrll8OiM=";
        };
      }
    ];
    sessionVariables = {
      EDITOR = "nvim";
      ERL_AFLAGS = "-kernel shell_history enabled";
      KERL_BUILD_DOCS = "yes";
      CLOUD = "$HOME/Library/Mobile Documents/com~apple~CloudDocs/";
      ICLOUD = "$HOME/Library/Mobile Documents/com~apple~CloudDocs";
    };

    shellAliases = {
      tsr = "tailscale serve reset";

      dev = "tmux-open-project";

      # nublar = "ssh -q mitchell@nublar -L 4999:localhost:4999 -L 8000:localhost:8000";
      tmux = "direnv exec / tmux";
      blog = "cd ~/Development/blog";
      em = "mix ecto.migrate";
      git-trigger-build = "git commit --allow-empty -m 'Trigger Build'";
      gpu = "git push -u origin";
      gd = "git diff";
      gwip = "git add . && git commit -m 'WIP'";
      gtb = "git-trigger-build";
      tree = "tree | less";
      unwrap-last-commit = "git reset HEAD~1";
      mxi = "mix";
      shfmt = "shfmt -i 2";
      ls = "eza";

      dadbod = "nvim -c ':DBUI'";

      # docker
      dc = "docker-compose";
      docker-image-remove = "docker image rm $(docker image ls -q) --force";

      # gh aliases
      ghc = "gh repo clone";
      ghv = "gh repo view -w";

      # elixir
      mtc = "WALLABY_DRIVER=chrome mix test";
      mts = "WALLABY_DRIVER=selenium mix test";

      # tmux
      tp = "tmux ls -F #S";

      # zk
      notes = "zk edit --match=README --tag=startup";
    };

    profileExtra =
      if pkgs.stdenv.hostPlatform.isDarwin then
        ''
          eval $(/opt/homebrew/bin/brew shellenv zsh)
        ''
      else
        "";

    initContent = ''
      setopt ignore_eof
      export EDITOR=nvim

      path() {
        echo $PATH | tr ':' '\n'
      }

      # aliases that use env vars or spaces
      alias icloud="cd $HOME/Library/Mobile\ Documents/com~apple~CloudDocs"
      alias home="cd $HOME"
      alias rebuild-blog="curl -X POST -d {} https://api.netlify.com/build_hooks/$NETLIFY_BLOG_ID"
      export PATH="$HOME/.bin:$PATH"
      # export PATH="$HOME/.local/bin:$PATH"

      export PATH="$HOME/.bin:$PATH"
    '';
  };

  programs.bat.enable = true;
  programs.bat.themes = {
    kanagawa = {
      src = pkgs.fetchFromGitHub {
        owner = "obergodmar";
        repo = "kanagawa-tmTheme"; # Bat uses sublime syntax for its themes
        rev = "edb1e41256421a7b26348c80146bcff2c3e37f34";
        sha256 = "5Gj0Jz6UUm55v5d7V7E89ujUDSn0aGsZrOMS5FXduAE=";
      };
      file = "Kanagawa.tmTheme";
    };
  };

  programs.fzf = {
    enable = true;
    defaultCommand = "rg --files --hidden --glob '!.git/'";
  };
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  programs.starship = {
    enable = true;
    settings = {
      format = ''
        [┌](bold white) $time
        [│](bold white)$all'';
      command_timeout = 1000;
      character = {
        format = "[└ ](bold white)$symbol ";
        success_symbol = "[](bold yellow)";
        error_symbol = "[](bold red)";
      };
      cmd_duration = {
        min_time = 5000;
        format = "took [$duration](bold yellow)";
      };
      git_metrics = {
        disabled = false;
      };
      time = {
        disabled = false;
        use_12hr = true;
        format = "[$time](bold yellow)";
      };
      aws = {
        symbol = "  ";
      };
      conda = {
        symbol = " ";
      };
      dart = {
        symbol = " ";
      };
      directory = {
        read_only = " ";
        style = "bold blue";
        substitutions = {
          "/Library/Mobile Documents/com~apple~CloudDocs" = "/iCloud";
        };
      };
      docker_context = {
        disabled = true;
        symbol = " ";
      };
      elixir = {
        symbol = " ";
      };
      elm = {
        symbol = " ";
      };
      git_branch = {
        symbol = " ";
      };
      golang = {
        symbol = " ";
      };
      hg_branch = {
        symbol = " ";
      };
      java = {
        symbol = " ";
      };
      julia = {
        symbol = " ";
      };
      memory_usage = {
        symbol = " ";
      };
      nim = {
        symbol = " ";
      };
      nix_shell = {
        symbol = " ";
      };
      package = {
        symbol = " ";
        disabled = true;
      };
      perl = {
        symbol = " ";
      };
      php = {
        symbol = " ";
      };
      python = {
        symbol = " ";
      };
      ruby = {
        symbol = " ";
      };
      rust = {
        symbol = "󱘗 ";
      };
      scala = {
        symbol = " ";
      };
      shlvl = {
        symbol = " ";
      };
      swift = {
        symbol = "󰛥 ";
      };
    };
  };

  programs.mise = {
    enable = false;
  };

  programs.ghostty = {
    enable = true;
    installBatSyntax = false;
    settings = {
      shell-integration-features = "no-cursor,ssh-env,ssh-terminfo";
      font-family = "JetBrainsMono Nerd Font Mono";
      font-thicken = false;

      cursor-style-blink = false;
    };
  };

  programs.lazygit = {
    enable = true;
    settings = {
      git = {
        diffRenderers = [
          {
            name = "delta";
            type = "stdinFilter";
            colorArg = "always";
            command = "delta --dark --paging=never";
          }
        ];
        commit = {
          signOff = false;
          verbose = "default";
        };
        branchLogCmd = "git log --graph --color=always --abbrev-commit --decorate --date=relative --pretty=medium {{branchName}} --";
        allBranchesLogCmds = [
          "git log --graph --all --color=always --abbrev-commit --decorate --date=relative  --pretty=medium"
        ];
        overrideGpg = true;
        disableForcePushing = false;
        confirmOnQuit = false;
        os = {
          open = "open -- {{filename}}";
          openLink = "open {{link}}";
        };
        disableStartupPopups = false;
        notARepository = "prompt";
      };
    };
  };

  programs.home-manager.enable = true;
}
