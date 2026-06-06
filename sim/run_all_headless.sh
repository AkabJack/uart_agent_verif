#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

make -C "$SCRIPT_DIR" regression_headless \
  SV_SEED="${SV_SEED:-random}" \
  COV_ENABLE="${COV_ENABLE:-1}" \
  COV_TYPES="${COV_TYPES:-sbct}"
