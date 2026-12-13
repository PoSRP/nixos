{ pkgs, username, ... }:

{
  xdg.configFile."Thunar/uca.xml".text = ''
    <?xml version="1.0" encoding="UTF-8"?>
    <actions>
    <action>
        <icon>image-crop</icon>
        <name>Crop Wallpaper</name>
        <submenu></submenu>
        <unique-id>1700000000000000-1</unique-id>
        <command>wallpaper-crop %f</command>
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

  home.packages = [ pkgs.xfconf ];

  systemd.user.services.xfconfd = {
    Unit = {
      Description = "Xfconf settings daemon";
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.xfconf}/lib/xfce4/xfconf/xfconfd";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };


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

  home.file.".local/share/thunar/raw-thumbnailer.sh" = { source = ./thunar/raw-thumbnailer.sh; executable = true; };

  xdg.dataFile."thumbnailers/raw.thumbnailer".text = ''
    [Thumbnailer Entry]
    TryExec=${pkgs.exiv2}/bin/exiv2
    Exec=/home/${username}/.local/share/thunar/raw-thumbnailer.sh %i %o
    MimeType=image/x-canon-cr2;image/x-canon-cr3;image/x-canon-crw;image/x-sony-arw;image/x-nikon-nef;image/x-adobe-dng;image/x-olympus-orf;image/x-panasonic-rw2;image/x-fuji-raf;
  '';
}
