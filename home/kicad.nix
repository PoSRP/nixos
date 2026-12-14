{ pkgs, lib, ... }:
{
  home.file.".local/bin/kicad" = {
    text = ''
      #!/bin/sh
      exec env GDK_BACKEND=x11 ${pkgs.kicad}/bin/kicad "$@"
    '';
    executable = true;
  };

  home.activation.kicadConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    config_dir="$HOME/.config/kicad/10.0"
    kicad_libs="$HOME/workspace/kicad-libs"
    mkdir -p "$config_dir"

    kicad_json="$config_dir/kicad.json"
    if [ ! -f "$kicad_json" ]; then
      printf '%s\n' '{"meta":{"version":1},"pcm":{"repositories":[{"name":"KiCad official repository","url":"https://repository.kicad.org/repository.json"}]}}' \
        > "$kicad_json"
    elif [ "$(${pkgs.jq}/bin/jq '.pcm.repositories // [] | length' "$kicad_json")" = "0" ]; then
      ${pkgs.jq}/bin/jq '.pcm.repositories = [{"name":"KiCad official repository","url":"https://repository.kicad.org/repository.json"}]' \
        "$kicad_json" > "$kicad_json.tmp" && mv "$kicad_json.tmp" "$kicad_json"
    fi

    common_json="$config_dir/kicad_common.json"
    if [ ! -f "$common_json" ]; then
      printf '%s\n' '{"api":{"enable_server":true}}' > "$common_json"
    elif [ "$(${pkgs.jq}/bin/jq '.api.enable_server' "$common_json")" = "false" ]; then
      ${pkgs.jq}/bin/jq '.api.enable_server = true' "$common_json" > "$common_json.tmp" \
        && mv "$common_json.tmp" "$common_json"
    fi

    sym_table="$config_dir/sym-lib-table"
    if [ ! -f "$sym_table" ]; then
      ${pkgs.gnused}/bin/sed "s|@KICAD_LIBS@|$kicad_libs|g" \
        ${./kicad/sym-lib-table.template} > "$sym_table"
    elif ! grep -q "posrp" "$sym_table"; then
      ${pkgs.gnused}/bin/sed -i \
        "s|^)$|\t(lib (name \"posrp\") (type \"KiCad\") (uri \"$kicad_libs/symbols/posrp.kicad_sym\") (options \"\") (descr \"\"))\n)|" \
        "$sym_table"
    fi

    fp_table="$config_dir/fp-lib-table"
    if [ ! -f "$fp_table" ]; then
      ${pkgs.gnused}/bin/sed "s|@KICAD_LIBS@|$kicad_libs|g" \
        ${./kicad/fp-lib-table.template} > "$fp_table"
    elif ! grep -q "posrp" "$fp_table"; then
      ${pkgs.gnused}/bin/sed -i \
        "s|^)$|\t(lib (name \"posrp\") (type \"KiCad\") (uri \"$kicad_libs/footprints/posrp.pretty\") (options \"\") (descr \"\"))\n)|" \
        "$fp_table"
    fi
  '';
}
