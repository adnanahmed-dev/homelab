#!/bin/bash

# Configuration
ACTION=$1      # plan, apply, destroy
ENV_NAME=$2    # e.g., dev
ENV_DIR="environments/$ENV_NAME"
ENV_FILE=".env"
DOCKER_CMD="docker compose run --rm terraform"

# 1. Validation
if [[ -z "$ACTION" || -z "$ENV_NAME" ]]; then
    echo "Usage: ./deploy.sh [plan|apply|destroy] [env_name]"
    echo "Example: ./deploy.sh plan dev"
    exit 1
fi

if [ ! -d "$ENV_DIR" ]; then
    echo "❌ Error: Environment directory '$ENV_DIR' not found."
    exit 1
fi

if [ ! -f "$ENV_FILE" ]; then
    echo "❌ Error: Secrets file '$ENV_FILE' missing. Create one from .env.example."
    exit 1
fi

shift 2
EXTRA_ARGS=("$@")

# 2. Execution
echo "--- 🚀 Running $ACTION on $ENV_NAME ---"
if [ "${#EXTRA_ARGS[@]}" -gt 0 ]; then
  echo "--- Extra args: ${EXTRA_ARGS[*]} ---"
fi

# We use -chdir to point Terraform to the subdirectory
# and we pass the env-file to ensure secrets are loaded into the container
$DOCKER_CMD -chdir="$ENV_DIR" init -upgrade

case "$ACTION" in
    plan)
        $DOCKER_CMD -chdir="$ENV_DIR" plan "${EXTRA_ARGS[@]}"
        ;;
    apply)
        $DOCKER_CMD -chdir="$ENV_DIR" apply -auto-approve "${EXTRA_ARGS[@]}"
        ;;
    destroy)
        $DOCKER_CMD -chdir="$ENV_DIR" destroy -auto-approve "${EXTRA_ARGS[@]}"
        ;;
    *)
        echo "❌ Error: Unknown action '$ACTION'. Use plan, apply, or destroy."
        exit 1
        ;;
esac