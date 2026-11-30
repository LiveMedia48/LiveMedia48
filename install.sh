#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$HOME/.local/share/livemedia48-clone-banner"
ZSHRC="$HOME/.zshrc"
if [[ ! -f "$ROOT_DIR/fonts/standard.flf" || ! -f "$ROOT_DIR/scripts/render-banner.sh" ]]; then
  echo "Required banner files are missing from this repository." >&2; exit 1
fi
mkdir -p "$DATA_DIR" "$(dirname "$ZSHRC")"
install -m 644 "$ROOT_DIR/fonts/standard.flf" "$DATA_DIR/standard.flf"
install -m 755 "$ROOT_DIR/scripts/render-banner.sh" "$DATA_DIR/render-banner.sh"
touch "$ZSHRC"
START_MARKER="# >>> LiveMedia48 clone banner >>>"
END_MARKER="# <<< LiveMedia48 clone banner <<<"
TEMP_FILE="$(mktemp)"
if grep -Fq "$START_MARKER" "$ZSHRC"; then
  awk -v start="$START_MARKER" -v finish="$END_MARKER" '
    $0==start {skip=1;next} $0==finish {skip=0;next} !skip {print}
  ' "$ZSHRC" > "$TEMP_FILE"
  cat "$TEMP_FILE" > "$ZSHRC"
fi
rm -f "$TEMP_FILE"
cat >> "$ZSHRC" <<'ZSH_CONFIG'
# >>> LiveMedia48 clone banner >>>
LIVE_MEDIA48_BANNER_HOME="$HOME/.local/share/livemedia48-clone-banner"
LIVE_MEDIA48_REAL_GIT="$(whence -p git 2>/dev/null)"
if [[ -n "$LIVE_MEDIA48_REAL_GIT" ]]; then
  git() {
    if [[ "${1-}" == "clone" ]]; then
      local arg
      for arg in "${@:2}"; do
        case "$arg" in
          https://github.com/LiveMedia48/*|http://github.com/LiveMedia48/*|git@github.com:LiveMedia48/*|ssh://git@github.com:LiveMedia48/*)
            "$LIVE_MEDIA48_BANNER_HOME/render-banner.sh" "$LIVE_MEDIA48_BANNER_HOME/standard.flf"
            break ;;
        esac
      done
    fi
    "$LIVE_MEDIA48_REAL_GIT" "$@"
  }
fi
# <<< LiveMedia48 clone banner <<<
ZSH_CONFIG
echo "LiveMedia48 clone banner installed."
echo "Run: source ~/.zshrc"
