# Android SDK
set -gx ANDROID_HOME "$HOME/android-sdk"
set -gx ANDROID_SDK_ROOT "$ANDROID_HOME"

# Android build environment
set -g ANDROID_AAPT2 "$PREFIX/bin/aapt2"
set -gx ANDROID_API_LEVEL 24

# Java
set -gx JAVA_HOME "$PREFIX/lib/jvm/java-21-openjdk"

# Android SDK tools
fish_add_path --global \
	"$ANDROID_HOME/build-tools/36.0.0" \
	"$ANDROID_HOME/platform-tools" \
	"$ANDROID_HOME/cmdline-tools/latest/bin"
