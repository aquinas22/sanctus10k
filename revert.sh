#!/usr/bin/env bash
set -euo pipefail

PROGRAM=${0##*/}
DRY_RUN=0
ZDOTDIR_VALUE=${ZDOTDIR:-$HOME}
BACKUP=

usage() {
  cat <<EOF
Usage: $PROGRAM [options] [BACKUP_DIRECTORY]

Restore the Zsh configuration saved before Sanctus10k was installed.
Without BACKUP_DIRECTORY, the newest timestamped installer backup is used.

Options:
  --dry-run       Show the selected backup and affected files without writing.
  --list          List available installer backups and exit.
  --zdotdir DIR   Use DIR instead of ZDOTDIR or HOME.
  -h, --help      Show this help.
EOF
}

LIST=0
while (($#)); do
  case $1 in
    --dry-run) DRY_RUN=1 ;;
    --list) LIST=1 ;;
    --zdotdir)
      shift
      (($#)) || { printf '%s\n' "$PROGRAM: --zdotdir requires a directory" >&2; exit 2; }
      ZDOTDIR_VALUE=$1
      ;;
    -h|--help) usage; exit 0 ;;
    -*) printf '%s\n' "$PROGRAM: unknown option: $1" >&2; exit 2 ;;
    *)
      [[ -z $BACKUP ]] || { printf '%s\n' "$PROGRAM: only one backup may be selected" >&2; exit 2; }
      BACKUP=$1
      ;;
  esac
  shift
done

backup_root=$ZDOTDIR_VALUE/.sanctus10k-backups
if ((LIST)); then
  if [[ ! -d $backup_root ]]; then
    printf 'No Sanctus10k backups found in %s\n' "$backup_root"
    exit 0
  fi
  find "$backup_root" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort -r
  exit 0
fi

if [[ -z $BACKUP ]]; then
  [[ -d $backup_root ]] || { printf 'No backup directory found: %s\n' "$backup_root" >&2; exit 1; }
  BACKUP=$(find "$backup_root" -mindepth 1 -maxdepth 1 -type d \
    ! -name 'pre-revert-*' -printf '%f\n' | sort -r | head -n 1)
  [[ -n $BACKUP ]] || { printf 'No installer backups found in %s\n' "$backup_root" >&2; exit 1; }
  BACKUP=$backup_root/$BACKUP
else
  BACKUP=$(cd -- "$BACKUP" 2>/dev/null && pwd -P) || {
    printf 'Backup directory does not exist: %s\n' "$BACKUP" >&2; exit 1;
  }
fi

[[ -r $BACKUP/MANIFEST ]] || {
  printf 'Not a restorable Sanctus10k backup (MANIFEST missing): %s\n' "$BACKUP" >&2
  exit 1
}

printf 'Selected backup: %s\n' "$BACKUP"
while IFS=$'\t' read -r state name; do
  case $name in .zshrc|.p10k.zsh|.sanctus10k.zsh) ;; *) continue ;; esac
  if [[ $state == present ]]; then
    [[ -e $BACKUP/$name ]] || { printf 'Backup is incomplete: %s is missing\n' "$name" >&2; exit 1; }
    printf '  Restore %s\n' "$ZDOTDIR_VALUE/$name"
  else
    printf '  Remove installed %s from the active location\n' "$ZDOTDIR_VALUE/$name"
  fi
done < "$BACKUP/MANIFEST"

if ((DRY_RUN)); then
  printf 'Dry run: no files changed.\n'
  exit 0
fi

timestamp=$(date +%Y%m%d-%H%M%S)
pre_revert=$backup_root/pre-revert-$timestamp
mkdir -p -- "$pre_revert"

while IFS=$'\t' read -r state name; do
  case $name in .zshrc|.p10k.zsh|.sanctus10k.zsh) ;; *) continue ;; esac
  target=$ZDOTDIR_VALUE/$name
  if [[ -e $target || -L $target ]]; then
    mv -- "$target" "$pre_revert/$name"
  fi
  if [[ $state == present ]]; then
    cp -a -- "$BACKUP/$name" "$target"
  fi
done < "$BACKUP/MANIFEST"

printf '\nPrevious settings restored. The replaced Sanctus10k-era files are in:\n  %s\n' "$pre_revert"
printf '\nRestart Zsh to apply them:\n  exec zsh\n'
