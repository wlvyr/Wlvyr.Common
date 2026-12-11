#!/usr/bin/env bash
# Prints "<csproj>|<PackageId>|<Version>" for each package whose version is not on nuget.org yet.
set -euo pipefail

for proj in */*.csproj; do
  name=$(basename "$proj" .csproj)

  # Skip test projects (Project.Tests and Project.Tests.Integration)
  case "$name" in *.Tests|*.Tests.*) continue ;; esac

  # Skip anything not meant to be packed. Ensure each project that should not be packed
  # to have this in side PropertyGroup. <IsPackable>false</IsPackable>.
  [ "$(dotnet msbuild "$proj" -getProperty:IsPackable)" = "false" ] && continue

  id=$(dotnet msbuild "$proj" -getProperty:PackageId)
  ver=$(dotnet msbuild "$proj" -getProperty:Version)
  lower=$(echo "$id" | tr '[:upper:]' '[:lower:]')

  code=$(curl -s -o /tmp/index.json -w "%{http_code}" \
    "https://api.nuget.org/v3-flatcontainer/$lower/index.json")

  if [ "$code" = "404" ]; then            # package never published
    echo "$proj|$id|$ver"
  elif [ "$code" = "200" ]; then
    grep -qiF "\"$ver\"" /tmp/index.json || echo "$proj|$id|$ver"
  else
    echo "nuget.org lookup failed (HTTP $code) for $id" >&2
    exit 1
  fi
done