deploy_lambda() (
  set -e

  if [ -z "$1" ]; then
    echo "Usage: deploy_lambda <lambda-function-name>"
    return 1
  fi

  local LAMBDA_FUNCTION_NAME="$1"
  local TARGET_DIR="target/aarch64-unknown-linux-musl/release"
  local ZIP_NAME="bootstrap.zip"

  echo "Reading package name from Cargo.toml..."

  local PACKAGE_NAME
  PACKAGE_NAME=$(awk -F ' *= *' '
    /^\[package\]/ {found=1}
    found && /^name *=/ {
      gsub(/"/, "", $2)
      print $2
      exit
    }
  ' Cargo.toml)

  if [ -z "$PACKAGE_NAME" ]; then
    echo "Failed to read package name from Cargo.toml"
    return 1
  fi

  echo "Package name: $PACKAGE_NAME"
  echo "Lambda function name: $LAMBDA_FUNCTION_NAME"

  echo "Navigating to release directory..."
  cd "$TARGET_DIR"

  if [ ! -f "$PACKAGE_NAME" ]; then
    echo "Executable '$PACKAGE_NAME' not found in $TARGET_DIR"
    return 1
  fi

  echo "Found executable: $PACKAGE_NAME"

  echo "Preparing bootstrap..."
  cp "$PACKAGE_NAME" bootstrap
  chmod +x bootstrap

  echo "Creating zip: $ZIP_NAME"
  zip -j "$ZIP_NAME" bootstrap

  echo
  read "?Proceed with upload? (y/N): " CONFIRM

  case "$CONFIRM" in
    y|Y) ;;
    *)
      echo "Upload cancelled"
      return 0
      ;;
  esac

  echo "Uploading to AWS Lambda..."

  aws lambda update-function-code \
  --function-name "$LAMBDA_FUNCTION_NAME" \
  --zip-file "fileb://$ZIP_NAME" 

  echo "Deployment completed successfully"
)
