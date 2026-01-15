#!/bin/bash

BASE_PATHS=$@
PACKAGE_VERSION_FILE=.package-version

compute_hash() {
  local dir="$1"

  git ls-files $dir \
    | grep -E '\.(py|txt)' \
    | sort \
    | xargs sha256sum \
    | sha256sum \
    | awk '{print $1}'

  return 0
}

for BASE_PATH in $BASE_PATHS; do
  echo "Generating package hash for $BASE_PATH"

  OLD_HASH=$(cat $BASE_PATH/$PACKAGE_VERSION_FILE)
  NEW_HASH=$(compute_hash $BASE_PATH)
  echo "Old package hash: $OLD_HASH"
  echo "New package hash: $NEW_HASH"

  if [[ $OLD_HASH == $NEW_HASH ]]; then
    echo "No change in package assets for $BASE_PATH"
    continue
  fi

  echo $NEW_HASH > $BASE_PATH/$PACKAGE_VERSION_FILE
done
