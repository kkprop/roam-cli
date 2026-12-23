#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

REPO="kkprop/roam-cli"

if ! gh auth status >/dev/null 2>&1; then
  echo "❌ GitHub CLI is not authenticated. Run: gh auth login"
  exit 1
fi

# 1. Bump patch version from the latest release tag
LATEST_TAG=$(git tag --sort=-v:refname | sed -n '1p')
OLD_VER=${LATEST_TAG#v}
if [ -z "$OLD_VER" ]; then
  OLD_VER=$(tr -d '\n' < VERSION)
fi
IFS='.' read -r MAJOR MINOR PATCH <<< "$OLD_VER"
NEW_VER="$MAJOR.$MINOR.$((PATCH + 1))"
TAG="v$NEW_VER"
echo "$NEW_VER" > VERSION
echo "📦 $OLD_VER → $NEW_VER"

# 2. Commit release source
git add -A
git commit -m "release: $TAG"

# 3. Build binary
bb build

# 4. Compress
tar czf dist/roam-cli-macos-arm64.tar.gz -C dist roam-cli
SIZE=$(du -h dist/roam-cli-macos-arm64.tar.gz | cut -f1)
echo "📦 dist/roam-cli-macos-arm64.tar.gz ($SIZE)"

# 5. Push commit and tag after a successful build
git -c credential.helper='!gh auth git-credential' push "https://github.com/$REPO.git" main
git tag "$TAG"
git -c credential.helper='!gh auth git-credential' push "https://github.com/$REPO.git" "$TAG"

# 6. Create GitHub release and upload asset
echo "📤 Publishing release..."
gh release create "$TAG" dist/roam-cli-macos-arm64.tar.gz \
  --repo "$REPO" \
  --title "$TAG" \
  --notes "roam-cli $NEW_VER"

echo "✅ Released $TAG"
echo "   Asset: roam-cli-macos-arm64.tar.gz ($SIZE)"
