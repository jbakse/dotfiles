# Dev tools and the shell: the parts of the Mac terminal setup worth having on Linux.
{ config, lib, pkgs, ... }:
let
  vm = config.networking.hostName == "linux";
in
{
  nixpkgs.config.allowUnfree = true; # Claude Code and VS Code are not open source

  environment.systemPackages = with pkgs; [
    claude-code # `claude`; updates when the flake is updated (nix flake update)
    (callPackage ./pkgs/claude-desktop.nix { }) # `claude-desktop`, Anthropic's Linux beta
    vscode # `code`
    nodejs_24
    pnpm
    gh # GitHub CLI; run `gh auth login` once
    git
    eza
    bat
    fzf
    marktext # WYSIWYG markdown editor, stands in for the Mac's editmd (`editmd` alias)

    # small games
    nethack # `nethack`, in the terminal
  ];

  # lets ordinary downloaded Linux programs run on NixOS (VS Code extensions, npm
  # packages with bundled binaries); without it they fail with "no such file"
  programs.nix-ld.enable = true;

  #/ git: the same settings as ~/dotfiles/.gitconfig on the Mac
  programs.git = {
    enable = true;
    config = {
      user.name = "Justin Bakse";
      user.email = "justin@tsfim.com";
      init.defaultBranch = "main";
      core.editor = "code --wait";
      push.autoSetupRemote = true;
      pull.rebase = true;
      diff.colorMoved = "default";
      credential."https://github.com".helper = [
        ""
        "!gh auth git-credential"
      ];
      credential."https://gist.github.com".helper = [
        ""
        "!gh auth git-credential"
      ];
    };
  };

  #/ zsh with Oh My Zsh, as on the Mac
  users.users.jbakse.shell = pkgs.zsh;
  programs.zsh = {
    enable = true;
    ohMyZsh = {
      enable = true;
      theme = "robbyrussell";
    };
    syntaxHighlighting.enable = true;
    autosuggestions = {
      enable = true;
      highlightStyle = "fg=#666666";
      strategy = [
        "history"
        "completion"
      ];
    };
    shellAliases = {
      ls = "eza -alF --git";
      lst = "eza -lFT --git";
      less = "bat";
      more = "bat";
      browse = ''fzf --preview "bat --style=numbers --color=always --line-range :500 {}"'';
      "reload!" = "exec zsh";
      editmd = "marktext"; # same command as on the Mac
    };
    interactiveShellInit = ''
      export MANPAGER="sh -c 'col -bx | bat -l man -p'"

      #/ welcome message
      echo
      echo -e "\033[30m\033[48;5;217m H\033[48;5;223me\033[48;5;229ml\033[48;5;229ml\033[48;5;194mo\033[48;5;194m,\033[48;5;159m L\033[48;5;159mi\033[48;5;183mn\033[48;5;183mu\033[48;5;218mx\033[48;5;218m!\033[48;5;223m \033[0m"
      echo
      echo -e " \033[1;36mkeybindings\033[0m"
      echo -e " \033[33mctrl-c\033[0m / \033[33mctrl-v\033[0m  copy / paste (Cmd works too)"
      echo -e " \033[33mctrl-shift-c\033[0m   stop the running program"
      echo -e " \033[33mctrl-r\033[0m         fuzzy search command history"
      echo -e " \033[33mctrl-t\033[0m         fuzzy find files"
      echo
      echo -e " \033[1;36maliases\033[0m"
      echo -e " \033[33mls\033[0m             eza with details and git status"
      echo -e " \033[33mlst\033[0m            eza tree view"
      echo -e " \033[33mless\033[0m / \033[33mmore\033[0m    bat (syntax-highlighted pager)"
      echo -e " \033[33mman\033[0m            bat-powered man pages"
      echo -e " \033[33mbrowse\033[0m         fuzzy find files with bat preview"
      echo -e " \033[33mz <dir>\033[0m        jump to a directory (zoxide)"
      echo -e " \033[33mreload!\033[0m        restart the shell"
      echo -e " \033[33meditmd <file>\033[0m  open a markdown file in MarkText (wysiwyg)"
      echo
      echo -e " \033[1;36mtools\033[0m"
      echo -e " \033[33mclaude\033[0m         Claude Code"
      echo -e " \033[33mclaude-desktop\033[0m Claude desktop app"
      echo -e " \033[33mcode\033[0m           VS Code"
      echo -e " \033[33mgh\033[0m             GitHub CLI"
      echo -e " \033[33mnode\033[0m / \033[33mpnpm\033[0m    Node 24"
      echo -e " \033[33mnethack\033[0m        the classic dungeon game"
      echo
      echo -e " \033[1;36mniri\033[0m (Mod is the Cmd key on a Mac keyboard)"
      echo -e " \033[33mMod+T\033[0m          terminal"
      echo -e " \033[33mMod+D\033[0m          app launcher"
      echo -e " \033[33mMod+Q\033[0m          close window"
      echo -e " \033[33mMod+O\033[0m          overview"
      echo -e " \033[33mMod+Up/Down\033[0m    windows in the column, then the next workspace (+Ctrl moves the window)"
      echo -e " \033[33mMod+F\033[0m          maximize column"
      echo -e " \033[33mMod+Alt+F\033[0m      hide app toolbars, stay in column (windowed fullscreen)"
      echo -e " \033[33mMod+Shift+F\033[0m    fullscreen"
      echo -e " \033[33mMod+Shift+C\033[0m    center column"
      echo -e " \033[33mMod+Shift+V\033[0m    float / unfloat window (Mod+Ctrl+V switches focus)"
      echo -e " \033[33mMod+Tab\033[0m        recent windows (Alt+Tab if the Mac takes Cmd+Tab)"
      echo -e " \033[33mMod+Alt+L\033[0m      lock screen"
      echo -e " \033[33mMod+Shift+Esc\033[0m  session menu (log out, reboot, power off)"
      echo -e " \033[33mMod+Shift+/\033[0m    all shortcuts (custom ones above may be missing)"
      echo
    ''
    + (
      if vm then
        ''
          echo -e " \033[1;36mvmware\033[0m"
          echo -e " \033[33mCtrl+Cmd\033[0m       release keyboard and mouse to the Mac"
          echo -e " \033[33mCtrl+Cmd+F\033[0m     Fusion fullscreen"
          echo
          echo -e " \033[1;36mthis machine\033[0m"
          echo -e " \033[33m~/shared\033[0m       the Mac's ~/linux-shared folder"
          echo -e " to change the system: edit ~/dotfiles/nixos on the Mac, then run \033[33mlinux-vm rebuild\033[0m there"
          echo
        ''
      else
        ''
          echo -e " \033[1;36mgames\033[0m"
          echo -e " \033[33msteam\033[0m          Steam (Proton runs Windows games; check protondb.com)"
          echo -e " \033[33mgamescope\033[0m      launch option: gamescope -W 3840 -H 2160 -f -- %command%"
          echo
          echo -e " \033[1;36mthis machine\033[0m (${config.networking.hostName})"
          echo -e " Mod is the Windows key on a PC keyboard"
          echo -e " to change the system: edit ~/dotfiles/nixos on the Mac, then run \033[33mnixbox rebuild\033[0m there"
          echo
        ''
    );
  };
  programs.fzf = {
    keybindings = true; # ctrl-r, ctrl-t
    fuzzyCompletion = true;
  };
  programs.zoxide.enable = true;

  # an empty ~/.zshrc stops zsh's first-run questionnaire; the real config is above
  systemd.tmpfiles.rules = [ "f /home/jbakse/.zshrc 0644 jbakse users -" ];
}
