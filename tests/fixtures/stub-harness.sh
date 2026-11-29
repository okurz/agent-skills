#!/usr/bin/env bash
set -uo pipefail

: "${STUB_ANSWER:?STUB_ANSWER must be set}"
printf '%s\n' "$STUB_ANSWER"
exit "${STUB_EXIT:-0}"
