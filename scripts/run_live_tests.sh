#!/usr/bin/env bash
set -euo pipefail

PARTICIPANT_CONFIG="${PARTICIPANT_CONFIG:-./participants.json}"
LEDGER_PARTIES="${LEDGER_PARTIES:-./ledger-parties.json}"

# Must match the LedgerParties record in daml/Scripts/Parties.daml
REQUIRED_PARTY_FIELDS=(
  borrower_alice borrower_bob
  agent_charlie agent_debbie
  underwriter_emma underwriter_fred
  lender_gary lender_hortense lender_rue
  fed
)

declare -a testsToRun=(
  "Tests.DamlHub:allTestHub"
)

fail () {
  echo -e "\e[31mERROR:\e[0m $*" >&2
  exit 1
}

[ $# -eq 1 ] || { echo "Usage: $0 <dar-file>" >&2; exit 64; }
DAR="$1"

preflight () {
  command -v jq >/dev/null 2>&1 || { echo "WARNING: jq not found, skipping config preflight" >&2; return 0; }
  local field value
  for field in "${REQUIRED_PARTY_FIELDS[@]}"; do
    value=$(jq -r --arg f "$field" '.[$f] // empty' "$LEDGER_PARTIES")
    [ -n "$value" ] || fail "$LEDGER_PARTIES is missing required field '$field' (must match LedgerParties in daml/Scripts/Parties.daml)"
    case "$value" in
      REPLACE_*) fail "$LEDGER_PARTIES field '$field' still has a placeholder value; allocate the party on the live ledger and fill it in";;
    esac
  done
  if jq -e '.. | objects | .access_token? // empty | strings | select(startswith("REPLACE_"))' "$PARTICIPANT_CONFIG" >/dev/null; then
    fail "$PARTICIPANT_CONFIG contains placeholder access tokens; supply fresh Daml Hub tokens"
  fi
}

buildDamlDar () {
  echo "Building DAR: $DAR"
  daml build -o "$DAR" || fail "DAR failed to compile"
}

runDamlScript () {
  local script_name="$1" rc=0
  echo "Script: $script_name"
  daml script --dar "$DAR" --script-name "$script_name" \
    --input-file "$LEDGER_PARTIES" --participant-config "$PARTICIPANT_CONFIG" \
    --max-inbound-message-size 100000000 --tls || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo -e "\e[32mSUCCESS:\e[0m $script_name"
  else
    echo -e "\e[31mERROR:\e[0m $script_name failed on the live ledger (exit code $rc)" >&2
  fi
  return "$rc"
}

runTests () {
  local failed=0 t
  for t in "${testsToRun[@]}"; do
    runDamlScript "$t" || failed=1
  done
  return "$failed"
}

preflight
buildDamlDar
if runTests; then
  echo -e "\e[32mALL TESTS PASSED\e[0m"
else
  fail "One or more live-ledger tests failed"
fi
