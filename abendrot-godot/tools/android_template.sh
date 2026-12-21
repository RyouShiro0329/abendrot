#!/bin/sh
# 準備 Android 的 Gradle 打包：一、裝打包範本到 android/（等於編輯器的「安裝 Android 建置範本」）；
# 二、用範本附的 gradlew 編譯 Google 登入外掛（android-plugin/ → addons/google_signin/bin/google-signin-release.aar）。
# Google 登入外掛要用 Gradle 打包才裝得進 APK。之後照常 godot --headless --export-release Android 匯出。
# 用法（在 abendrot-godot 底下）：sh tools/android_template.sh [匯出範本資料夾]
# 匯出範本資料夾預設 ~/.local/share/godot/export_templates/<版本>.stable，裡面要有 android_source.zip 與 version.txt。
# 需要 Java 17 以上與 Android SDK（環境變數 ANDROID_HOME 或 ANDROID_SDK_ROOT）。
set -e
cd "$(dirname "$0")/.."
T=${1:-$HOME/.local/share/godot/export_templates/$(godot --version | cut -d. -f1-3).stable}
test -f "$T/android_source.zip" || { echo "找不到 $T/android_source.zip"; exit 1; }
rm -rf android
mkdir -p android/build
unzip -q "$T/android_source.zip" -d android/build
cat "$T/version.txt" > android/.build_version
touch android/.gdignore
echo "Android 打包範本已裝到 android/（$(cat android/.build_version)）"
export ANDROID_HOME="${ANDROID_HOME:-$ANDROID_SDK_ROOT}"
test -n "$ANDROID_HOME" || { echo "沒有設定 ANDROID_HOME 或 ANDROID_SDK_ROOT"; exit 1; }
rm -f addons/google_signin/bin/google-signin-release.aar
sh android/build/gradlew -q -p android-plugin copyAar
test -s addons/google_signin/bin/google-signin-release.aar
echo "Google 登入外掛已編譯到 addons/google_signin/bin/"
