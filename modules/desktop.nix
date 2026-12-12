{ config, pkgs, lib, username, ... }:

{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [ "ventoy-1.1.18" ];

  programs.steam.enable = true;

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      # Qt6 runtime deps for pip-installed PyQt6 in venvs
      libGL
      libxkbcommon
      fontconfig
      freetype
      dbus
      glib
      wayland
      libx11
      libxcb
      libxcb-util
      libxcb-cursor
      libxcb-image
      libxcb-keysyms
      libxcb-render-util
      libxcb-wm
    ];
  };

  services.flatpak.enable = true;
  services.flatpak.packages = [
    "com.usebottles.bottles"
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.networkmanager.enable = true;

  virtualisation.docker.enable = true;
  virtualisation.docker.package = pkgs.docker_29;
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  networking.networkmanager.dns = "systemd-resolved";

  virtualisation.spiceUSBRedirection.enable = true;

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = "192.168.1.207";
      Domains = "~homelab.local";
      FallbackDNS = "1.1.1.1 1.0.0.1";
    };
  };

  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  time.timeZone = "Europe/Copenhagen";

  i18n.defaultLocale = "en_US.UTF-8";

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = with pkgs; [ fcitx5-mozc ];
    fcitx5.waylandFrontend = true;
  };

  services.xserver.enable = true;

  services.displayManager.autoLogin = {
    enable = true;
    user = username;
  };

  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    theme = "where_is_my_sddm_theme";
    extraPackages = [ pkgs.kdePackages.qt5compat ];
  };

  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };

  programs.hyprlock.enable = true;

  security.polkit.enable = true;

  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-curses;
  };

  programs.ssh.startAgent = true;

  services.udev.packages = [ pkgs.stlink ];

  services.vnstat.enable = true;

  services.fwupd.enable = true;

  services.printing.enable = true;
  services.printing.drivers = with pkgs; [ epson-escpr gutenprint ];
  services.printing.cups-pdf.enable = true;
  services.printing.cups-pdf.instances.pdf.settings.Out = "\${HOME}/cups-pdf";
  hardware.printers.ensureDefaultPrinter = "pdf";

  xdg.portal.enable = true;
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-hyprland pkgs.xdg-desktop-portal-gtk ];
  xdg.portal.config.hyprland.default = [ "hyprland" "gtk" ];

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  users.groups.${username} = { gid = 1000; };

  users.users.${username} = {
    uid = 1000;
    isNormalUser = true;
    group = username;
    extraGroups = [ "wheel" "networkmanager" "users" "docker" "libvirtd" "dialout" ];
    initialPassword = "default";
    shell = pkgs.zsh;
  };

  programs.zsh.enable = true;

  environment.shellAliases = {
    sxiv = "nsxiv";
  };

  environment.systemPackages = with pkgs; [
    anki
    audacity
    baobab
    blueman
    bmon
    brightnessctl
    boost188
    btop
    curl
    darktable
    exiv2
    discord
    docker-compose
    drawio
    dropbox
    ffmpeg
    file
    freecad
    gcc15
    gh
    gimp
    gphoto2
    git
    gsimplecal
    git-crypt
    hardinfo2
    htop
    hyprpaper
    hyprshot
    inetutils
    component-inventory-ui
    jellyfin-media-player
    jlcone
    jq
    jre
    kdePackages.ark
    kdePackages.breeze
    kdePackages.kdialog
    kdePackages.plasma-integration
    thunar
    thunar-archive-plugin
    thunar-volman
    tumbler
    keepassxc
    kicad
    kid3
    kitty
    krita
    libreoffice
    lm_sensors
    mako
    atril
    meld
    micro
    mpv
    fastfetch
    nicotine-plus
    nsxiv
    orca-slicer
    pavucontrol
    pulseaudio
    pinta
    playerctl
    qalculate-gtk
    bemenu
    libnotify
    rofi
    rpi-imager
    shellcheck
    smartmontools
    spotify
    stm32cubemx
    sublime-merge
    system-config-printer
    (texliveSmall.withPackages (ps: with ps; [
      enumitem
      lipsum
      fontawesome5
      fontaxes
      libertinus
      libertinus-fonts
      libertinus-type1
    ]))
    texstudio
    thunderbird
    transmission_4-gtk
    usbutils
    unzip
    zip
    ventoy-full
    nfs-utils
    rsync
    gnupg
    waybar
    wget
    wl-clipboard
    where-is-my-sddm-theme
    tree
    (python3.withPackages (ps: with ps; [
      tkinter
      pyside6
      scipy
      shapely
    ]))
    clang-tools
    cmake
    gnumake
    ninja
    pre-commit
    claude-code
    minicom
    bmaptool
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only
    font-awesome
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    google-fonts
  ];

  programs.dconf.enable = true;

  services.gvfs.enable = true;
  services.udisks2.enable = true;

  # gvfs 1.62.0 removed the separate gvfs-fuse.service and internalises the
  # FUSE spawn inside gvfsd, but that internal path creates both ~/.gvfs
  # (legacy) and $XDG_RUNTIME_DIR/gvfs, with the legacy mount dying immediately
  # and leaving a broken FUSE entry that Thunar errors on.
  # Recreate the pre-1.62.0 behaviour: tell gvfsd not to manage FUSE itself,
  # and run gvfsd-fuse as an explicit service with only the XDG path.
  systemd.user.units."gvfs-daemon.service".text = ''
    [Service]
    ExecStart=
    ExecStart=${pkgs.gvfs}/libexec/gvfsd --no-fuse
  '';

  systemd.user.services.gvfs-fuse = {
    description = "Virtual filesystem service - FUSE daemon";
    unitConfig = {
      Requisite = "gvfs-daemon.service";
      After = "gvfs-daemon.service";
      PartOf = "gvfs-daemon.service";
    };
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.gvfs}/libexec/gvfsd-fuse %t/gvfs -f";
      Slice = "session.slice";
    };
    wantedBy = [ "graphical-session.target" ];
  };
}
