#!/bin/sh
# Use the same staging, backup and rendering code for initial installs and updates.
set -eu
src=$(CDPATH= cd "$(dirname "$0")/work-orders" && pwd -P)
exec sh "$src/scripts/update.sh" install "${1:-}"
