#!/bin/sh
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
TYPE=${1:-}
STUDY=${2:-}
if [ -z "$STUDY" ]; then
  echo "Usage: run_study.sh nlme|regression <study> [options], or run_study.sh --list <parent>" >&2
  exit 2
fi
shift 2
case "$TYPE" in
  --list) exec "${NODE:-node}" "$HERE/analysis_profiles.mjs" --list "$STUDY" ;;
  nlme)
    if [ "${1:-}" = --follow-chain ]; then
      shift
      exec sh "$HERE/run_analysis.sh" --follow-chain "$STUDY" "$@"
    fi
    exec sh "$HERE/run_analysis.sh" "$STUDY" "$@" ;;
  regression)
    DATA=""
    for arg in "$@"; do
      case "$arg" in --data=*) DATA=${arg#--data=};; esac
    done
    PRESET=$("${NODE:-node}" "$HERE/analysis_profiles.mjs" --regression "$STUDY" "$DATA") || exit 2
    exec sh "$HERE/run_regression.sh" "$PRESET" "$STUDY" --async "$@" ;;
  *) echo "PMX_PROFILE_TYPE: use nlme or regression" >&2; exit 2 ;;
esac
