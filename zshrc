ZSH_DISABLE_COMPFIX=true

ZSH=$HOME/.oh-my-zsh

# Enable brew
eval "$(/opt/homebrew/bin/brew shellenv)"

# You can change the theme with another one 
#   https://github.com/robbyrussell/oh-my-zsh/wiki/themes
ZSH_THEME="agnoster"

# Load rbenv if installed
export PATH="${HOME}/.rbenv/bin:${PATH}"
type -a rbenv > /dev/null && eval "$(rbenv init -)"

# Rails and Ruby uses the local `bin` folder to store binstubs.
# So instead of running `bin/rails` like the doc says, just run `rails`
# Same for `./node_modules/.bin` and nodejs
export PATH="./bin:./node_modules/.bin:${PATH}:/usr/local/sbin"
export PATH="$HOME/.local/bin:$PATH"

# Node.js and NVM setup (supports both Homebrew and standard installation)
export NVM_DIR="$HOME/.nvm"
# Load nvm from Homebrew if available
if [ -s "/opt/homebrew/opt/nvm/nvm.sh" ]; then
  \. "/opt/homebrew/opt/nvm/nvm.sh"
  [ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"
# Fall back to standard installation
elif [ -s "$NVM_DIR/nvm.sh" ]; then
  \. "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
fi

# Auto-switch Node version when entering a directory with .nvmrc
autoload -U add-zsh-hook
load-nvmrc() {
  local nvmrc_path
  nvmrc_path="$(nvm_find_nvmrc)"

  if [ -n "$nvmrc_path" ]; then
    local nvmrc_version expected_node active_node
    nvmrc_version="$(tr -d '[:space:]' < "${nvmrc_path}")"
    expected_node="${NVM_DIR}/versions/node/v${nvmrc_version}/bin/node"
    active_node="$(command -v node 2>/dev/null)"

    if [ ! -x "$expected_node" ]; then
      nvm install
    elif [ "$active_node" != "$expected_node" ]; then
      nvm use --silent
    fi
  elif [ "$(nvm version)" = "system" ]; then
    nvm use default --silent
  fi
}
add-zsh-hook chpwd load-nvmrc

# Python setup — pyenv init is handled by the oh-my-zsh pyenv plugin (with --no-rehash)
export PYENV_ROOT="$HOME/.pyenv"
command -v pyenv >/dev/null || export PATH="$PYENV_ROOT/bin:$PATH"
command -v poetry >/dev/null && poetry config virtualenvs.in-project true

# Plugins and generic ZSH setup
plugins=(zsh-autosuggestions z git gitfast last-working-dir common-aliases zsh-syntax-highlighting history-substring-search ssh-agent)

# Only add pyenv plugin if pyenv is available
command -v pyenv >/dev/null && plugins+=(pyenv)

# Prevent Homebrew from reporting - https://github.com/Homebrew/brew/blob/master/share/doc/homebrew/Analytics.md
export HOMEBREW_NO_ANALYTICS=1

# Oh-My-Zsh
source "${ZSH}/oh-my-zsh.sh"

# Store your own aliases in the ~/.aliases file and load the here.
[[ -f "$HOME/.aliases" ]] && source "$HOME/.aliases"

# Load AI development configuration
[[ -f "$HOME/.aiconfig" ]] && source "$HOME/.aiconfig"

# Add VS Code command to Path
export PATH="/Applications/Visual Studio Code.app/Contents/Resources/app/bin:$PATH"

# Agnoster prompt setup
prompt_context() {
  if [[ -n "$SSH_CLIENT" ]]; then
    prompt_segment black default "%(!.%{%F{yellow}%}.)$USER"
  fi
}

prompt_dir() {
  prompt_segment blue black '%2~'
}

prompt_aws(){}



# Kubectl autocomplete
# if [ $commands[kubectl] ]; then source <(kubectl completion zsh); fi

# Start DB processes - UNCOMMENT RELEVANT ROW
# sudo systemctl start mongod # MongoDb

# THIS SHOULD ALWAYS BE LAST SECTION OF CONFIG FILE
# Source job specific config
# e.g. source ~/.deliverooconfig
export ORGANISATION=easol
source ~/.easol.sh

# Apply Node version after all other PATH setup (brew shellenv resets PATH on re-source)
load-nvmrc
