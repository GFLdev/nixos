# Home Manager for gfl. Dotfiles stay in their repos under ~/Repos and are linked
# out of the store, so editing them takes effect without a rebuild.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  repos = "${config.home.homeDirectory}/Repos";
  link = path: config.lib.file.mkOutOfStoreSymlink "${repos}/${path}";
  hypr = name: inputs.${name}.packages.${system}.default;

  monoIcons = pkgs.runCommand "mono-icons" { } ''
    mkdir -p $out/share/icons
    cp -r --no-preserve=mode ${inputs.mono-icons}/MonoIcons $out/share/icons/
    ${pkgs.gtk3}/bin/gtk-update-icon-cache -q -f -t $out/share/icons/MonoIcons
  '';

  # Runs the live ~/Repos/hypr/astal/bar.py with python and the Astal typelibs it imports
  astalBar = pkgs.stdenv.mkDerivation {
    name = "astal-bar";
    dontUnpack = true;
    nativeBuildInputs = with pkgs; [
      wrapGAppsHook3
      gobject-introspection
      makeWrapper
    ];
    buildInputs = with inputs.astal.packages.${system}; [
      astal3
      hyprland
      mpris
    ];
    installPhase = ''
      makeWrapper ${
        pkgs.python3.withPackages (p: [
          p.pygobject3
          p.pycairo
        ])
      }/bin/python3 $out/bin/astal-bar --add-flags ${repos}/hypr/astal/bar.py
    '';
  };

  # Toolchains are per project (direnv); nvim alone gets a C compiler and make for
  # treesitter parsers and telescope-fzf-native, and node for mcp-hub (mcphub.nvim)
  neovim = pkgs.symlinkJoin {
    name = "neovim";
    paths = [ pkgs.neovim ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/nvim --suffix PATH : ${
        lib.makeBinPath (
          with pkgs;
          [
            gcc
            gnumake
            nodejs
          ]
        )
      }
    '';
  };
in
{
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    # Desktop
    (hypr "hyprlauncher")
    (hypr "hyprlock")
    kitty
    grim
    slurp
    wl-clipboard
    jq # scripts/screenshot
    brightnessctl
    playerctl
    hyprpwcenter
    bluetui
    firefox
    (chromium.override { enableWideVine = true; })
    thunderbird
    zathura

    # Media
    pipewire.jack # pw-jack, e.g. `pw-jack mixxx` for JACK
    mixxx
    (reaper.override { jackLibrary = pipewire.jack; }) # default libjack2 wants a jackd server
    dexed # plugins reach REAPER through ~/.vst3 and ~/.clap below
    vital
    surge-XT
    chow-tape-model
    # Windows plugins: `wine <installer>.exe`, then `yabridgectl add <VST3 dir>; yabridgectl sync`
    yabridge
    yabridgectl
    wineWow64Packages.yabridge # the Wine yabridge is built against
    ncspot
    spotifyd
    spotify-player

    # Shell
    neovim
    vim
    tmux
    starship
    keychain
    gnupg
    fzf
    ripgrep
    fd
    tree
    nnn
    btop
    _7zz
    unrar
    unzip
    aria2
    graphviz
    xdg-user-dirs
    claude-code
    gh
    uv
    jetbrains-toolbox
    insomnia
    virt-manager # libvirtd in modules/common.nix
    nodejs # Claude Code plugin hooks (ponytail)

    # Ops
    ansible
    k9s
    kubectl
    terraform
    vault

    # LSPs, formatters and linters for nvim (lsp.lua, conform.lua, linter.lua)
    vscode-langservers-extracted # html, cssls, jsonls
    tailwindcss-language-server
    pyright
    bash-language-server
    cmake-language-server
    dockerfile-language-server
    docker-compose-language-service
    gopls
    typescript-language-server
    vue-language-server
    asm-lsp
    ruby-lsp
    groovy-language-server
    lua-language-server
    clang-tools # clangd
    texlab
    markdown-oxide
    harper
    terraform-ls
    haskell-language-server
    buf
    gleam
    sonarlint-ls
    prettier
    isort
    black
    pylint
    mypy
    eslint_d
    rubocop
    ansible-lint
    npm-groovy-lint
    stylua
    ocamlPackages.ocamlformat
    shellcheck
    sqlfluff
  ];

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Gabriel Franco Lourenço";
        email = "gabriel.franco@gfldev.com";
      };
      init.defaultBranch = "main";
      core.autocrlf = "input";
      url."git@github.com:".insteadOf = "https://github.com/";
    };
  };

  # virt-manager talks to the system libvirtd, where the VMs and the default NAT network live
  dconf.settings."org/virt-manager/virt-manager/connections" = {
    autoconnect = [ "qemu:///system" ];
    uris = [ "qemu:///system" ];
  };

  # Hooked in ~/.zshrc; projects use `use flake` in .envrc
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  xdg.configFile = {
    hypr.source = link "hypr";
    nvim.source = link "nvim";
    kitty.source = link "kitty";
    "uwsm/env".source = link "hypr/uwsm/env";
    # Single files, so apps writing their state next to them don't write into the repo
    "starship.toml".source = link "shell/config/starship.toml";
    "btop/themes".source = link "shell/config/btop/themes";
    "dunst/dunstrc".source = link "shell/config/dunst/dunstrc";
    "mpd/mpd.conf".source = link "shell/config/mpd/mpd.conf";
    "ncmpcpp/config".source = link "shell/config/ncmpcpp/config";
  };

  home.file = {
    ".zshrc".source = link "shell/zshrc";
    ".tmux.conf".source = link "shell/tmux.conf";
    ".local/bin/screenshot".source = link "scripts/screenshot";
    # REAPER's default plugin paths; the profile merges every package's lib/vst3 and lib/clap.
    # Linked per file so the dirs stay writable for yabridgectl's ~/.vst3/yabridge
    ".vst3" = {
      source = "${config.home.path}/lib/vst3";
      recursive = true;
    };
    ".clap" = {
      source = "${config.home.path}/lib/clap";
      recursive = true;
    };
    # npm -g (mcp-hub) installs into ~/.local, which zshrc puts on PATH
    ".npmrc".text = "prefix=${config.home.homeDirectory}/.local\n";
  };

  xdg.dataFile = {
    # App icons MonoIcons lacks, in the user hicolor theme every icon theme falls back to
    "icons/hicolor/index.theme".source = "${pkgs.hicolor-icon-theme}/share/icons/hicolor/index.theme";
    "icons/hicolor/scalable/apps".source = link "hypr/icons/hicolor/scalable/apps";
    # Fixed path to the Vue TypeScript plugin for ts_ls (nvim lsp.lua)
    "nvim/nix/vue-language-server".source =
      "${pkgs.vue-language-server}/lib/language-tools/packages/language-server";
  };

  # MonoIcons icons and white cursor, dark Adwaita. The session env (XCURSOR_*,
  # QT_QPA_PLATFORMTHEME) is in ~/Repos/hypr/uwsm/env
  home.pointerCursor = {
    enable = true;
    name = "MonoIcons";
    package = monoIcons;
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };
  gtk = {
    enable = true;
    colorScheme = "dark";
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    iconTheme = {
      name = "MonoIcons";
      package = monoIcons;
    };
  };

  # Started by UWSM with the session, in place of hyprland.lua's old autostart
  systemd.user.services =
    lib.mapAttrs
      (_: exec: {
        Unit = {
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = exec;
          Restart = "on-failure";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      })
      {
        hyprpaper = "${hypr "hyprpaper"}/bin/hyprpaper";
        hypridle = "${hypr "hypridle"}/bin/hypridle";
        hyprpolkitagent = "${hypr "hyprpolkitagent"}/libexec/hyprpolkitagent";
        hyprlauncher = "${hypr "hyprlauncher"}/bin/hyprlauncher -d";
        dunst = "${pkgs.dunst}/bin/dunst";
        astal-bar = "${astalBar}/bin/astal-bar";
      };
}
