#!/usr/bin/env bash
# Makes icon tree shaking work for `flutter build linux|windows --release`.
#
# Why the full 1.6 MB MaterialIcons-Regular.otf shipped in v0.1.0 although the
# app uses about a hundred icons, all const: on Flutter 3.41.2 the desktop
# build backend (packages/flutter_tools/bin/tool_backend.dart) passes
#
#     '-dTreeShakeIcons="$treeShakeIcons"'
#
# as one argv entry, quotes included. The icon tree shaker compares the value
# to exactly `true`, never sees it, and silently copies the whole font. Web
# and macOS builds do not go through that file and are shaken (the web build
# of this app ships a 22 KB font). `--tree-shake-icons` cannot help: it is
# already the default, and it is this same value that gets lost.
#
# This removes the stray quotes in the CI copy of the SDK. tool_backend.dart
# is run from source, so nothing needs rebuilding. On a Flutter version
# without the bug the pattern is not found and nothing is changed; the
# workflow then still checks the size of the bundled font.
set -euo pipefail

root="${FLUTTER_ROOT:-}"
if [ -z "$root" ]; then
  root="$(dirname "$(dirname "$(command -v flutter)")")"
fi
file="$root/packages/flutter_tools/bin/tool_backend.dart"
if [ ! -f "$file" ]; then
  echo "::error::tool_backend.dart not found under '$root'"
  exit 1
fi

broken="'-dTreeShakeIcons=\"\$treeShakeIcons\"'"
fixed="'-dTreeShakeIcons=\$treeShakeIcons'"
if grep -qF -- "$broken" "$file"; then
  sed -i "s/'-dTreeShakeIcons=\"\$treeShakeIcons\"'/$fixed/" "$file"
  grep -qF -- "$fixed" "$file"
  echo "Patched $file: icon tree shaking now reaches the desktop build."
else
  echo "No quoted TreeShakeIcons define in $file (already fixed); nothing to do."
fi
