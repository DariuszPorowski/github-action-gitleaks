#!/bin/bash

echo "::warning::Gitleaks Scanner retired on January 1, 2027. v3 is the final release and will not receive security updates. See https://github.com/DariuszPorowski/github-action-gitleaks#migration"

INPUT_SOURCE=${INPUT_SOURCE:-$GITHUB_WORKSPACE}
if [[ "${INPUT_SOURCE}" != "${GITHUB_WORKSPACE}" ]]; then
  INPUT_SOURCE="${GITHUB_WORKSPACE}/${INPUT_SOURCE}"
fi
INPUT_CONFIG=${INPUT_CONFIG:-/.gitleaks/UDMSecretChecks.toml}
if [[ "${INPUT_CONFIG}" != "/.gitleaks/UDMSecretChecks.toml" ]]; then
  INPUT_CONFIG="${GITHUB_WORKSPACE}/${INPUT_CONFIG}"
fi
INPUT_REPORT_FORMAT=${INPUT_REPORT_FORMAT:-json}
INPUT_REDACT=${INPUT_REDACT:-true}
INPUT_FAIL=${INPUT_FAIL:-true}
INPUT_VERBOSE=${INPUT_VERBOSE:-true}
INPUT_LOG_LEVEL=${INPUT_LOG_LEVEL:-info}
INPUT_EXIT_CODE=${INPUT_EXIT_CODE:-1}
INPUT_MAX_DECODE_DEPTH=${INPUT_MAX_DECODE_DEPTH:-0}
INPUT_FOLLOW_SYMLINKS=${INPUT_FOLLOW_SYMLINKS:-false}

echo "----------------------------------"
echo "INPUT PARAMETERS"
echo "----------------------------------"
echo "INPUT_SOURCE: ${INPUT_SOURCE}"
echo "INPUT_CONFIG: ${INPUT_CONFIG}"
echo "INPUT_BASELINE_PATH: ${INPUT_BASELINE_PATH}"
echo "INPUT_REPORT_FORMAT: ${INPUT_REPORT_FORMAT}"
echo "INPUT_NO_GIT: ${INPUT_NO_GIT}"
echo "INPUT_REDACT: ${INPUT_REDACT}"
echo "INPUT_FAIL: ${INPUT_FAIL}"
echo "INPUT_VERBOSE: ${INPUT_VERBOSE}"
echo "INPUT_LOG_LEVEL: ${INPUT_LOG_LEVEL}"
echo "INPUT_EXIT_CODE: ${INPUT_EXIT_CODE}"
echo "INPUT_LOG_OPTS: ${INPUT_LOG_OPTS}"
echo "INPUT_MAX_DECODE_DEPTH: ${INPUT_MAX_DECODE_DEPTH}"
echo "INPUT_FOLLOW_SYMLINKS: ${INPUT_FOLLOW_SYMLINKS}"
echo "----------------------------------"

echo "Setting Git safe directory (CVE-2022-24765)"
echo "git config --global --add safe.directory ${GITHUB_WORKSPACE}"
git config --global --add safe.directory "${GITHUB_WORKSPACE}"
echo "----------------------------------"

command=(gitleaks detect)
if [ -f "${INPUT_CONFIG}" ]; then
  command+=(--config "${INPUT_CONFIG}")
fi

[[ -n "${INPUT_BASELINE_PATH}" ]] && command+=(--baseline-path "${INPUT_BASELINE_PATH}")
command+=(--report-format "${INPUT_REPORT_FORMAT}")
[[ "${INPUT_REDACT}" == "true" ]] && command+=(--redact)
[[ "${INPUT_VERBOSE}" == "true" ]] && command+=(--verbose)
command+=(--log-level "${INPUT_LOG_LEVEL}")
command+=(--report-path "${GITHUB_WORKSPACE}/gitleaks-report.${INPUT_REPORT_FORMAT}")
command+=(--exit-code "${INPUT_EXIT_CODE}")
command+=(--max-decode-depth "${INPUT_MAX_DECODE_DEPTH}")
[[ "${INPUT_FOLLOW_SYMLINKS}" == "true" ]] && command+=(--follow-symlinks)

if [[ "${GITHUB_EVENT_NAME}" == "pull_request" ]]; then
  command+=(--source "${GITHUB_WORKSPACE}")

  if ! base_sha=$(git rev-parse --verify "${GITHUB_SHA}^1") || ! head_sha=$(git rev-parse --verify "${GITHUB_SHA}^2"); then
    echo "::error::Unable to resolve pull request base and head commits from GITHUB_SHA"
    exit 1
  fi
  command+=(--log-opts "--no-merges --first-parent ${base_sha}...${head_sha}")
else
  [[ -n "${INPUT_LOG_OPTS}" ]] && command+=(--log-opts "${INPUT_LOG_OPTS}")
  command+=(--source "${INPUT_SOURCE}")
  [[ "${INPUT_NO_GIT}" == "true" ]] && command+=(--no-git)
fi

echo "Running gitleaks $(gitleaks version)"
echo "----------------------------------"
printf -v command_text '%q ' "${command[@]}"
command_text=${command_text% }
echo "${command_text}"

OUTPUT=$("${command[@]}")
exitcode=$?

if [ ${exitcode} -eq 0 ]; then
  GITLEAKS_RESULT="✅ SUCCESS! Your code is good to go"
elif [[ "${exitcode}" == "${INPUT_EXIT_CODE}" ]]; then
  GITLEAKS_RESULT="❌ STOP! Gitleaks encountered leaks or error"
else
  GITLEAKS_RESULT="Gitleaks scan failed (exit code ${exitcode})"
fi

echo "----------------------------------"
printf '%s\n' "${OUTPUT}"

EOF=$(dd if=/dev/urandom bs=15 count=1 status=none | base64)
{
  echo "output<<$EOF"
  printf '%s\n' "${OUTPUT}"
  echo "$EOF"
  echo "report=gitleaks-report.${INPUT_REPORT_FORMAT}"
  echo "result=${GITLEAKS_RESULT}"
  echo "command=${command_text}"
  echo "exitcode=${exitcode}"
} >>"$GITHUB_OUTPUT"
printf 'Gitleaks Summary: %s\n\n%s\n' "${GITLEAKS_RESULT}" "${OUTPUT}" >>"$GITHUB_STEP_SUMMARY"

if [ ${exitcode} -eq 0 ]; then
  echo "::notice::${GITLEAKS_RESULT}"
elif [[ "${exitcode}" == "${INPUT_EXIT_CODE}" && "${INPUT_FAIL}" == "false" ]]; then
  echo "::warning::${GITLEAKS_RESULT}"
  exit 0
else
  echo "::error::${GITLEAKS_RESULT}"
fi
exit ${exitcode}
