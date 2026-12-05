{
  config,
  lib,
  pkgs,
  ...
}:

let
  tl-pinned = import (fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/63dacb46bf939521bdc93981b4cbb7ecb58427a0.tar.gz";
    sha256 = "1lr1h35prqkd1mkmzriwlpvxcb34kmhc9dnr48gkm8hh089hifmx";
  }) { inherit (pkgs.stdenv.hostPlatform) system; };
  tl = tl-pinned.texlive;
  tex = tl.combine {
    inherit (tl)
      scheme-medium
      latexmk
      collection-latex
      collection-latexextra
      collection-latexrecommended
      collection-bibtexextra
      collection-luatex
      collection-langcjk
      collection-publishers
      collection-fontsrecommended
      collection-fontsextra
      ut-thesis
      ;
  };
in
{
  # home.username and home.homeDirectory are set per machine in flake.nix.

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "25.05"; # Please read the comment before changing.

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = with pkgs; [
    curl
    wget
    git
    gh
    zip
    unzip
    unar # also handles .rar without unfree unrar
    rsync
    tree
    dtach
    tmux
    fastfetch
    trash-cli

    # Build and dev tools: general
    act

    # Build and dev tools: C++
    ninja
    clang-tools
    gdb
    ccache
    cmake-format

    # Build and dev tools: python
    pipx
    uv
    ruff
    ty
    pyright
    black
    devpi-client

    # Linters, formatters, pre-commit
    prek
    yamllint
    yamlfmt
    shfmt
    shellcheck

    # Structured data
    jq
    yq # kislyuk's jq wrapper, not yq-go
    xmlstarlet

    # Editors
    tree-sitter
    nixfmt

    # Neovim LSPs, formatters and linters. nvim's own installer is only the
    # fallback for hosts without home-manager (Jetson, Termux).
    lua-language-server
    stylua
    vscode-langservers-extracted
    yaml-language-server
    bash-language-server
    typescript-language-server
    vue-language-server
    cmake-language-server
    texlab
    taplo
    markdownlint-cli
    prettier
    prettierd
    pgformatter
    typstyle
    hadolint

    # Shell QOL
    fd
    ripgrep
    bat
    fzf
    tldr
    zoxide

    # Fonts
    pkgs.zsh-powerlevel10k
    nerd-fonts.fira-code

    xclip
    direnv

    nodejs_22

    lazygit
    delta
    lazydocker

    tex
    typst
    tinymist

    # Docs and media
    pandoc
    doxygen
    imagemagick
    mediainfo
    img2pdf

    # Embedded. dfu-util relies on the apt udev rules for non-root access.
    dfu-util
    ubootTools
    patchelf
    minicom

    sshfs
    htop
    nmap
    socat
    traceroute # mtr stays on apt: it needs cap_net_raw
    kdePackages.okular
    pkgs.caligula

    awscli2
  ];

  # Plugins with native build steps come from nixpkgs. The config stays in the
  # ~/.config/nvim repo; sideloadInitLua keeps home-manager from writing init.lua.
  # lua/config/pack.lua skips the plugins named in vim.g.nix_plugins.
  programs.neovim = {
    enable = true;
    sideloadInitLua = true;
    withPython3 = false;
    withRuby = false;
    plugins = with pkgs.vimPlugins; [
      markdown-preview-nvim
      # Keep in step with `ensure_installed` in lua/plugins/ts.lua.
      (nvim-treesitter.withPlugins (
        p: with p; [
          c
          cpp
          cuda
          rust
          python
          lua
          vim
          vimdoc
          bash
          nix
          make
          cmake
          dockerfile
          latex
          markdown
          markdown_inline
          javascript
          typescript
          vue
          css
          html
          toml
          xml
          json
          yaml
          gitignore
          diff
          query
          regex
        ]
      ))
      nvim-treesitter-textobjects
      nvim-treesitter-context
      blink-cmp
      blink-compat
      luasnip
    ];
    initLua = ''
      vim.g.nix_plugins = { "markdown-preview.nvim", "nvim-treesitter", "nvim-treesitter-textobjects",
        "nvim-treesitter-context", "blink.cmp", "blink.compat", "LuaSnip" }
      vim.g.vue_ts_plugin = "${pkgs.vue-language-server}/lib/language-tools/packages/language-server"
    '';
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    initContent = ''
      source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme;
      if [ -e ~/.nix-profile/etc/profile.d/nix.sh ]; then
        . ~/.nix-profile/etc/profile.d/nix.sh
      fi

      source ~/.p10k.zsh

      source ${pkgs.fzf}/share/fzf/key-bindings.zsh
      source ${pkgs.fzf}/share/fzf/completion.zsh

      autoload edit-command-line;
      zle -N edit-command-line
      bindkey -M vicmd vv edit-command-line

      # The default vi-* widgets refuse to delete past the point where insert
      # mode was last entered (classic vi behaviour). Use the unrestricted
      # widgets instead, like vim's backspace=indent,eol,start.
      bindkey -M viins '^?' backward-delete-char
      bindkey -M viins '^H' backward-delete-char
      bindkey -M viins '^W' backward-kill-word
      bindkey -M viins '^U' backward-kill-line

      # Note: argcomplete's _python-argcomplete "global" completer is not
      # useful in zsh; see lines 141-146 of that file -- it early-returns
      # to _default unless $service == -default-, which never happens for a
      # direct command via _postpatcomps.
      # ros2/colcon completion, cached by home.activation.argcompleteCache.
      if [[ -r ${config.xdg.cacheHome}/zsh/argcomplete-ros2.zsh ]]; then
        source ${config.xdg.cacheHome}/zsh/argcomplete-ros2.zsh
      fi

    '';
    envExtra = ''
      # Bootstrap logic managed by you
      [ -f "$HOME/.nix-profile/etc/profile.d/nix.sh" ] && source "$HOME/.nix-profile/etc/profile.d/nix.sh"
      [ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"
    '';
    plugins = [
      {
        name = "zsh-vi-mode";
        src = pkgs.zsh-vi-mode;
      }
      {
        name = "omz-debian";
        src = pkgs.fetchgit {
          url = "https://github.com/ohmyzsh/ohmyzsh.git";
          rev = "18d0a63"; # commit hash
          sha256 = "sha256-cgGgWW6WNUIHKOEV7jfHQuClD2WRwSSFOQ76GG8ixrA=";
        };
        file = "plugins/debian/debian.plugin.zsh";
      }
    ];

  };

  programs.fzf = {
    enable = true;
  };

  # Cache argcomplete's zsh registration for ros2/colcon at switch time, since
  # eval-ing it on every shell startup is slow. Uses the system argcomplete, not
  # nixpkgs', so the script matches the version ros2/colcon import at runtime.
  home.activation.argcompleteCache = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    argcomplete_cache="${config.xdg.cacheHome}/zsh/argcomplete-ros2.zsh"
    argcomplete_bin=$(PATH="$PATH:/usr/local/bin:/usr/bin" command -v register-python-argcomplete || true)
    if [[ -n $argcomplete_bin ]]; then
      run mkdir -p "$(dirname "$argcomplete_cache")"
      run sh -c '"$1" --shell zsh ros2 colcon > "$2.tmp" && mv "$2.tmp" "$2"' _ "$argcomplete_bin" "$argcomplete_cache"
    else
      run rm -f "$argcomplete_cache"
    fi
  '';

  # Claude Code rewrites ~/.claude/settings.json itself (/config, /model), so it
  # stays a real, writable, machine-local file. Each switch deep-merges the
  # shared keys over it; shared keys win, machine-only keys (autoMode, hooks)
  # are kept. jq replaces arrays wholesale, so keep list-valued keys out of the
  # shared file. Invalid JSON in the local file fails the switch.
  home.activation.claudeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    claude_settings="${config.home.homeDirectory}/.claude/settings.json"
    claude_shared="${./dotfiles/claude/settings.shared.json}"
    run mkdir -p "$(dirname "$claude_settings")"
    if [[ -e $claude_settings ]]; then
      claude_merged=$(${pkgs.jq}/bin/jq -s '.[0] * .[1]' "$claude_settings" "$claude_shared")
    else
      claude_merged=$(${pkgs.jq}/bin/jq . "$claude_shared")
    fi
    if [[ ! -v DRY_RUN ]]; then
      printf '%s\n' "$claude_merged" > "$claude_settings.hm-tmp"
      mv "$claude_settings.hm-tmp" "$claude_settings"
    fi
    # The shared CLAUDE.md imports this machine-local file; make sure it exists.
    claude_local_md="${config.home.homeDirectory}/.claude/CLAUDE.local.md"
    if [[ ! -e $claude_local_md ]]; then
      run touch "$claude_local_md"
    fi
  '';

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = { };
      # Desktop, reached over ZeroTier network ebe7fbd445bb524b.
      "Z690" = {
        HostName = "172.25.98.189";
        Port = 1115;
        User = "hs293go";
      };
      "nix" = {
        HostName = "172.25.157.5";
        User = "hs293go";
      };
      "tux" = {
        HostName = "172.25.140.156";
        User = "hs293go";
      };
      "work" = {
        HostName = "172.25.5.70";
        User = "hei-shing-helson-go";
      };
    };
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.direnv = {
    enable = true;
    enableZshIntegration = true; # or enableBashIntegration / enableFishIntegration
    silent = true;
    # `use ros` in a workspace's .envrc. Runs in direnv's bash, so it can only
    # export variables; ros2/colcon completion is registered in zsh initContent.
    stdlib = ''
      use_ros() {
        local ros_setup_scripts=(/opt/ros/*/setup.bash)
        if (( ''${#ros_setup_scripts[@]} == 1 )); then
          source "''${ros_setup_scripts[0]}"
        fi
        # Reload after the first colcon build creates the overlay.
        watch_file install/setup.bash
        if [[ -f install/setup.bash ]]; then
          source install/setup.bash
        fi
      }
    '';
  };

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    ".p10k.zsh".source = ./dotfiles/p10k.zsh;
    ".prettierrc".source = ./dotfiles/prettierrc;
    ".gitignore".source = ./dotfiles/gitignore;
    ".gitconfig".source = ./dotfiles/gitconfig;
    ".vimrc".source = ./dotfiles/vimrc;
    ".config/kitty/kitty.conf".source = ./dotfiles/kitty.conf;
    ".ipython/profile_default/ipython_config.py".source =
      ./dotfiles/ipython/profile_default/ipython_config.py;
    ".config/lazygit/config.yml".source = ./dotfiles/lazygit_config.yml;
    ".config/just/justfile".source = ./dotfiles/justfile;
    ".config/distrobox/ros-humble.ini".source = ./dotfiles/distrobox/ros-humble.ini;
    ".config/distrobox/ros-humble-setup.sh".source = ./dotfiles/distrobox/ros-humble-setup.sh;
    ".claude/CLAUDE.md".source = ./dotfiles/claude/CLAUDE.md;
    ".claude/keybindings.json".source = ./dotfiles/claude/keybindings.json;
    ".claude/statusline-command.sh".source = ./dotfiles/claude/statusline-command.sh;
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/hs293go/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    EDITOR = "nvim";
    PATH = "$HOME/.local/bin:/usr/local/cuda/bin:$PATH";
    LD_LIBRARY_PATH = "/usr/local/cuda/lib64:$LD_LIBRARY_PATH";
  };

  home.shellAliases = {
    so = "source";
    sc = "exec $SHELL";
    cls = "clear";
    ll = "ls -l";
    la = "ls -la";
    l = "ls -CF";
    md = "mkdir -p";
    da = "mkdir -p .dtach && dtach -A .dtach/local.sock $SHELL";
    hm = "home-manager";
    hmb = "home-manager build";
    hms = "home-manager switch";
    fdh = "fd --search-path ${config.home.homeDirectory}";
    fddoc = "fd --search-path ${config.home.homeDirectory}/Documents";
    fddl = "fd --search-path ${config.home.homeDirectory}/Downloads";
    fdf = "fd -t f";
    fdd = "fd -t d";
    fdr = "fd -uI --follow";
    ffd = "fd -F";
    xc = "xclip -selection clipboard";
    ga = "git add";
    gaa = "git add --all";
    gap = "git apply";
    gapa = "git add --patch";
    gapt = "git apply --3way";
    gau = "git add --update";
    gav = "git add --verbose";
    gb = "git branch";
    gbD = "git branch --delete --force";
    gba = "git branch --all";
    gbd = "git branch --delete";
    gbl = "git blame -w";
    gbm = "git branch --move";
    gbnm = "git branch --no-merged";
    gbr = "git branch --remote";
    gbs = "git bisect";
    gbsb = "git bisect bad";
    gbsg = "git bisect good";
    gbsn = "git bisect new";
    gbso = "git bisect old";
    gbsr = "git bisect reset";
    gbss = "git bisect start";
    gc = "git commit --verbose";
    gcm = "git checkout main";
    gcd = "git checkout develop";
    "gc!" = "git commit --verbose --amend";
    "gcn!" = "git commit --verbose --no-edit --amend";
    gcB = "git checkout -B";
    gca = "git commit --verbose --all";
    gcam = "git commit --all --message";
    gcb = "git checkout -b";
    gcf = "git config --list";
    gcfu = "git commit --fixup";
    Gas = "gh auth status";
    Gasw = "gh auth switch";
    Gcl = "gh repo clone";
    gcl = "git clone --recurse-submodules";
    gcn = "git commit --verbose --no-edit";
    gco = "git checkout";
    gcor = "git checkout --recurse-submodules";
    gcp = "git cherry-pick";
    gcpa = "git cherry-pick --abort";
    gcpc = "git cherry-pick --continue";
    gcs = "git commit --gpg-sign";
    gd = "git diff";
    gdca = "git diff --cached";
    gdcw = "git diff --cached --word-diff";
    gds = "git diff --staged";
    gdt = "git diff-tree --no-commit-id --name-only -r";
    gdw = "git diff --color-words";
    gf = "git fetch";
    gfo = "git fetch origin";
    ghh = "git help";
    gl = "git pull";
    glg = "git log --stat";
    glgp = "git log --stat --patch";
    glo = "git log --oneline --decorate";
    gm = "git merge";
    gma = "git merge --abort";
    gmc = "git merge --continue";
    gmff = "git merge --ff-only";
    gms = "git merge --squash";
    gp = "git push";
    gpd = "git push --dry-run";
    gpf = "git push --force-with-lease --force-if-includes";
    "gpf!" = "git push --force";
    gpod = "git push origin --delete";
    gpr = "git pull --rebase";
    gpra = "git pull --rebase --autostash";
    gprv = "git pull --rebase -v";
    gpu = "git push upstream";
    gpv = "git push --verbose";
    gr = "git remote";
    grgu = "git remote get-url";
    grsu = "git remote set-url";
    gra = "git remote add";
    grb = "git rebase";
    grba = "git rebase --abort";
    grbc = "git rebase --continue";
    grbi = "git rebase --interactive";
    grbo = "git rebase --onto";
    grbs = "git rebase --skip";
    grev = "git revert";
    grf = "git reflog";
    grh = "git reset";
    grhh = "git reset --hard";
    grhk = "git reset --keep";
    grhs = "git reset --soft";
    grm = "git rm";
    grmc = "git rm --cached";
    grmv = "git remote rename";
    grrm = "git remote remove";
    grs = "git restore";
    grss = "git restore --source";
    grst = "git restore --staged";
    gru = "git reset --";
    grup = "git remote update";
    grv = "git remote --verbose";
    gsb = "git status --short --branch";
    gsh = "git show";
    gsi = "git submodule init";
    gss = "git status --short";
    gst = "git status";
    gsta = "git stash push";
    gstc = "git stash clear";
    gstd = "git stash drop";
    gstl = "git stash list";
    gstp = "git stash pop";
    gsts = "git stash show --patch";
    gsu = "git submodule update";
    gsw = "git switch";
    gswc = "git switch --create";
    gta = "git tag --annotate";
    gts = "git tag --sign";
    gwt = "git worktree";
    gwta = "git worktree add";
    # Listing, logs, and removal live in lazydocker.
    lzd = "lazydocker";
    dps = "docker ps";
    dpa = "docker ps -a";
    dexec = "docker exec -it";
    dcu = "docker compose up";
    dcud = "docker compose up -d";
    dcd = "docker compose down";
    rcp = "rsync -avzhP --exclude=.git --exclude=build";
    icat = "kitten icat"; # display images inline
    icc = "kitten icat --clear"; # clear displayed images

    # Clipboard (works over SSH via kitty protocol)
    clip = "kitten clipboard"; # pipe stdin to clipboard
    paste = "kitten clipboard --get-clipboard";
    # Diff (syntax-highlighted, side-by-side)
    kdiff = "kitten diff";
    d = "kitten diff";

    s = "kitten ssh";

    # Hints (grab paths/URLs/hashes from screen)
    hint = "kitten hints";

    # Themes
    theme = "kitten themes"; # interactive theme picker

    # Unicode / emoji input
    uni = "kitten unicode_input";

    # Transfer files over the terminal (no SSH config needed)
    kt = "kitten transfer";

    # Show key/escape codes for debugging
    keys = "kitten show_key";

    # Notify when a long command finishes (kitty 0.36+)
    notify = "kitten notify";
  };

  # Same setting gnome-tweaks writes for "Swap Esc and Caps Lock".
  dconf.settings."org/gnome/desktop/input-sources" = {
    xkb-options = [ "caps:swapescape" ];
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
