{ config, ... }:

{
  home.sessionPath = [ "${config.home.homeDirectory}/.local/bin" ];

  programs.zsh.envExtra = ''
    export PATH="$HOME/.local/bin:$PATH"
  '';

  programs.zsh.initContent = ''
    compdef '_arguments "1:project dir:_files -/"' kicad_generate_exports
  '';

  home.file.".local/bin/kicad_generate_exports" = {
    source = ./kicad_generate_exports;
    executable = true;
  };
}
