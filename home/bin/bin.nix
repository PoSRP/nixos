{ config, ... }:

{
  home.sessionPath = [ "${config.home.homeDirectory}/.local/bin" ];

  programs.zsh.envExtra = ''
    export PATH="$HOME/.local/bin:$PATH"
  '';

  home.file.".local/bin/kicad_generate_exports" = {
    source = ./generate_kicad_exports;
    executable = true;
  };
}
