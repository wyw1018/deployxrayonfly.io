#!/bin/sh

# Configuration
# Set APP_NAME and UUID before running this script.
REGION="sin"

# Check required variables
: "${APP_NAME:?Please set APP_NAME first}"
: "${UUID:?Please set UUID first}"

# Install flyctl if necessary
if ! command -v flyctl >/dev/null 2>&1; then
    echo "Installing flyctl..."

    export FLYCTL_INSTALL="$HOME/.fly"

    mkdir -p "$FLYCTL_INSTALL"

    curl -L https://fly.io/install.sh | sh

    export PATH="$FLYCTL_INSTALL/bin:$PATH"

    if ! command -v flyctl >/dev/null 2>&1; then
        echo "Error: flyctl installation failed."
        exit 1
    fi

    echo "flyctl installed successfully."
fi
# Check or create Fly App
if flyctl info --app "$APP_NAME" >/dev/null 2>&1; then
    printf '\033[33mThe app has already been created.\n\033[0m'
else
    printf '\033[33mCreating Fly App...\n\033[0m'

    if ! flyctl apps create "$APP_NAME"; then
        echo "Error: Failed to create app."
        exit 1
    fi
fi

# Create fly.toml
printf '\033[33mCreating fly.toml...\n\033[0m'

cat <<EOF > ./fly.toml
app = "$APP_NAME"
primary_region = "$REGION"

kill_signal = "SIGINT"
kill_timeout = 5

[[services]]
  internal_port = 443
  protocol = "tcp"

  [services.concurrency]
    hard_limit = 50
    soft_limit = 35
    type = "connections"

  [[services.ports]]
    handlers = ["tls", "http"]
    port = 443

  [[services.tcp_checks]]
    grace_period = "120s"
    interval = "15s"
    restart_limit = 0
    timeout = "2s"
EOF

printf '\033[32mCreated fly.toml successfully.\n\033[0m'

# Set UUID secret
printf '\033[33mSetting app secrets...\n\033[0m'

if ! flyctl secrets set "UUID=$UUID" --app "$APP_NAME"; then
    echo "Error: Failed to set UUID secret."
    exit 1
fi

# Set region
printf '\033[33mSetting app region...\n\033[0m'

if ! flyctl regions set "$REGION" --app "$APP_NAME"; then
    echo "Error: Failed to set app region."
    exit 1
fi

printf '\033[32mApp secrets and region configured.\n\033[0m'

# Deploy
printf '\033[33mDeploying app...\n\033[0m'

if ! flyctl deploy --app "$APP_NAME"; then
    echo "Error: Deployment failed."
    exit 1
fi

printf '\033[32mDeployment completed.\n\033[0m'

# Display status
flyctl status --app "$APP_NAME"
