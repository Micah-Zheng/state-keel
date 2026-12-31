#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLI="$ROOT_DIR/bin/state-keel"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

TESTS_RUN=0
TESTS_FAILED=0

assert_eq() {
  local expected="$1"
  local actual="$2"
  local msg="$3"
  TESTS_RUN=$((TESTS_RUN + 1))
  if [ "$expected" != "$actual" ]; then
    echo "[FAIL] $msg (expected='$expected', actual='$actual')" >&2
    TESTS_FAILED=$((TESTS_FAILED + 1))
  else
    echo "[PASS] $msg"
  fi
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  local msg="$3"
  TESTS_RUN=$((TESTS_RUN + 1))
  if printf '%s\n' "$haystack" | grep -Fq -- "$needle"; then
    echo "[PASS] $msg"
  else
    echo "[FAIL] $msg (missing substring: '$needle')" >&2
    TESTS_FAILED=$((TESTS_FAILED + 1))
  fi
}

assert_not_contains() {
  local haystack="$1"
  local needle="$2"
  local msg="$3"
  TESTS_RUN=$((TESTS_RUN + 1))
  if printf '%s\n' "$haystack" | grep -Fq -- "$needle"; then
    echo "[FAIL] $msg (unexpected substring present: '$needle')" >&2
    TESTS_FAILED=$((TESTS_FAILED + 1))
  else
    echo "[PASS] $msg"
  fi
}

assert_exit() {
  local expected="$1"
  local msg="$2"
  shift 2
  local rc=0
  "$@" >/dev/null 2>&1 || rc=$?
  assert_eq "$expected" "$rc" "$msg"
}

echo "=== 1. Syntax & Basic CLI ==="
assert_exit 0 "bash -n bin/state-keel" bash -n "$CLI"
ver_out="$("$CLI" version)"
assert_contains "$ver_out" "state-keel v" "version prints version string"
help_out="$("$CLI" --help)"
assert_contains "$help_out" "state-keel init" "--help documents init"

echo "=== 2. Example Hub Strict Check ==="
assert_exit 0 "examples/multi-repo-ops passes check --strict" "$CLI" check --strict "$ROOT_DIR/examples/multi-repo-ops"

echo "=== 3. Init EN/ZH & Special Chars in Project Name ==="
special_name='Ops & Delivery / \1 Core'
hub_en="$TMP_DIR/hub-en"
"$CLI" init --lang en "$hub_en" "$special_name" >/dev/null
assert_exit 0 "hub-en passes check --strict" "$CLI" check --strict "$hub_en"
assert_contains "$(cat "$hub_en/AGENTS.md")" "$special_name" "AGENTS.md preserves &, /, \\ in project name"
assert_not_contains "$(cat "$hub_en/AGENTS.md")" "{{PROJECT_NAME}}" "AGENTS.md has no unrendered PROJECT_NAME"
assert_not_contains "$(cat "$hub_en/STATE.md")" "{{TODAY}}" "STATE.md has no unrendered TODAY"

hub_zh="$TMP_DIR/hub-zh"
"$CLI" init --lang zh "$hub_zh" "多仓运维 & 交付总控" >/dev/null
assert_exit 0 "hub-zh passes check --strict" "$CLI" check --strict "$hub_zh"
assert_contains "$(cat "$hub_zh/STATE.md")" "多仓运维 & 交付总控" "ZH STATE.md preserves project name with &"

echo "=== 4. Init Skip vs --force Backup ==="
echo "# custom marker" >> "$hub_en/STATE.md"
skip_out="$("$CLI" init --lang en "$hub_en" "Ignored")"
assert_contains "$skip_out" "[SKIP]" "re-init without --force skips existing files"
assert_contains "$(cat "$hub_en/STATE.md")" "# custom marker" "existing STATE.md preserved without --force"

force_out="$("$CLI" init --lang en --force "$hub_en" "Replaced")"
assert_contains "$force_out" "[BACKUP]" "re-init with --force creates backup"
assert_contains "$(cat "$hub_en/STATE.md")" "Replaced" "STATE.md overwritten with --force"
bak_cnt="$(find "$hub_en" -maxdepth 1 -name 'STATE.md.bak.*' | wc -l | tr -d ' ')"
assert_eq "1" "$bak_cnt" "exactly one STATE.md backup file created"

echo "=== 5. Init --git Preserves Empty Dirs & Ignores Nested Repos ==="
hub_git="$TMP_DIR/hub-git"
mkdir -p "$hub_git/nested-app"
git -C "$hub_git/nested-app" init -b main >/dev/null
git -C "$hub_git/nested-app" -c user.name=t -c user.email=t@t commit --allow-empty -m "init" >/dev/null

# Also test without global git config via isolated HOME
HOME="$TMP_DIR/empty-home" "$CLI" init --lang en --git "$hub_git" "Git Hub" >/dev/null
assert_contains "$(cat "$hub_git/.gitignore")" "/nested-app/" ".gitignore auto-ignores nested git repo"
assert_exit 0 "hub-git passes check --strict" "$CLI" check --strict "$hub_git"

hub_clone="$TMP_DIR/hub-clone"
git clone -q "$hub_git" "$hub_clone"
assert_exit 0 "cloned hub-git still passes check --strict (.gitkeep preserves dirs)" "$CLI" check --strict "$hub_clone"

echo "=== 6. Check Failures, Strict Warnings & Secret Redaction ==="
hub_bad="$TMP_DIR/hub-bad"
"$CLI" init --lang en "$hub_bad" "Bad Hub" >/dev/null

# Put a synthetic secret in docs/ (build dynamically so this test file itself has no literal secret match)
fake_secret="ghp_$(printf 'A%.0s' {1..32})"
printf 'leaked token: %s\n' "$fake_secret" > "$hub_bad/docs/postmortem.md"

set +e
bad_out="$("$CLI" check "$hub_bad" 2>&1)"
bad_rc=$?
set -e
assert_eq "1" "$bad_rc" "check fails on secret inside docs/"
assert_contains "$bad_out" "docs/postmortem.md:1 (content redacted)" "check reports redacted file:line for secret"
assert_not_contains "$bad_out" "$fake_secret" "check never echoes plaintext secret to stdout"

rm -f "$hub_bad/docs/postmortem.md"
# Exceed 150 lines in STATE.md -> warning only unless --strict
seq 1 160 >> "$hub_bad/STATE.md"
assert_exit 0 "non-strict check exits 0 on >150-line STATE.md warning" "$CLI" check "$hub_bad"
assert_exit 1 "strict check exits 1 on >150-line STATE.md warning" "$CLI" check --strict "$hub_bad"

# Extra positional argument rejected
assert_exit 1 "check rejects extra positional args" "$CLI" check "$hub_en" "$hub_zh"

echo "=== 7. Worktree Hygiene Edge Cases ==="
hub_wt="$TMP_DIR/hub-wt"
"$CLI" init --lang en "$hub_wt" "Worktree Hub" >/dev/null
for repo in repo-a repo-b; do
  mkdir -p "$hub_wt/$repo"
  git -C "$hub_wt/$repo" init -b main >/dev/null
  git -C "$hub_wt/$repo" -c user.name=t -c user.email=t@t commit --allow-empty -m "init" >/dev/null
  for i in 1 2 3; do
    git -C "$hub_wt/$repo" worktree add -q -b "wt-$i" "$TMP_DIR/${repo}-wt-${i}" >/dev/null
  done
done
# Total = 6 extra worktrees across 2 repos (3 each): should still report PASS cleanly (not silent)
wt_out="$("$CLI" check "$hub_wt")"
assert_contains "$wt_out" "Nested repo worktree hygiene clean (6 extra worktree(s))" "6 split worktrees still emits explicit status line"

# Add 3 more to repo-a (6 in repo-a > 5) -> WARN
for i in 4 5 6; do
  git -C "$hub_wt/repo-a" worktree add -q -b "wt-$i" "$TMP_DIR/repo-a-wt-${i}" >/dev/null
done
wt_warn_out="$("$CLI" check "$hub_wt")"
assert_contains "$wt_warn_out" "[WARN] Sub-repo repo-a has 6 extra git worktree(s)" "per-repo >5 worktrees triggers WARN"
assert_exit 1 "strict check fails on worktree WARN" "$CLI" check --strict "$hub_wt"

echo "=== 8. install-skill Isolated HOME ==="
fake_home="$TMP_DIR/fake-home"
mkdir -p "$fake_home"
HOME="$fake_home" "$CLI" install-skill --target all >/dev/null
assert_eq "$ROOT_DIR/skills/state-keel" "$(readlink "$fake_home/.claude/skills/state-keel")" "claude skill symlink target correct"
assert_eq "$ROOT_DIR/skills/state-keel" "$(readlink "$fake_home/.gemini/config/skills/state-keel")" "gemini skill symlink target correct"
assert_eq "$ROOT_DIR/skills/state-keel" "$(readlink "$fake_home/.codex/skills/state-keel")" "codex skill symlink target correct"

reinstall_out="$(HOME="$fake_home" "$CLI" install-skill --target claude)"
assert_contains "$reinstall_out" "[SKIP]" "install-skill skips existing link without --force"
force_install_out="$(HOME="$fake_home" "$CLI" install-skill --target claude --force)"
assert_contains "$force_install_out" "[LINKED]" "install-skill replaces link with --force"

echo "------------------------------------------------------------"
echo "Tests run: $TESTS_RUN, Failures: $TESTS_FAILED"
[ "$TESTS_FAILED" -eq 0 ]
