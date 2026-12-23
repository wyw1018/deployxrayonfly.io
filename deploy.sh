#!/bin/sh

# Configuration
REGION="sin"

# Check required variables
: "${APP_NAME:?Please set APP_NAME first}"
: "${FLY_API_TOKEN:?Please set FLY_API_TOKEN first}"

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
fi

# Check or create Fly App
if ! flyctl info --app "$APP_NAME" >/dev/null 2>&1; then
    echo "Creating Fly App..."

    if ! flyctl apps create "$APP_NAME"; then
        echo "Error: Failed to create app."
        exit 1
    fi
fi

# Create fly.toml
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

echo "fly.toml created."

# Deploy
echo "Deploying $APP_NAME..."

if ! flyctl deploy --app "$APP_NAME"; then
    echo "Error: Deployment failed."
    exit 1
fi

echo "Deployment completed."

flyctl status --app "$APP_NAME"
