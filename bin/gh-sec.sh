#!/usr/bin/env bash
# List open Dependabot and code-scanning alerts for one or more GitHub owners,
# sorted by severity. Honours GH_HOST (e.g. GH_HOST=vegvesen.ghe.com).
# Usage: gh-sec.sh OWNER...
# shellcheck disable=SC2016 # $s/$repo in the single-quoted strings are jq variables
set -euo pipefail

[[ $# -gt 0 ]] || { echo "usage: ${0##*/} OWNER..." >&2; exit 1; }

common='def rank: {"critical":0,"high":1,"medium":2,"error":2,"low":3,"warning":3}[.] // 4;'
dep="$common"'.[] | .security_advisory.severity as $s
  | [($s | rank), $s, "dependabot", (.repository.full_name // $repo),
     ("\(.dependency.package.name): \(.security_advisory.summary)" | .[0:80]), .html_url] | @tsv'
cs="$common"'.[] | (.rule.security_severity_level // .rule.severity) as $s
  | [($s | rank), $s, "code-scan", (.repository.full_name // $repo),
     ("\(.rule.description) (\(.most_recent_instance.location.path))" | .[0:80]), .html_url] | @tsv'

alerts() { # api-path jq-filter repo
  gh api --paginate "$1?state=open&per_page=100" | jq -r --arg repo "$3" "$2"
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

n=0
job() { # run alerts in the background, one output file per job
  n=$((n + 1))
  alerts "$@" >"$tmp/$n" &
}

for owner in "$@"; do
  if [[ $(gh api "users/$owner" --jq .type) == Organization ]]; then
    job "orgs/$owner/dependabot/alerts" "$dep" ""
    job "orgs/$owner/code-scanning/alerts" "$cs" ""
  else
    # No user-wide endpoint: query each repo. 403/404 just means the feature is off.
    for repo in $(gh repo list "$owner" --source --no-archived --limit 1000 --json nameWithOwner --jq '.[].nameWithOwner'); do
      job "repos/$repo/dependabot/alerts" "$dep" "$repo" 2>/dev/null
      job "repos/$repo/code-scanning/alerts" "$cs" "$repo" 2>/dev/null
      if ((n % 10 == 0)); then wait; fi
    done
  fi
done
wait

out=$(cat "$tmp"/* | sort -t $'\t' -k1,1n -k4,4 | cut -f2-)
[[ -n $out ]] || { echo "no open alerts"; exit 0; }
printf '%s\n' "$out" | column -t -s $'\t'
echo
printf '%s\n' "$out" | cut -f2 | sort | uniq -c
