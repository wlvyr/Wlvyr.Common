#!/usr/bin/env bash

# Usage: dotnet-detect-releases.sh publish|deploy
# Prints "<path>|<name>|<version>" for each project that has something to release:
#   publish: libraries whose version is not on nuget.org yet.
#   deploy:  applications whose deploy tag <name>-deploy-v<version> does not exist yet.
# Mark a project in its .csproj, inside a PropertyGroup. Without it the project is a library:
#   <ProjectKind>library</ProjectKind>   (or: application, both)
# Deploy detection asks the git remote $TAG_REMOTE (default: origin) with git ls-remote.

set -euo pipefail

mode="${1:-}"
case "$mode" in publish|deploy) ;; *) echo "Usage: $0 publish|deploy" >&2; exit 2 ;; esac
remote="${TAG_REMOTE:-origin}"

# --- Reading a project ---

msbuild_property() { dotnet msbuild "$1" -getProperty:"$2"; }

# Prints library, application or both. A missing <ProjectKind> means library.
project_kind() {
  local kind
  kind=$(msbuild_property "$1" ProjectKind)
  kind="${kind:-library}"
  case "$kind" in
    library|application|both) echo "$kind" ;;
    *) echo "Unknown ProjectKind '$kind' in $1 (use library, application or both)" >&2; exit 1 ;;
  esac
}

# Ensure each library that should not be packed has <IsPackable>false</IsPackable> inside a PropertyGroup.
is_packable() { [ "$(msbuild_property "$1" IsPackable)" != "false" ]; }

# --- Asking the outside world: returns 0 for yes, 1 for no, and stops the script when it cannot ask ---

# Is this package version on nuget.org?
is_on_registry() {
  local code
  code=$(curl -s -o /tmp/index.json -w "%{http_code}" \
    "https://api.nuget.org/v3-flatcontainer/${1,,}/index.json")
  case "$code" in
    404) return 1 ;;                                # package never published
    200) grep -qiF "\"$2\"" /tmp/index.json ;;      # package exists: is this version listed?
    *)   echo "nuget.org lookup failed (HTTP $code) for $1" >&2; exit 1 ;;
  esac
}

# Deploy tag: <name>-deploy-v<version>
deploy_tag() { local name="${1#@}"; echo "${name//\//-}-deploy-v$2"; }

# Does the deploy tag exist on the remote?
is_deployed() {
  local tag rc=0
  tag=$(deploy_tag "$1" "$2")
  git ls-remote --exit-code --tags "$remote" "refs/tags/$tag" >/dev/null 2>&1 || rc=$?
  case "$rc" in
    0) return 0 ;;                                  # tag exists
    2) return 1 ;;                                  # no such tag: not deployed yet
    *) echo "Could not check tag $tag (git exit code $rc)" >&2; exit 1 ;;
  esac
}

# --- Main: print every project that has something to release ---

for proj in */*.csproj; do
  name=$(basename "$proj" .csproj)

  # Skip test projects (Project.Tests and Project.Tests.Integration)
  case "$name" in *.Tests|*.Tests.*) continue ;; esac

  # publish is for libraries, deploy is for applications, "both" is for both
  kind=$(project_kind "$proj")
  case "$mode:$kind" in publish:application|deploy:library) continue ;; esac
  if [ "$mode" = "publish" ] && ! is_packable "$proj"; then continue; fi

  id=$(msbuild_property "$proj" PackageId)
  ver=$(msbuild_property "$proj" Version)

  case "$mode" in
    publish) is_on_registry "$id" "$ver" || echo "$proj|$id|$ver" ;;
    deploy)  is_deployed "$id" "$ver"    || echo "$proj|$id|$ver" ;;
  esac
done