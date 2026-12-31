#!/usr/bin/env bash
set -euo pipefail

mode=$1
failed=0
assert() { local label=$1; shift; if "$@"; then echo "PASS $label"; else echo "FAIL $label"; failed=1; fi; }
at_least() { [[ "$1" -ge "$2" ]]; }

commits=$(git rev-list --count HEAD)
shallow=$(git rev-parse --is-shallow-repository)
missing=$(git rev-list --objects --missing=print HEAD | grep -c '^?' || true)
echo "event=$GITHUB_EVENT_NAME ref=$GITHUB_REF commits=$commits shallow=$shallow missing_objects=$missing"
git status --short --branch | head -3

assert "HEAD is the run commit" test "$(git rev-parse HEAD)" = "$GITHUB_SHA"
assert "origin is GitHub" test "$(git remote get-url origin)" = "https://github.com/$GITHUB_REPOSITORY"
assert "job token is present" test -n "${DEPOT_CODE_JOB_TOKEN:-}"
[[ "$GITHUB_REF" != refs/tags/* ]] || assert "triggering tag is present" git show-ref --verify --quiet "$GITHUB_REF"

if [[ "$mode" == *depth2* ]]; then
  assert "history is shallow" test "$shallow" = true
  assert "parent commit is present" git cat-file -e HEAD^1
  assert "parent difference is readable" git diff --stat HEAD^1 HEAD
fi
if [[ "$mode" == *full* ]]; then
  assert "history is complete" test "$shallow" = false
  assert "history has every commit" at_least "$commits" 29
  assert "other branches are present" git show-ref --verify --quiet refs/remotes/origin/iperf
fi
if [[ "$mode" == *sparse* ]]; then
  assert "included file is present" test -f fixtures/included/file.txt
  assert "excluded file is absent" test ! -e fixtures/excluded/file.txt
fi
if [[ "$mode" == *filter* ]]; then
  assert "Depot Code is a promisor" test "$(git config remote.depot-code.promisor)" = true
  assert "some objects were left out" at_least "$missing" 1
  object=$(git rev-list --objects --missing=print HEAD | sed -n 's/^?//p' | head -1)
  GIT_TRACE=1 git cat-file -t "$object" 2> trace.txt
  grep -oE 'fetch (depot-code|origin) ' trace.txt | sort | uniq -c
  assert "missing object was read from Depot Code" grep -q 'fetch depot-code ' trace.txt
  assert "missing object was not read from GitHub" test "$(grep -c 'fetch origin ' trace.txt || true)" = 0
  rm trace.txt
fi
exit "$failed"
