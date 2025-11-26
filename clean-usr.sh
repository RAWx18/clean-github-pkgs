#!/bin/bash

# === CONFIG ===
ORG="" # USER GITHUB ID
GITHUB_TOKEN="" # TOKEN WITH USER PKG WRITE ACCESS
API_URL="https://api.github.com/users/$ORG/packages"
PACKAGE_TYPES=("npm" "maven" "rubygems" "nuget" "container") # SELECT THE TYPES

HEADERS=(
  -H "Authorization: Bearer $GITHUB_TOKEN"
  -H "Accept: application/vnd.github+json"
)

for TYPE in "${PACKAGE_TYPES[@]}"; do
  echo "🚀 Fetching $TYPE packages..."
  page=1

  while :; do
    response=$(curl -s "${HEADERS[@]}" "$API_URL?package_type=$TYPE&per_page=100&page=$page")
    
    names=$(echo "$response" | jq -r '.[] | "\(.package_type) \(.name)"')
    
    if [[ -z "$names" || "$names" == "null" ]]; then
      break
    fi

    while IFS= read -r pkg; do
      pkg_type=$(echo "$pkg" | awk '{print $1}')
      pkg_name=$(echo "$pkg" | awk '{print $2}')
      echo "🗑️ Deleting $pkg_type/$pkg_name ..."
      delete_url="$API_URL/$pkg_type/$pkg_name"
      resp=$(curl -s -o /dev/null -w "%{http_code}" -X DELETE "${HEADERS[@]}" "$delete_url")
      if [ "$resp" -eq 204 ]; then
        echo "✅ Deleted $pkg_name"
      else
        echo "⚠️ Failed to delete $pkg_name (HTTP $resp)"
      fi
    done <<< "$names"

    ((page++))
  done
done

echo "🎉 Done deleting all packages!"
