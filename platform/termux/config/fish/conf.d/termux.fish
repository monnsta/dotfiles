# Android build tools supplied by Termux packages.
set -g ANDROID_AAPT2 "$PREFIX/bin/aapt2"
set -gx ANDROID_API_LEVEL 24

# Java
set -gx JAVA_HOME "$PREFIX/lib/jvm/java-21-openjdk"
