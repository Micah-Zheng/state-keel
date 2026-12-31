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
  if grep -Fq -- "$needle" <<< "$haystack"; then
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
  if grep -Fq -- "$needle" <<< "$haystack"; then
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
assert_contains "$help_out" "opencode" "--help documents opencode target"
assert_contains "$help_out" "--dir" "--help documents --dir option"

echo "=== 2. Example Hub Strict Check ==="
ex_out="$("$CLI" check --strict "$ROOT_DIR/examples/multi-repo-ops")"
assert_contains "$ex_out" "STATE.md relative links valid (2 link(s) checked)" "examples/multi-repo-ops validates 2 STATE.md links"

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

echo "=== 5. Init --git Preserves Empty Dirs, Ignores Nested Repos & Secret Gate ==="
hub_git="$TMP_DIR/hub-git"
mkdir -p "$hub_git/nested-app"
git -C "$hub_git/nested-app" init -b main >/dev/null
git -C "$hub_git/nested-app" -c user.name=t -c user.email=t@t commit --allow-empty -m "init" >/dev/null

HOME="$TMP_DIR/empty-home" "$CLI" init --lang en --git "$hub_git" "Git Hub" >/dev/null
assert_contains "$(cat "$hub_git/.gitignore")" "/nested-app/" ".gitignore auto-ignores nested git repo"
assert_exit 0 "hub-git passes check --strict" "$CLI" check --strict "$hub_git"

hub_clone="$TMP_DIR/hub-clone"
git clone -q "$hub_git" "$hub_clone"
assert_exit 0 "cloned hub-git still passes check --strict (.gitkeep preserves dirs)" "$CLI" check --strict "$hub_clone"

# Existing directory with plaintext secret in docs/ must block init --git commit
hub_dirty="$TMP_DIR/hub-dirty"
mkdir -p "$hub_dirty/docs"
fake_pg="postgres://admin:S3cr3tP4ss@db.internal:5432/prod"
printf 'DATABASE_URL=%s\n' "$fake_pg" > "$hub_dirty/docs/legacy-notes.md"
set +e
dirty_out="$(HOME="$TMP_DIR/empty-home" "$CLI" init --lang en --git "$hub_dirty" "Dirty Hub" 2>&1)"
dirty_rc=$?
set -e
assert_eq "1" "$dirty_rc" "init --git refuses commit when existing docs/ contains secret"
assert_contains "$dirty_out" "docs/legacy-notes.md:1 (content redacted)" "init --git reports redacted secret path"
assert_not_contains "$dirty_out" "$fake_pg" "init --git does not echo secret"
assert_eq "0" "$([ -d "$hub_dirty/.git" ] && echo 1 || echo 0)" "init --git does not create .git when secret gate fails"

echo "=== 6. Secret Scan: Tokens, DB URIs, IM Webhooks & Binary Skip ==="
hub_bad="$TMP_DIR/hub-bad"
"$CLI" init --lang en "$hub_bad" "Bad Hub" >/dev/null

# Binary file containing NUL bytes + secret-looking pattern must be ignored via grep -I
fake_ghp="ghp_$(printf '%032d' 0 | tr '0' 'A')"
printf '\211PNG\r\n\032\n\000\000%s\000' "$fake_ghp" > "$hub_bad/docs/diagram.png"
assert_exit 0 "check ignores binary files in docs/ (-I)" "$CLI" check --strict "$hub_bad"
rm -f "$hub_bad/docs/diagram.png"

# Test plaintext token, DB connection strings, and IM webhook URLs
fake_redis="redis://:R3d1sPass@cache.internal:6379/0"
fake_mysql="mysql://root:MySq1Pass@10.0.0.5:3306/app"
fake_wecom="https://qyapi.weixin.qq.com/cgi-bin/webhook/send?key=11112222-3333"
fake_feishu="https://open.feishu.cn/open-apis/bot/v2/hook/aaaa-bbbb-cccc"
fake_ding="https://oapi.dingtalk.com/robot/send?access_token=abcdef123456"
{
  printf 'token: %s\n' "$fake_ghp"
  printf 'pg: %s\n' "$fake_pg"
  printf 'redis: %s\n' "$fake_redis"
  printf 'mysql: %s\n' "$fake_mysql"
  printf 'wecom: %s\n' "$fake_wecom"
  printf 'feishu: %s\n' "$fake_feishu"
  printf 'ding: %s\n' "$fake_ding"
} > "$hub_bad/docs/postmortem.md"

set +e
bad_out="$("$CLI" check "$hub_bad" 2>&1)"
bad_rc=$?
set -e
assert_eq "1" "$bad_rc" "check fails on secrets inside docs/"
assert_contains "$bad_out" "(7 match(es))" "check detects all 7 secret classes (token + 3 DB URIs + 3 IM webhooks)"
assert_contains "$bad_out" "docs/postmortem.md:1 (content redacted)" "check reports redacted file:line for secret"
assert_not_contains "$bad_out" "$fake_ghp" "check never echoes ghp token"
assert_not_contains "$bad_out" "$fake_pg" "check never echoes postgres password"
assert_not_contains "$bad_out" "$fake_feishu" "check never echoes feishu webhook"

rm -f "$hub_bad/docs/postmortem.md"

echo "=== 7. STATE.md Broken Link Detection & Strict Mode ==="
hub_links="$TMP_DIR/hub-links"
"$CLI" init --lang en "$hub_links" "Link Hub" >/dev/null
printf '# Infra\n' > "$hub_links/state/infra.md"
printf '# Spaced Doc\n' > "$hub_links/docs/my file.md"
cat >> "$hub_links/STATE.md" <<'EOF'
- Valid L2: [infra](state/infra.md#nodes "Infra notes")
- Valid spaced path: [spaced](<docs/my file.md#sec> "Spaced doc")
- External URL ignored: [GitHub](https://github.com/Micah-Zheng/state-keel)
- Inline code ignored: `[ghost](state/not-a-real-link.md)`
```markdown
[fenced](state/also-ignored.md)
```
EOF
link_ok_out="$("$CLI" check --strict "$hub_links")"
assert_contains "$link_ok_out" "STATE.md relative links valid (2 link(s) checked)" "valid links (incl. <path with spaces>) + ignored URL/code/fence pass strict check"

echo '- Stale task: [old](tasks/active/archived-task.md)' >> "$hub_links/STATE.md"
echo '- Missing spaced: [missing](<docs/no such file.md>)' >> "$hub_links/STATE.md"
link_warn_out="$("$CLI" check "$hub_links")"
assert_contains "$link_warn_out" "[WARN] Broken relative link(s) in STATE.md (2 of 4):" "broken STATE.md links trigger WARN"
assert_contains "$link_warn_out" "-> tasks/active/archived-task.md" "broken link output names missing target"
assert_contains "$link_warn_out" "-> docs/no such file.md" "broken spaced link preserves full path"
assert_exit 1 "strict check fails on broken STATE.md link" "$CLI" check --strict "$hub_links"

# Exceed 150 lines in STATE.md -> warning only unless --strict
seq 1 160 >> "$hub_bad/STATE.md"
assert_exit 0 "non-strict check exits 0 on >150-line STATE.md warning" "$CLI" check "$hub_bad"
assert_exit 1 "strict check exits 1 on >150-line STATE.md warning" "$CLI" check --strict "$hub_bad"
assert_exit 1 "check rejects extra positional args" "$CLI" check "$hub_en" "$hub_zh"

echo "=== 8. Worktree Hygiene Edge Cases ==="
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
wt_out="$("$CLI" check "$hub_wt")"
assert_contains "$wt_out" "Nested repo worktree hygiene clean (6 extra worktree(s))" "6 split worktrees still emits explicit status line"

for i in 4 5 6; do
  git -C "$hub_wt/repo-a" worktree add -q -b "wt-$i" "$TMP_DIR/repo-a-wt-${i}" >/dev/null
done
wt_warn_out="$("$CLI" check "$hub_wt")"
assert_contains "$wt_warn_out" "[WARN] Sub-repo repo-a has 6 extra git worktree(s)" "per-repo >5 worktrees triggers WARN"
assert_exit 1 "strict check fails on worktree WARN" "$CLI" check --strict "$hub_wt"

echo "=== 9. install-skill Targets (incl. opencode & --dir) ==="
fake_home="$TMP_DIR/fake-home"
mkdir -p "$fake_home"
HOME="$fake_home" "$CLI" install-skill --target all >/dev/null
assert_eq "$ROOT_DIR/skills/state-keel" "$(readlink "$fake_home/.claude/skills/state-keel")" "claude skill symlink target correct"
assert_eq "$ROOT_DIR/skills/state-keel" "$(readlink "$fake_home/.gemini/config/skills/state-keel")" "gemini skill symlink target correct"
assert_eq "$ROOT_DIR/skills/state-keel" "$(readlink "$fake_home/.codex/skills/state-keel")" "codex skill symlink target correct"
assert_eq "$ROOT_DIR/skills/state-keel" "$(readlink "$fake_home/.config/opencode/skills/state-keel")" "opencode skill symlink target correct"

reinstall_out="$(HOME="$fake_home" "$CLI" install-skill --target opencode)"
assert_contains "$reinstall_out" "[SKIP]" "install-skill skips existing opencode link without --force"
force_install_out="$(HOME="$fake_home" "$CLI" install-skill --target opencode --force)"
assert_contains "$force_install_out" "[LINKED]" "install-skill replaces opencode link with --force"

custom_skills="$TMP_DIR/custom-skills"
custom_out="$(HOME="$TMP_DIR/unused-home" "$CLI" install-skill --dir "$custom_skills")"
assert_contains "$custom_out" "[LINKED] Custom ->" "install-skill --dir links into custom skills directory"
assert_eq "$ROOT_DIR/skills/state-keel" "$(readlink "$custom_skills/state-keel")" "custom --dir symlink target correct"
assert_eq "0" "$([ -d "$TMP_DIR/unused-home/.claude" ] && echo 1 || echo 0)" "--dir alone does not touch default tool dirs"

echo "------------------------------------------------------------"
echo "Tests run: $TESTS_RUN, Failures: $TESTS_FAILED"
[ "$TESTS_FAILED" -eq 0 ]
