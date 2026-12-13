#!/bin/sh
# Checks out CYLTabBarController at the commit the example uses (its React Native component cyl-tab-bar-controller-react-native
# lives in CrossPlatform/; npm has it too since 1.101.1, the example links this checkout) into .deps/, which git ignores. Run before `yarn install`.
set -e
COMMIT=ca4caa27e03347702916fb1f684b21394d123c52  # tag 1.101.1. CYL_TAB_BAR: keep equal to the version in example/ios/CYLTabBarTraits/Package.swift
DIR="$(cd "$(dirname "$0")/.." && pwd)/.deps/CYLTabBarController"
if [ ! -d "$DIR/.git" ]; then
  git clone --filter=blob:none --no-checkout https://github.com/ChenYilong/CYLTabBarController.git "$DIR"
fi
git -C "$DIR" fetch -q origin
git -C "$DIR" checkout -q "$COMMIT"
echo "cyl-tab-bar-controller-react-native at $(git -C "$DIR" rev-parse --short HEAD)"
