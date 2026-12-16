# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.
if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

export GIT_HOME="$HOME/git"

# Custom load config
export LD_LIBRARY_PATH="$HOME/.local/lib"

if is_os darwin; then
    homebrew_dir=/opt/homebrew # hardcoded because brew --prefix is slow
    export PATH="${homebrew_dir}/bin:${homebrew_dir}/sbin:\
${homebrew_dir}/opt/coreutils/libexec/gnubin:\
${homebrew_dir}/opt/grep/libexec/gnubin:\
${homebrew_dir}/opt/python@3.13/libexec/bin:\
${homebrew_dir}/opt/findutils/libexec/gnubin:\
${PATH}"
fi

# On linux, $HOME/.local/bin is included via /etc/profile.d but other systems just include it if
# missing.
#
case ":${PATH}:" in
    *:"${HOME}/.local/bin":*) ;;
    *) export PATH="${HOME}/.local/bin:${PATH}" ;;
esac
