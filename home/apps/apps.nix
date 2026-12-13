{ ... }:

{
  home.file.".local/bin/wallpaper-crop" = {
    source = ./wallpaper-crop/wallpaper-crop.py;
    executable = true;
  };
  home.file.".local/share/applications/wallpaper-crop.desktop".source =
    ./wallpaper-crop/wallpaper-crop.desktop;
}
