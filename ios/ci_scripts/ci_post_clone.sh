#!/bin/sh

# Fail this script if any subcommand fails.
set -e

# The default execution directory of this script is the ci_scripts directory.
cd $CI_PRIMARY_REPOSITORY_PATH # change working directory to the root of your cloned repo.
cd app/ 
# Install Flutter using git.
# Set FLUTTER_VERSION in the Xcode Cloud workflow environment to build with another version.
git clone https://github.com/flutter/flutter.git --depth 1 -b "${FLUTTER_VERSION:-3.22.3}" "$HOME/flutter"
export PATH="$PATH:$HOME/flutter/bin"

# Install Flutter artifacts for iOS (--ios), or macOS (--macos) platforms.
flutter precache --ios

# Install Flutter dependencies.
flutter pub get

# Install CocoaPods using Homebrew.
export HOMEBREW_NO_AUTO_UPDATE=1 # disable homebrew's automatic updates (export: brew only sees exported variables)
brew install cocoapods

# Install CocoaPods dependencies.
cd ios && pod install --repo-update # run `pod install` in the `ios` directory.

exit 0