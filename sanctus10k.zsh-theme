# Sanctus10k: a 1962 liturgical calendar extension for Powerlevel10k.
typeset -g SANCTUS10K_INSTALLATION_DIR=${${(%):-%x}:A:h}
typeset -g POWERLEVEL9K_INSTALLATION_DIR=$SANCTUS10K_INSTALLATION_DIR
: ${POWERLEVEL9K_CONFIG_FILE:=${ZDOTDIR:-$HOME}/.sanctus10k.zsh}

builtin source "$SANCTUS10K_INSTALLATION_DIR/powerlevel10k.zsh-theme"

function s10k() {
  p10k "$@"
}

# Compatibility alias for configs generated under the former working name.
function p20k() { s10k "$@" }
