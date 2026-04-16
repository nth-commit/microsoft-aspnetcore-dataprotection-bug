#!/usr/bin/env zsh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_105="src/DataProtection105"
PROJECT_106="src/DataProtection106"
SECRET="${1:-super-secret}"

run_dotnet() {
  local command="$1"
  /bin/zsh -lc "cd ${(q)ROOT_DIR} && ${command}"
}

cleanup() {
  if [[ -n "${KEYS_105_TO_106:-}" && -d "${KEYS_105_TO_106}" ]]; then
    rm -rf "${KEYS_105_TO_106}"
  fi

  if [[ -n "${KEYS_106_TO_105:-}" && -d "${KEYS_106_TO_105}" ]]; then
    rm -rf "${KEYS_106_TO_105}"
  fi
}

run_check() {
  local label="$1"
  local protect_project="$2"
  local unprotect_project="$3"
  local keys_dir="$4"

  local payload
  payload="$(run_dotnet "dotnet run --no-build --project ${(q)protect_project} -- protect ${(q)SECRET} ${(q)keys_dir}")"

  echo "== ${label} =="
  echo "keys: ${keys_dir}"
  echo "payload: ${payload}"

  if output="$(run_dotnet "dotnet run --no-build --project ${(q)unprotect_project} -- unprotect ${(q)payload} ${(q)keys_dir}" 2>&1)"; then
    echo "result: PASS"
    echo "plaintext: ${output}"
    return 0
  fi

  echo "result: FAIL"
  echo "error:"
  echo "${output}"
  return 1
}

trap cleanup EXIT

cd "${ROOT_DIR}"

echo "Building solution..."
run_dotnet "dotnet build --disable-build-servers DataProtectionIssue.sln" >/dev/null
echo

KEYS_105_TO_106="$(mktemp -d "${TMPDIR:-/tmp}/dp105to106.XXXXXX")"
KEYS_106_TO_105="$(mktemp -d "${TMPDIR:-/tmp}/dp106to105.XXXXXX")"

STATUS=0

if ! run_check "10.0.5 protect -> 10.0.6 unprotect" "${PROJECT_105}" "${PROJECT_106}" "${KEYS_105_TO_106}"; then
  STATUS=1
fi

echo

if ! run_check "10.0.6 protect -> 10.0.5 unprotect" "${PROJECT_106}" "${PROJECT_105}" "${KEYS_106_TO_105}"; then
  STATUS=1
fi

echo
if [[ "${STATUS}" -eq 0 ]]; then
  echo "Summary: both directions passed"
else
  echo "Summary: at least one direction failed"
fi

exit "${STATUS}"
