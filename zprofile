# Login-shell PATH for pyenv (non-interactive shells don't load .zshrc).
# Interactive init stays in .zshrc via the oh-my-zsh pyenv plugin.
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init --path)"
