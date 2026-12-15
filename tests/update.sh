#!/bin/sh
# Offline release simulation. All repositories and client homes are disposable.
set -eu
umask 077
src=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
base=$(cd "${1:-${TMPDIR:-/tmp}}" && pwd -P)
box=$(mktemp -d "$base/wo-test.XXXXXXXX")
cleanup() {
    cd "$base"
    [ ! -L "$box" ] && [ "$(cd "$box" && pwd -P)" = "$box" ] && [ "${box%/*}" = "$base" ] || exit 1
    case "${box##*/}" in wo-test.????????) rm -rf -- "$box";; esac
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
cd "$box"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS
export HOME="$box/home" CODEX_HOME="$box/primary" CLAUDE_CONFIG_DIR="$box/worker home"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file
export GIT_AUTHOR_NAME=Fixture GIT_AUTHOR_EMAIL=fixture@example.invalid
export GIT_COMMITTER_NAME=Fixture GIT_COMMITTER_EMAIL=fixture@example.invalid
mkdir "$HOME" bin
export real_git=$(command -v git)
export origin="$box/distribution" calls="$box/calls"
git init -q -b main "$origin"
cp -R "$src/work-orders" "$src/install.sh" "$origin/"
release() {
    git -C "$origin" add -- work-orders install.sh
    git -C "$origin" commit -qm "$1"
    git -C "$origin" rev-parse HEAD
}
v1=$(release first)
cat > bin/git <<'EOF'
#!/bin/sh
set -eu
case "$1" in
    ls-remote|clone)
        case "$*" in *" origin refs/heads/work-orders") exec "$real_git" "$@";; esac
        case "$*" in *https://github.com/Freedom-Jack/agent-work-orders.git*) ;; *) exit 70;; esac
        printf '%s\n' "$1" >> "$calls"
        [ ! -e "$HOME/offline" ] || exit 71
        exec "$real_git" -c "url.$origin.insteadOf=https://github.com/Freedom-Jack/agent-work-orders.git" "$@";;
    *) exec "$real_git" "$@";;
esac
EOF
chmod +x bin/git
export real_mv=$(command -v mv)
cat > bin/mv <<'EOF'
#!/bin/sh
case "$1" in */stage.????????/work-orders)
    if [ -f "$HOME/deny-rename" ]; then exit 72; fi;;
esac
exec "$real_mv" "$@"
EOF
chmod +x bin/mv
export PATH="$box/bin:$PATH"
a="$CODEX_HOME/skills/work-orders"
b="$CLAUDE_CONFIG_DIR/skills/work-orders"
state="$CLAUDE_CONFIG_DIR/work-orders-updates"
version() { sed -n '2p' "$1/.work-orders-version"; }
worker() { sh "$b/scripts/update.sh" "$@"; }
# Upgrade a pre-updater installation in place.
mkdir -p "$b"
printf '%s\n' '---' 'name: work-orders' '---' > "$b/SKILL.md"
printf 'enabled = false\nworker = "Local"\n' > private.toml
cp private.toml "$b/settings.toml"
sh "$origin/install.sh" claude
sh "$origin/install.sh" codex
cmp private.toml "$b/settings.toml"
[ "$(version "$b")" = "$v1" ] && [ "$(version "$a")" = "$v1" ] || exit 1
grep -q '^disable-model-invocation: true' "$b/SKILL.md"
grep -q 'update | rollback' "$b/SKILL.md"
cmp "$a/SKILL.md" "$origin/work-orders/SKILL.md"
worker auto
worker auto
[ "$(wc -l < "$calls")" -eq 1 ]
printf 'PASS migration, both clients, settings, once per day\n'

printf '\nSecond release.\n' >> "$origin/work-orders/references/dispatch.md"
v2=$(release second)
worker auto
[ "$(version "$b")" = "$v1" ]
worker update
[ "$(version "$b")" = "$v2" ]
cmp private.toml "$b/settings.toml"
grep -q 'Second release' "$b/references/dispatch.md"
[ "$(grep -c 'Requested action:' "$b/SKILL.md")" -eq 1 ]
: > "$a/settings.toml"
sh "$a/scripts/update.sh" auto
[ -f "$a/settings.toml" ] && [ ! -s "$a/settings.toml" ] || exit 1
[ "$(version "$a")" = "$v2" ]
cmp "$a/SKILL.md" "$origin/work-orders/SKILL.md"
printf 'PASS forced check, daily upgrade, rendering and client isolation\n'

printf 'worker = "New setting"\n' > private.toml
cp private.toml "$b/settings.toml"
touch "$HOME/offline"
before=$(wc -l < "$calls")
worker rollback
[ "$(wc -l < "$calls")" -eq "$before" ]
[ "$(version "$b")" = "$v1" ]
cmp private.toml "$b/settings.toml"
rm "$HOME/offline"
printf 'yesterday\n' > "$state/day"
worker auto
[ "$(version "$b")" = "$v1" ]
printf 'PASS offline rollback, current settings retained and reverted revision skipped\n'

printf '\nThird release.\n' >> "$origin/work-orders/references/review.md"
printf '\nprintf "third-helper\\n"\n' >> "$origin/work-orders/scripts/orders.sh"
v3=$(release third)
printf 'yesterday\n' > "$state/day"
git init -q -b main project
git init -q --bare -b main product.git
git -C project remote add origin "$box/product.git"
(cd project && sh "$b/scripts/orders.sh" pickup > "$box/queue")
grep -q 'next=none' queue
[ "$(grep -c '^third-helper$' queue)" -eq 1 ]
[ "$(version "$b")" = "$v3" ]
[ -z "$(git -C project status --porcelain)" ]
printf 'PASS new release via normal pickup without changing the product checkout\n'

touch "$HOME/offline"
printf 'yesterday\n' > "$state/day"
before=$(wc -l < "$calls")
worker auto 2> failure
grep -q 'deferred' failure
worker auto
[ "$(wc -l < "$calls")" -eq "$((before + 1))" ]
if worker update; then exit 1; fi
rm "$HOME/offline"
printf 'yesterday\n' > "$state/day"
before=$(wc -l < "$calls")
mkdir "$state/lock"
worker auto
if worker update 2> failure; then exit 1; fi
[ "$(wc -l < "$calls")" -eq "$before" ]
printf '99999999\n' > "$state/lock/pid"
touch -t 200001010000 "$state/lock"
worker auto
[ ! -d "$state/lock" ]
[ "$(wc -l < "$calls")" -eq "$((before + 1))" ]
[ "$(version "$b")" = "$v3" ]
printf 'PASS offline fallback, daily cooldown, explicit error and overlapping check\n'

printf 'if then\n' >> "$origin/work-orders/scripts/orders.sh"
broken=$(release invalid)
if worker update 2> failure; then exit 1; fi
[ "$(version "$b")" = "$v3" ]
cmp private.toml "$b/settings.toml"
git -C "$origin" show "$v3:work-orders/scripts/orders.sh" > "$origin/work-orders/scripts/orders.sh"
v4=$(release fixed)
printf '\nLocal edits.\n' >> "$b/references/dispatch.md"
if worker update 2> failure; then exit 1; fi
grep -q 'Local edits' "$b/references/dispatch.md"
cp "$origin/work-orders/references/dispatch.md" "$b/references/dispatch.md"
touch "$HOME/deny-rename"
if worker update 2> failure; then exit 1; fi
[ "$(version "$b")" = "$v3" ]
cmp private.toml "$b/settings.toml"
rm "$HOME/deny-rename"
worker update
[ "$(version "$b")" = "$v4" ]
[ -z "$(find "$state" -name 'stage.*' -o -name lock)" ]
printf 'PASS invalid package, local edits, failed swap recovery and cleanup\n'
