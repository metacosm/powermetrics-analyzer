#!/bin/bash

set -e

askYesOrNo() {
  prompt=$(echo -e "$1 (y/N): ")
  read -p "$prompt" -n 1 -r
  echo ""
  if [[ $REPLY =~ ^[Yy]$ ]]; then
     REPLY=y
  elif [[ $REPLY =~ ^[Nn]$ ]]; then
     REPLY=n
  fi
}

killPowermetrics() {
  # Stop powermetrics
  echo "Stopping powermetrics (PID: $POWERMETRICS_PID)"
  sudo kill $POWERMETRICS_PID 2>/dev/null
}

# Check if a command was provided
if [ $# -eq 0 ]; then
    echo "Usage: $0 <command> [args...]"
    exit 1
fi

# Start powermetrics in background with sudo
# Output redirected to a file
POWERMETRICS_OUTPUT="powermetrics_output.txt"
sudo powermetrics --show-process-samp-norm cpu_power,tasks -i 0 --show-usage-summary > "$POWERMETRICS_OUTPUT" 2>&1 &
POWERMETRICS_PID=$!

echo "Started powermetrics with PID: $POWERMETRICS_PID"
askYesOrNo "Proceed with executing '$@'?"

if [[ $REPLY =~ ^[Yy]$ ]]; then
  # Run the command passed as arguments
  echo "Running command: $@"
  "$@" &
  COMMAND_PID=$!

  echo "Command started with PID: $COMMAND_PID"

  # Wait for the command to complete
  wait $COMMAND_PID
  COMMAND_EXIT_CODE=$?

  echo "Command completed with exit code: $COMMAND_EXIT_CODE"
  echo "Command PID was: $COMMAND_PID"

  killPowermetrics

  # Wait a moment for powermetrics to finish writing
  sleep 1

  echo "Powermetrics output saved to: $POWERMETRICS_OUTPUT"

  java -jar target/quarkus-app/quarkus-run.jar -f "$POWERMETRICS_OUTPUT" -p "$COMMAND_PID"
else
  echo "Exiting"
  killPowermetrics
  sleep 1
  rm $POWERMETRICS_OUTPUT
fi

