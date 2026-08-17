#!/usr/bin/env zsh
# Cached 1962 Roman calendar integration for Sanctus10k.
emulate -L zsh

local root=${${(%):-%x}:A:h:h}
local cache_dir=${XDG_CACHE_HOME:-$HOME/.cache}/sanctus10k
local cache=$cache_dir/ordo-1962.tsv
local today=${(%):-%D{%Y-%m-%d}}

if [[ ${1:-} == --refresh ]]; then
  command mkdir -p -- $cache_dir || return 1
  local tmp=$cache.$$
  local row
  row=$(python3 "$root/internal/s10k-ordo.py" "$today") || return 1
  [[ $row == $today$'\t'* ]] || return 1
  print -r -- $row >| $tmp || return 1
  command mv -f -- $tmp $cache
  return
fi

typeset -g S10K_ORDO_DATE= S10K_ORDO_FEAST='1962 Ordo' S10K_ORDO_COLOR=green
typeset -g S10K_ORDO_RANK= S10K_ORDO_TEMPORAL=
if [[ -r $cache ]]; then
  IFS=$'\t' read -r S10K_ORDO_DATE S10K_ORDO_FEAST S10K_ORDO_COLOR \
    S10K_ORDO_RANK S10K_ORDO_TEMPORAL < $cache
fi

# Keep the prompt quiet: display only the saint/feast name, without the office
# classification appended by the provider (for example, ", confesseur").
typeset -g S10K_ORDO_SAINT=${S10K_ORDO_FEAST%%,*}

typeset -gA S10K_LITURGICAL_COLORS=(
  blanc 255 white 255 rouge 196 red 196 vert 40 green 40
  violet 129 rose 213 noir 240 black 240
)
typeset -g S10K_LITURGICAL_FG=${S10K_LITURGICAL_COLORS[${(L)S10K_ORDO_COLOR}]:-40}

# Chi Rho prompt pointer, colored according to the day's Vetus Ordo Mass.
typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_VIINS_CONTENT_EXPANSION='☧'
typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_VIINS_CONTENT_EXPANSION='☧'
typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_VIINS_FOREGROUND=$S10K_LITURGICAL_FG
typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_VIINS_FOREGROUND=$S10K_LITURGICAL_FG

function prompt_s10k_ordo() {
  p10k segment -f $S10K_LITURGICAL_FG -i '☩' \
    -t "$S10K_ORDO_SAINT"
}

# Refresh once per civil day in the background. The prompt always uses cached
# data and therefore never waits for DNS, TLS or the calendar provider.
if [[ $S10K_ORDO_DATE != $today ]] && (( $+commands[python3] )); then
  "$root/internal/s10k-ordo.zsh" --refresh &!
fi
