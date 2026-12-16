export ANDROID_HOME=/opt/android-sdk

if [ -d "$HOME/.local/share/android-platform-tools" ] ; then
    export PATH="$HOME/.local/share/android-platform-tools:$PATH"
fi
