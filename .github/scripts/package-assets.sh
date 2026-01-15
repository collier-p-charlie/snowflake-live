#!/bin/bash

BASE_PATHS=$@

ROOT_DIR=$(pwd)
BUILD_DIR=$ROOT_DIR/assets && mkdir -p $BUILD_DIR

# Requirements-specific parameters - ensure DOCKER DAEMON is running
REQUIREMENTS_FILE=requirements.txt
PLATFORM=linux/amd64

get_version() {
  local toml_path="${1:-pyproject.toml}"
  grep ^version $toml_path | sed -r 's/^version = "(.*)"(.*)/\1/g'
  return 0
}

get_image() {
  local v_path="${1:-.python_version}"
  python_v=$(cat $v_path)
  echo "python:${python_v}-slim"
  return 0
}

docker_install() {
  local image="$1"
  local platform="$2"
  local mount_dir="$3"
  local reqs_file="$4"

  echo "Installing requirements via Docker mount to $mount_dir/python"
  docker run --rm \
    --platform $platform \
    -v "$mount_dir:/tmp:rw" \
    -u $(id -u):$(id -g) \
    $image \
    pip install -r /tmp/$reqs_file -t /tmp/python

  echo "Removing irrelevant files and caches from installed packages"
  find $mount_dir/python/ -type d -name "__pycache__" -exec rm -rf {} +
  find $mount_dir/python/ -type d -name "*.dist-info" -exec rm -rf {} +
  find $mount_dir/python/ -type d -name "test" -o -name "test" -exec rm -rf {} +
  find $mount_dir/python/ -type f -name "*.py[co]" -delete

  return 0
}

zip_asset() {
  local cwd=$(pwd)
  local asset_dir="$1"
  local base_path="$2"
  local output_dir="$3"

  zip_prefix=$(echo $base_path | sed 's/\//-/g; s/[^a-zA-Z0-9-]//g')
  zip_file_name="$zip_prefix.v$(get_version).zip"

  cd $asset_dir
  zip -qr $zip_file_name .
  cp $zip_file_name $output_dir
  cd $cwd

  return 0
}

for BASE_PATH in $BASE_PATHS; do
  echo "Packaging $BASE_PATH"
  echo "Syncing assets to temp directory for archiving"
  TMP_DIR=$BASE_PATH/../tmp && mkdir -p $TMP_DIR && TMP_DIR=$(realpath $TMP_DIR)
  rsync -av --exclude="__pycache__" --exclude="*.pyc" "$BASE_PATH/" "$TMP_DIR/"

  if [[ -f $BASE_PATH/$REQUIREMENTS_FILE ]]; then
    echo "Requirements file detected"
    docker_install $(get_image) $PLATFORM $TMP_DIR $REQUIREMENTS_FILE
  fi

  echo "Zipping tmp directory into a build asset"
  zip_asset $TMP_DIR $BASE_PATH $BUILD_DIR

  echo "Removing tmp directory"
  rm -rf $TMP_DIR

  echo "Packaging asset complete for $BASE_PATH"
done

echo "All package assets completed"
