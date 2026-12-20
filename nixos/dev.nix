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

      #/ line editing keys for the Mac-like scheme (keyd sends these for Cmd/Opt combos)
      bindkey '^[[H' beginning-of-line        # Home      (Cmd+Left)
      bindkey '^[[F' end-of-line              # End       (Cmd+Right)
      bindkey '^[[1;5D' backward-word         # Ctrl+Left (Opt+Left)
      bindkey '^[[1;5C' forward-word          # Ctrl+Right (Opt+Right)
      bindkey '^H' backward-kill-word         # Ctrl+Backspace (Opt+Backspace)
      bindkey '^[[3;5~' kill-word             # Ctrl+Delete (Opt+Delete)
      bindkey '^[[3~' delete-char             # Delete
      bindkey '^U' backward-kill-line         # Ctrl+U (Cmd+Backspace)

      #/ welcome message
      echo
      echo -e "\033[30m\033[48;5;217m H\033[48;5;223me\033[48;5;229ml\033[48;5;229ml\033[48;5;194mo\033[48;5;194m,\033[48;5;159m L\033[48;5;159mi\033[48;5;183mn\033[48;5;183mu\033[48;5;218mx\033[48;5;218m!\033[48;5;223m \033[0m"
      echo
      echo -e " \033[1;36mkeys\033[0m (Mac-like, same on nixbox and the VM; full chart: ~/dotfiles/KEYS.html on the Mac)"
      echo -e " \033[33mCmd+C / Cmd+V\033[0m  copy / paste (terminal too)    \033[33mCtrl+C\033[0m  stop the running program"
      echo -e " \033[33mCmd+Left/Right\033[0m line start / end              \033[33mOpt+Left/Right\033[0m  word left / right"
      echo -e " \033[33mCmd+Space\033[0m      launcher                       \033[33mCmd+Tab\033[0m  recent windows (Cmd+\` same app)"
      echo -e " \033[33mCtrl+Left/Right\033[0m next window                  \033[33mCtrl+Up/Down\033[0m  tabs, then next workspace (+Shift moves)"
      echo -e " \033[33mCmd+W / Cmd+Q\033[0m  close this terminal           \033[33mCtrl+Opt+Q\033[0m  close any window"
      echo -e " \033[33mCtrl+[ / Ctrl+]\033[0m pull window into the next column (tabs) / push out"
      echo -e " \033[33mCmd+Shift+3/4/5\033[0m screenshot screen / area / window    \033[33mCtrl+Cmd+F\033[0m  full screen"
      echo -e " \033[33mctrl-r\033[0m         fuzzy search command history   \033[33mctrl-t\033[0m  fuzzy find files"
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
      echo -e " \033[1;36mniri\033[0m (Ctrl+Opt; add Shift to move instead of focus)"
      echo -e " \033[33mCtrl+Opt+Up\033[0m        overview (like Mission Control)   \033[33mCtrl+Opt+Down\033[0m  column as tabs, or not"
      echo -e " \033[33mCtrl+Opt+drag\033[0m      move window (right-drag resizes)"
      echo -e " \033[33mCtrl+Opt+Left/Right\033[0m focus column (+Shift moves it)   \033[33mCtrl+Opt+J/K\033[0m  window down / up"
      echo -e " \033[33mCtrl+Opt+T\033[0m         terminal"
      echo -e " \033[33mCtrl+Opt+Q\033[0m         close window"
      echo -e " \033[33mCtrl+Opt+R\033[0m         cycle column width     \033[33mCtrl+Opt+F\033[0m  maximize column"
      echo -e " \033[33mCtrl+Opt+Shift+F\033[0m   fullscreen             \033[33mCtrl+Opt+G\033[0m  windowed fullscreen"
      echo -e " \033[33mCtrl+Opt+C\033[0m         center column          \033[33mCtrl+Opt+V\033[0m  float / unfloat"
      echo -e " \033[33mCtrl+Opt+1-9\033[0m       workspace 1-9 (+Shift moves the column there)"
      echo -e " \033[33mCtrl+Opt+Shift+Backspace\033[0m lock    \033[33mCtrl+Opt+Shift+Esc\033[0m session menu"
      echo -e " \033[33mCtrl+Opt+Shift+/\033[0m   all shortcuts (shown as Super+...)"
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
          echo -e " on a PC keyboard the Windows key is Cmd"
          echo -e " \033[33m~/shared\033[0m       shared with the Mac as nixbox_shared (smb://nixbox.local/nixbox_shared; the clipboard is shared too)"
          echo -e " streamed to the Mac with Moonlight (Ctrl+Opt+Shift+Q leaves, +Z releases the keyboard)"
          echo -e " to change the system: edit ~/dotfiles/nixos on the Mac, then run \033[33mnixbox rebuild\033[0m there"
          echo -e " themes: \033[33mnixbox theme acid\033[0m / \033[33mnixbox theme default\033[0m on the Mac (nixos/theme.nix)"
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
