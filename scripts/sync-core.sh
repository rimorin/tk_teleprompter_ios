#!/bin/sh
# Rebuild the shared TypeScript core (matcher, tokenizer, simulator, stable-words rule) in the web
# repo next to this one, and vendor the JavaScriptCore bundle and its golden fixtures.
set -eu
cd "$(dirname "$0")/.."
web=../talk_teleprompter
dist="$web/packages/shared/dist/native"
kit=Packages/TeleprompterKit
pnpm --dir "$web" --filter @teleprompter/shared build
cp "$dist/teleprompter-core.js" "$kit/Sources/TeleprompterCore/Resources/"
cp "$dist/fixtures.json" "$kit/Tests/TeleprompterCoreTests/Resources/"
git -C "$web" describe --always --dirty > "$kit/Sources/TeleprompterCore/Resources/SOURCE"
