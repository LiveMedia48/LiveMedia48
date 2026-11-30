#!/usr/bin/env bash
set -euo pipefail
font_file="${1:?Font file path required}"
render_figlet() {
  local phrase="$1"
  awk -v text="$phrase" '
    FNR == 1 { split($0,h," "); height=h[2]+0; comments=h[6]+0; code=32; next }
    FNR <= comments+1 { next }
    {
      line=$0; sub(/\r$/, "", line)
      if (line ~ /@@$/) sub(/@@$/, "", line); else sub(/@$/, "", line)
      gsub(/\$/, " ", line)
      row++; glyph[code,row]=line
      if (row==height) { code++; row=0; if (code>126) exit }
    }
    END {
      alphabet = " !\"#$%&\047()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
      for (r=1;r<=height;r++) {
        out=""
        for (i=1;i<=length(text);i++) {
          ch=substr(text,i,1); n=index(alphabet,ch)+31
          if (n>=32 && n<=126) out=out glyph[n,r] " "
        }
        sub(/[[:space:]]+$/, "", out); print out
      }
    }
  ' "$font_file"
}
printf '\n\033[1;32m'; render_figlet "Live Media"
printf '\033[0;91m'; render_figlet "Entertainment"
printf '\033[0;90m'
printf '%s\n' 'DEVELOPMENT • AUTOMATION • OPEN SOURCE • AI INNOVATION • DIGITAL SOLUTIONS'
printf '\033[0m\n'
