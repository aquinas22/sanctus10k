#!/usr/bin/env bash
set -euo pipefail

PROGRAM=${0##*/}
DRY_RUN=0
COPY_P10K=1
ZDOTDIR_VALUE=${ZDOTDIR:-$HOME}
ZSHRC=$ZDOTDIR_VALUE/.zshrc
P10K_CONFIG=$ZDOTDIR_VALUE/.p10k.zsh
S10K_CONFIG=$ZDOTDIR_VALUE/.sanctus10k.zsh
INSTALL_DIR=$(cd -- "$(dirname -- "$0")" && pwd -P)

usage() {
  cat <<EOF
Usage: $PROGRAM [options]

Install Sanctus10k alongside an existing Powerlevel10k setup.

Options:
  --dry-run          Show what would change without writing anything.
  --fresh-config     Do not copy .p10k.zsh to .sanctus10k.zsh.
  --zdotdir DIR      Use DIR instead of ZDOTDIR or HOME for Zsh files.
  -h, --help         Show this help.
EOF
}

while (($#)); do
  case $1 in
    --dry-run) DRY_RUN=1 ;;
    --fresh-config) COPY_P10K=0 ;;
    --zdotdir)
      shift
      (($#)) || { printf '%s\n' "$PROGRAM: --zdotdir requires a directory" >&2; exit 2; }
      ZDOTDIR_VALUE=$1
      ZSHRC=$ZDOTDIR_VALUE/.zshrc
      P10K_CONFIG=$ZDOTDIR_VALUE/.p10k.zsh
      S10K_CONFIG=$ZDOTDIR_VALUE/.sanctus10k.zsh
      ;;
    -h|--help) usage; exit 0 ;;
    *) printf '%s\n' "$PROGRAM: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

[[ -d $ZDOTDIR_VALUE ]] || {
  printf 'Zsh configuration directory does not exist: %s\n' "$ZDOTDIR_VALUE" >&2
  exit 1
}
[[ -r $INSTALL_DIR/sanctus10k.zsh-theme ]] || {
  printf 'Sanctus10k theme not found in %s\n' "$INSTALL_DIR" >&2
  exit 1
}

timestamp=$(date +%Y%m%d-%H%M%S)
backup_dir=$ZDOTDIR_VALUE/.sanctus10k-backups/$timestamp

printf 'Sanctus10k installation\n'
printf '  Source:  %s\n' "$INSTALL_DIR"
printf '  Zsh rc:  %s\n' "$ZSHRC"
printf '  Backups: %s\n' "$backup_dir"

if ((DRY_RUN)); then
  printf '\nDry run: no files will be changed.\n'
  for file in "$ZSHRC" "$P10K_CONFIG" "$S10K_CONFIG"; do
    [[ ! -e $file ]] || printf '  Would back up %s\n' "$file"
  done
  ((COPY_P10K)) && [[ -r $P10K_CONFIG && ! -e $S10K_CONFIG ]] &&
    printf '  Would copy %s to %s\n' "$P10K_CONFIG" "$S10K_CONFIG"
  printf '  Would disable active Powerlevel10k loaders and add the Sanctus10k block.\n'
  exit 0
fi

mkdir -p -- "$backup_dir"
backed_up=0
: > "$backup_dir/MANIFEST"
for file in "$ZSHRC" "$P10K_CONFIG" "$S10K_CONFIG"; do
  if [[ -e $file ]]; then
    cp -a -- "$file" "$backup_dir/"
    printf 'present\t%s\n' "${file##*/}" >> "$backup_dir/MANIFEST"
    backed_up=1
  else
    printf 'absent\t%s\n' "${file##*/}" >> "$backup_dir/MANIFEST"
  fi
done
if ((!backed_up)); then
  printf '%s\n' 'No existing configuration files required backup.' > "$backup_dir/README"
fi

if ((COPY_P10K)) && [[ -r $P10K_CONFIG && ! -e $S10K_CONFIG ]]; then
  cp -a -- "$P10K_CONFIG" "$S10K_CONFIG"
  printf 'Copied the existing P10k configuration to %s.\n' "$S10K_CONFIG"
fi

touch -- "$ZSHRC"
tmp=$(mktemp "$ZDOTDIR_VALUE/.zshrc.sanctus10k.XXXXXXXX")
cleanup() { rm -f -- "$tmp"; }
trap cleanup EXIT HUP INT TERM

# Remove a previous managed block, then disable common active P10k loaders.
awk '
  /^# >>> (powerlevel20k|sanctus10k) >>>$/ { managed=1; next }
  /^# <<< (powerlevel20k|sanctus10k) <<<$/{ managed=0; next }
  !managed {
    if ($0 ~ /^[[:space:]]*ZSH_THEME=["'\'' ]*powerlevel10k\/powerlevel10k["'\'' ]*[[:space:]]*$/) {
      print "# Disabled by Sanctus10k installer: " $0
    } else if ($0 !~ /^[[:space:]]*#/ &&
               $0 ~ /(^|[[:space:]])(source|\.)[[:space:]].*powerlevel10k\.zsh-theme/) {
      print "# Disabled by Sanctus10k installer: " $0
    } else if ($0 !~ /^[[:space:]]*#/ &&
               $0 ~ /(^|[[:space:]])(source|\.)[[:space:]].*\.(p20k|sanctus10k)\.zsh/) {
      print "# Disabled by Sanctus10k installer: " $0
    } else {
      print
    }
  }
' "$ZSHRC" > "$tmp"

printf -v theme_path_q '%q' "$INSTALL_DIR/sanctus10k.zsh-theme"
printf -v install_dir_q '%q' "$INSTALL_DIR"
cat >> "$tmp" <<EOF

# >>> sanctus10k >>>
# Installed by $PROGRAM. Run \`s10k configure\` to configure the liturgical extension.
source $theme_path_q
[[ ! -r \${ZDOTDIR:-\$HOME}/.sanctus10k.zsh ]] || source \${ZDOTDIR:-\$HOME}/.sanctus10k.zsh
# <<< sanctus10k <<<
EOF

chmod --reference="$ZSHRC" "$tmp" 2>/dev/null || true
mv -f -- "$tmp" "$ZSHRC"
trap - EXIT HUP INT TERM

if [[ -r $S10K_CONFIG ]] && ! grep -q 'internal/s10k-ordo.zsh' "$S10K_CONFIG"; then
  cat >> "$S10K_CONFIG" <<EOF

# ---- Sanctus10k liturgical extension -------------------------------
typeset -g S10K_ROOT=$install_dir_q
builtin source "\$S10K_ROOT/internal/s10k-ordo.zsh"
POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(s10k_ordo \${POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS[@]})
EOF
fi

printf '\nInstalled successfully. Existing files are backed up in:\n  %s\n' "$backup_dir"
printf '\nStart a clean shell, then run:\n  exec zsh\n  s10k configure\n'
printf '\nTo restore, copy the desired files from the backup directory above.\n'
