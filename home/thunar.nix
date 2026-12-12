{ pkgs, username, ... }:

let
  rawThumbnailer = pkgs.writeShellApplication {
    name = "raw-thumbnailer";
    runtimeInputs = with pkgs; [ exiv2 coreutils ];
    text = ''
      in="$1"
      out="$2"
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT
      base=$(basename "$in")
      ln -sf "$in" "$tmp/$base"
      ( cd "$tmp" && exiv2 -ep "$base" ) >/dev/null 2>&1 || exit 1
      largest=""
      largest_size=0
      for pv in "$tmp"/*-preview*.jpg; do
        [ -f "$pv" ] || continue
        s=$(stat -c%s "$pv")
        if [ "$s" -gt "$largest_size" ]; then
          largest_size=$s
          largest=$pv
        fi
      done
      [ -n "$largest" ] || exit 1
      cp "$largest" "$out"
    '';
  };
in
{
  xdg.configFile."Thunar/uca.xml".text = ''
    <?xml version="1.0" encoding="UTF-8"?>
    <actions>
    <action>
        <icon>image-crop</icon>
        <name>Crop Wallpaper</name>
        <submenu></submenu>
        <unique-id>1700000000000000-1</unique-id>
        <command>bash -c 'python3 "''${HOME}/.config/hypr/wallpaper-crop.py" %f'</command>
        <description></description>
        <range></range>
        <patterns>*.jpg;*.jpeg;*.png</patterns>
        <startup-notify>false</startup-notify>
        <image-files/>
    </action>
    <action>
        <icon>archive-extract</icon>
        <name>Extract Here</name>
        <submenu></submenu>
        <unique-id>1700000000000000-2</unique-id>
        <command>bash -c '"''${HOME}/.local/share/thunar/extract-here.sh" %f'</command>
        <description></description>
        <range></range>
        <patterns>*.zip;*.tar;*.tar.gz;*.tar.bz2;*.tar.xz;*.tar.zst;*.tgz;*.tbz2;*.7z;*.rar</patterns>
        <startup-notify>false</startup-notify>
        <other-files/>
    </action>
    <action>
        <icon>archive-insert</icon>
        <name>Create tar.gz Archive</name>
        <submenu></submenu>
        <unique-id>1700000000000000-3</unique-id>
        <command>bash -c '"''${HOME}/.local/share/thunar/create-tgz.sh" %F'</command>
        <description></description>
        <range></range>
        <patterns>*</patterns>
        <startup-notify>false</startup-notify>
        <other-files/>
        <directories/>
    </action>
    <action>
        <icon>archive-insert</icon>
        <name>Create zip Archive</name>
        <submenu></submenu>
        <unique-id>1700000000000000-4</unique-id>
        <command>bash -c '"''${HOME}/.local/share/thunar/create-zip.sh" %F'</command>
        <description></description>
        <range></range>
        <patterns>*</patterns>
        <startup-notify>false</startup-notify>
        <other-files/>
        <directories/>
    </action>
    </actions>
  '';

  xdg.configFile."Thunar/thunarrc".text = ''
    [Configuration]
    DefaultView=ThunarDetailsView
  '';

  xdg.configFile."gtk-3.0/bookmarks".text = ''
    file:///home/${username}/Downloads Downloads
    file:///home/${username}/Documents Documents
    file:///home/${username}/Pictures Pictures
    file:///home/${username}/workspace Workspace
    file:///mnt/files Files
    file:///mnt/music Music
    file:///mnt/images Images
    file:///mnt/videos Videos
  '';

  home.file.".local/share/thunar/extract-here.sh" = { source = ./thunar/extract-here.sh; executable = true; };
  home.file.".local/share/thunar/create-tgz.sh" = { source = ./thunar/create-tgz.sh; executable = true; };
  home.file.".local/share/thunar/create-zip.sh" = { source = ./thunar/create-zip.sh; executable = true; };

  xdg.dataFile."thumbnailers/raw.thumbnailer".text = ''
    [Thumbnailer Entry]
    TryExec=${pkgs.exiv2}/bin/exiv2
    Exec=${rawThumbnailer}/bin/raw-thumbnailer %i %o
    MimeType=image/x-canon-cr2;image/x-canon-cr3;image/x-canon-crw;image/x-sony-arw;image/x-nikon-nef;image/x-adobe-dng;image/x-olympus-orf;image/x-panasonic-rw2;image/x-fuji-raf;
  '';
}
