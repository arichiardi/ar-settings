# https://bugzilla.redhat.com/show_bug.cgi?id=755553
export BROWSER="firefox:google-chrome"

if `is_os darwin`; then
    homebrew_dir=/opt/homebrew # hardcoding because brew --prefix is slow
fi

if `is_os darwin`; then
     # Keep Homebrew ahead of the MDM-injected /pkg path and the system dirs,
     # so bare names like bash and npm resolve to Homebrew, not /bin.
     export PATH="${homebrew_dir}/bin:${homebrew_dir}/sbin":$PATH
     export PATH="${homebrew_dir}/opt/coreutils/libexec/gnubin":$PATH
     export PATH="${homebrew_dir}/opt/grep/libexec/gnubin":$PATH
     export PATH="${homebrew_dir}/opt/python@3/libexec/bin":$PATH
     export PATH="${homebrew_dir}/opt/findutils/libexec/gnubin":$PATH
     export PATH="${homebrew_dir}/opt/postgresql@17/bin":$PATH
     export PATH="${homebrew_dir}/opt/qt@6/bin":$PATH
fi

# $HOME/.local/bin could be already included via /etc/profile.d
case ":${PATH}:" in
    *:"${HOME}/.local/bin":*) ;;
    *) export PATH="${HOME}/.local/bin":$PATH ;;
esac

export LD_LIBRARY_PATH="$HOME/.local/lib":$LD_LIBRARY_PATH

export MANPATH=${MANPATH:-}
export MANPATH=/usr/share/man:
export MANPATH="$HOME/.local/share/man":$MANPATH

if `is_os darwin`; then
    # all libraries and includes
    export LDFLAGS="-L${homebrew_dir}/lib $LDFLAGS"
    export CPPFLAGS="-I${homebrew_dir}/include $CPPFLAGS"
    export CXXFLAGS=$CPPFLAGS
    export CMAKE_CXX_FLAGS="-std=c++11 -stdlib=libc++"

    # pgsql
    export PGSQL_ROOT=/opt/homebrew/Cellar/libpq/18.1

    # openssl
    export OPENSSL_ROOT=/opt/homebrew/Cellar/openssl@3/3.6.1

    # qt
    export QT_ROOT=/opt/qt/6.8.2/macos
    export QMAKE_CXXFLAGS=$CMAKE_CXX_FLAGS
    export LDFLAGS="$LDFLAGS -L$QT_ROOT/lib"o
    export CPPFLAGS="$CPPFLAGS -I$QT_ROOT/include -std=c++11 -stdlib=libc++"

    # pgmodeler
    export INSTALLATION_ROOT=/Applications/pgModeler.app
    export PGMODELER_SOURCE=$HOME/git/pgmodeler

    export PKG_CONFIG_PATH=${PKG_CONFIG_PATH:-}
    export PKG_CONFIG_PATH=$PKG_CONFIG_PATH:"$QT_ROOT/lib/pkgconfig"
    export PATH="$QT_ROOT/bin":$PATH
fi

# XDG Base Directories
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
