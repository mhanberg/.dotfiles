{ work, ... }:
{ pkgs, ... }@args:
let
  myLib = import ../lib.nix args;
in
{
  imports = [
    ./themes/rose-pine-moon.nix
    ./services/syncthing.nix
    (work.homeManagerModules.default { inherit myLib; })
  ];

  home.packages = with pkgs; [ yq-go ];

  programs.k9s = {
    enable = true;
  };

  services.syncthing.settings.folders =
    let
      macs = [
        "mitchells-mini"
        "mitchells-air"
      ];
      linux = [ "nublar" ];

      all = macs ++ linux;
    in
    myLib.fromHome {
      "/shared/notes".devices = all;
      "/shared/dash".devices = macs;
      "/shared/alfred".devices = macs;
      "/shared/streamdeck".devices = macs;
    };

  programs.tmux.extraConfig = ''
    bind C-l display-popup -E "nix run nixpkgs#gum input | xargs zk --working-dir=$HOME/notes/adobe til --title"
    bind C-o new-pane -x "90%" -y "90%" -X "5%" -Y 1 -S "fg=#c4a7e7" "tmux-switch-agents"
  '';

  programs.ghostty.package = null;

  programs.ssh.settings = {
    "*" = {
      identityAgent = "'~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock'";
    };
    "127.0.0.1" = {
      IdentitiesOnly = true;
      IdentityAgent = "none";
    };
  };

  programs.git = {
    signing.key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDckxDud0PGdGd60v/1SUa0pbWWe46FcVIbuTijwzeZR";
    settings.gpg.ssh.program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
    settings.gpg.format = "ssh";
    settings.commit.gpgSign = true;
  };
  programs.lazygit = {
    settings.git.autofetch = false;
  };

}
