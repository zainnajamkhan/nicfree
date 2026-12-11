#!/bin/zsh
# Flags drift between what shipped and what the repo says shipped. Read-only.
#
# Source of truth: the newest `v<version>-build<build>` tag. Everything else must follow it:
#   1. The App Store's live version matches the newest tag (catches a build shipped untagged,
#      which is how 1.2 went out in Nov 2026). One public lookup; skipped with --offline.
#   2. CLAUDE.md's Status line and TODO.md's "Shipped" line name that version and build.
#   3. `main` contains the tag.
#   4. The app and widget versions agree, and on a branch past the tag they are above it.
#
# Usage: tools/release-check.sh [--offline]. Exit 0 when in step, 1 on any drift.

set -uo pipefail
cd "$(dirname "$0")/.."

bundle_id=com.zainnajamkhan.nicfree
pbxproj=NicFree/NicFree.xcodeproj/project.pbxproj
offline=${1:-}
drift=0
flag() { print -r -- "DRIFT: $1"; drift=1; }
ok() { print -r -- "ok:    $1"; }

tag=$(git tag -l 'v*-build*' --sort=-creatordate | head -1)
if [[ -z $tag ]]; then
    flag "no v<version>-build<build> tag at all"
    exit 1
fi
version=${${tag#v}%-build*}
build=${tag##*-build}
ok "newest tag $tag (version $version, build $build)"

# 1. The live App Store version.
if [[ $offline != --offline ]]; then
    live=$(curl -fsS --max-time 10 "https://itunes.apple.com/lookup?bundleId=$bundle_id&country=us" 2>/dev/null \
        | /usr/bin/python3 -I -c 'import json,sys; r=json.load(sys.stdin)["results"]; print(r[0]["version"] if r else "")' 2>/dev/null)
    if [[ -z $live ]]; then
        print -r -- "skip:  App Store lookup failed or returned nothing (offline?)"
    elif [[ $live == $version ]]; then
        ok "App Store live version is $live"
    else
        flag "App Store live version is $live but the newest tag is $tag. Tag the commit that shipped as v$live-build<N>, then update the status lines."
    fi
fi

# 2. Status lines.
grep -q "^\*\*Status:\*\* $version (build $build) is the shipped version" CLAUDE.md \
    && ok "CLAUDE.md status names $version (build $build)" \
    || flag "CLAUDE.md Status line doesn't say \"$version (build $build) is the shipped version\""
grep -q "^Shipped: \*\*$version build $build\*\*" TODO.md \
    && ok "TODO.md Shipped line names $version build $build" \
    || flag "TODO.md doesn't start a line with \"Shipped: **$version build $build**\""

# 3. main contains the shipped commit.
git merge-base --is-ancestor "$tag" main \
    && ok "main contains $tag" \
    || flag "main doesn't contain $tag. Fast-forward or merge it (Zain's OK needed)."

# 4. App and widget versions on the current branch.
versions=$(grep -E 'MARKETING_VERSION = ' $pbxproj | grep -v 'MARKETING_VERSION = 1.0;' | sed -E 's/.*= (.*);/\1/' | sort -u)
builds=$(grep -E 'CURRENT_PROJECT_VERSION = ' $pbxproj | grep -v 'CURRENT_PROJECT_VERSION = 1;' | sed -E 's/.*= (.*);/\1/' | sort -u)
if [[ $(print -r -- $versions | wc -l) -ne 1 || $(print -r -- $builds | wc -l) -ne 1 ]]; then
    flag "app and widget versions differ: versions [${(f)versions}], builds [${(f)builds}]"
else
    ok "app and widget both at $versions ($builds)"
    if [[ $(git rev-parse HEAD) != $(git rev-parse "$tag^{commit}") ]] && git merge-base --is-ancestor "$tag" HEAD; then
        newest=$(printf '%s\n%s\n' "$version" "$versions" | sort -V | tail -1)
        if [[ $versions == $version || $newest != $versions || $builds -le $build ]]; then
            flag "branch $(git branch --show-current) is past $tag but still at $versions ($builds). Bump above $version ($build) before archiving."
        fi
    fi
fi

(( drift )) && print -r -- "Release state drifted. Fix the DRIFT lines before other work." || print -r -- "Release state in step."
exit $drift
