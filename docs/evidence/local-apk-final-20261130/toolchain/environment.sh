# Sourcing selects the verified owned toolchain; no installation or build.
export JAVA_HOME=/workspace/library-files/lumo-production-a5882150/toolchain/jdk17
export ANDROID_HOME=/workspace/library-files/lumo-production-a5882150/toolchain/sdk
export ANDROID_SDK_ROOT=/workspace/library-files/lumo-production-a5882150/toolchain/sdk
export ANDROID_NDK_HOME=/workspace/library-files/lumo-production-a5882150/toolchain/sdk/ndk/28.2.13676358
export ANDROID_USER_HOME=/workspace/library-files/lumo-production-a5882150/toolchain/android-user-home
export GRADLE_HOME=/workspace/library-files/lumo-production-a5882150/toolchain/gradle-9.1.0
export TMPDIR=/workspace/library-files/lumo-production-a5882150/toolchain/tmp
export LUMO_JAVA_TRUSTSTORE=/workspace/library-files/lumo-production-a5882150/toolchain/java-network-cacerts
export LUMO_GRADLE_ARCHIVE=/workspace/library-files/lumo-production-a5882150/toolchain/downloads/gradle-9.1.0-bin.zip
export PATH="$JAVA_HOME/bin:$GRADLE_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/build-tools/36.0.0:$PATH"
