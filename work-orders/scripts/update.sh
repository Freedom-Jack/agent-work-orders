#!/bin/sh
# Run from any directory. Only copies created by install.sh are self-managed.
set -u
# Git Bash keeps a running script's directory locked. Release its file handle
# before swapping the installation, including when invoked by orders.sh.
if [ "${OS:-}" = Windows_NT ] && [ "${1:-}" != --loaded ]; then
    program=$(cat "$0") || exit 1
    exec sh -c "$program" "$0" --loaded "$@"
fi
if [ "${1:-}" = --loaded ]; then shift; fi
umask 077
export LC_ALL=C
source_url=https://github.com/Freedom-Jack/agent-work-orders.git
mode=${1:-auto}
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P) || exit 1
marker=.work-orders-version

fail() { printf 'work-orders: %s\n' "$*" >&2; exit 1; }
valid_sha() {
    case "$1" in *[!0-9a-f]*) return 1;; esac
    [ "${#1}" = 40 ]
}
check_files() {
    [ -d "$1" ] && [ ! -L "$1" ] && [ ! -e "$1/.git" ] || fail 'Unexpected skill directory.'
    links=$(find "$1" -type l -print -quit)
    [ -z "$links" ] || fail 'Linked skill files require manual review.'
    [ -f "$1/settings.toml" ] || fail 'Missing settings.toml.'
    for rel in SKILL.md agents/openai.yaml references/dispatch.md references/pickup.md \
        references/submit.md references/review.md scripts/orders.sh scripts/update.sh; do
        [ -f "$1/$rel" ] && [ -s "$1/$rel" ] || fail "Missing or empty $rel."
    done
    awk '{sub(/\r$/, "")} NR == 1 && $0 != "---" {exit 1}
         /^name: work-orders$/ {name=1} /^description: .+/ {description=1}
         NR > 1 && /^---$/ {done=1; exit} END {exit !(done && name && description)}' "$1/SKILL.md" ||
        fail 'Invalid skill header.'
    sh -n "$1/scripts/orders.sh"
    sh -n "$1/scripts/update.sh"
}
# Preserve customized installations. Settings are deliberately outside the digest.
digest() (
    cd "$1"
    files=$(find . -type f ! -path "./$marker" ! -path ./settings.toml -print | sort)
    hashes=$(printf '%s\n' "$files" | git hash-object --no-filters --stdin-paths)
    printf '%s\n%s\n' "$files" "$hashes" | git hash-object --stdin
)
verify_copy() {
    check_files "$1"
    [ -f "$1/$marker" ] && [ "$(sed -n '1p' "$1/$marker")" = "$client" ] &&
        [ "$(sed -n '5p' "$1/$marker")" = "$(digest "$1")" ] ||
        fail 'Local skill files changed. Keeping this copy for manual review.'
}
remote_git() {
    if command -v timeout >/dev/null 2>&1; then set -- timeout 30 git "$@"; else set -- git "$@"; fi
    GIT_ALLOW_PROTOCOL=${GIT_ALLOW_PROTOCOL-https} GIT_TERMINAL_PROMPT=0 GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null "$@"
}
acquire_lock() {
    mkdir "$state/lock" 2>/dev/null && return 0
    # A terminated process may leave a lock behind. Never displace a live owner.
    [ ! -L "$state/lock" ] && [ -n "$(find "$state/lock" -prune -type d -mmin +10 -print 2>/dev/null)" ] || return 1
    if [ -f "$state/lock/pid" ]; then
        owner=$(cat "$state/lock/pid") || return 1
        case "$owner" in ''|*[!0-9]*) return 1;; esac
        if kill -0 "$owner" 2>/dev/null; then return 1; fi
        rm -f "$state/lock/pid" || return 1
    fi
    rmdir "$state/lock" 2>/dev/null && mkdir "$state/lock" 2>/dev/null
}
cleanup() {
    # If the second rename fails, put the original installation back first.
    if [ -n "$saved" ] && [ -d "$saved" ] && [ ! -e "$dest" ]; then
        mv "$saved" "$dest" || printf 'Restore the previous installation from %s\n' "$saved" >&2
    fi
    if [ -n "$tmp" ] && [ -d "$tmp" ] && [ ! -L "$tmp" ] &&
        [ "$(cd "$tmp" && pwd -P)" = "$tmp" ] && [ "${tmp%/*}" = "$state" ]; then
        case "${tmp##*/}" in stage.????????) rm -rf -- "$tmp";; esac
    fi
    rm -f "$state/lock/pid"
    rmdir "$state/lock" 2>/dev/null || :
}
render() {
    check_files "$1"
    cp -R "$1" "$next"
    if [ "$client" = claude ]; then
        awk 'NR==2 {print "disable-model-invocation: true"; print "argument-hint: \"[once | on | off | pickup | submit | review | update | rollback | show | set]\""} {sub(/\r$/, ""); print}' "$1/SKILL.md" > "$next/SKILL.md"
        printf '\nInstalled directory: `${CLAUDE_SKILL_DIR}`\nRequested action: `$ARGUMENTS`\n' >> "$next/SKILL.md"
    fi
}
main() {
    unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS
    case "$mode" in
        install)
            client=${2:-}
            case "$client" in
                codex) home=${CODEX_HOME:-"$HOME/.agents"}; old=offload; known=8edb2f8e4d3b879610cd8dfa1953302ba49b3f19;;
                claude) home=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}; old=pickup; known=c1bccdf17cc0c7bc56823b2d990367f21ce07330;;
                *) fail 'Run sh install.sh codex or sh install.sh claude.';;
            esac
            mkdir -p "$home/skills"
            home=$(cd "$home" && pwd -P)
            ;;
        auto|update|rollback)
            if [ ! -f "$root/$marker" ]; then
                [ "$mode" = auto ] || fail 'Unmanaged development copy. Update its source or use install.sh.'
                exit 0
            fi
            client=$(sed -n '1p' "$root/$marker")
            case "$client" in codex|claude) ;; *) fail 'Unknown installation.';; esac
            home=$(cd "$root/../.." && pwd -P)
            [ "$root" = "$home/skills/work-orders" ] || fail 'Keep linked installations at their source.'
            ;;
        *) fail 'Expected auto, update or rollback.';;
    esac
    cd "$home"
    dest="$home/skills/work-orders"
    state="$home/work-orders-updates"
    backups="$home/work-orders-backups"
    for path in "$home/skills" "$dest" "$state" "$backups"; do
        [ ! -L "$path" ] || fail "Linked path requires manual review: $path"
    done
    today=$(date +%Y-%m-%d)
    if [ "$mode" = auto ] && [ -f "$state/day" ] && [ "$(cat "$state/day")" = "$today" ]; then exit 0; fi
    mkdir -p "$state"
    tmp='' saved=''
    if ! acquire_lock; then
        [ "$mode" = auto ] && exit 0
        fail "Update busy. Check $state/lock."
    fi
    trap cleanup EXIT
    trap 'exit 1' HUP INT TERM
    printf '%s\n' "$$" > "$state/lock/pid"
    if [ "$mode" = auto ] && [ -f "$state/day" ] && [ "$(cat "$state/day")" = "$today" ]; then exit 0; fi
    tmp=$(mktemp -d "$state/stage.XXXXXXXX")
    next="$tmp/work-orders"
    hold=-
    if [ "$mode" = install ]; then
        if [ -e "$dest" ]; then
            [ -f "$dest/SKILL.md" ] && grep -q '^name: work-orders' "$dest/SKILL.md" || fail 'Destination already in use.'
            [ "$(cd "$dest" && pwd -P)" != "$root" ] || fail 'Install from a separate distribution.'
        fi
        rev=unknown
        if [ -d "$root/../.git" ] && git -C "$root/.." diff --quiet HEAD -- work-orders; then
            rev=$(git -C "$root/.." rev-parse HEAD)
        fi
        render "$root"
    else
        current=$(sed -n '2p' "$dest/$marker")
        if [ "$mode" = rollback ]; then
            id=$(sed -n '3p' "$dest/$marker")
            case "$id" in ''|-*|*[!0-9-]*) fail 'No previous managed version.';; esac
            prev="$backups/$id/work-orders"
            [ ! -L "$backups/$id" ] && [ -f "$prev/$marker" ] || fail 'No previous managed version. Check installer backups.'
            verify_copy "$prev"
            rev=$(sed -n '2p' "$prev/$marker")
            cp -R "$prev" "$next"
            hold=$current
        else
            # Remember attempts too. An offline day must not slow every order.
            printf '%s\n' "$today" > "$tmp/day"
            mv -f "$tmp/day" "$state/day"
            info=$(remote_git ls-remote --exit-code "$source_url" refs/heads/main)
            rev=${info%%[[:space:]]*}
            valid_sha "$rev" || fail 'Invalid distribution revision.'
            if [ "$rev" = "$current" ]; then
                [ "$mode" = auto ] || printf 'current=%s\n' "$current"
                exit 0
            fi
            if [ "$mode" = auto ] && [ "$rev" = "$(sed -n '4p' "$dest/$marker")" ]; then exit 0; fi
            remote_git clone -q --no-tags --single-branch --branch main -c core.autocrlf=false "$source_url" "$tmp/repo"
            [ "$(git -C "$tmp/repo" rev-parse HEAD)" = "$rev" ] || fail 'Distribution changed during download.'
            if [ "$current" != unknown ]; then
                valid_sha "$current" && git -C "$tmp/repo" merge-base --is-ancestor "$current" "$rev" ||
                    fail 'Distribution history changed. Manual review required.'
            fi
            render "$tmp/repo/work-orders"
        fi
        verify_copy "$dest"
    fi

    id=$(date -u +%Y%m%d-%H%M%S)-$$
    backup="$backups/$id"
    previous=-
    if [ -d "$dest" ]; then previous=$id; fi
    if [ -f "$dest/settings.toml" ]; then
        cp "$dest/settings.toml" "$next/settings.toml"
    elif [ "$mode" = install ] && [ -f "$home/skills/$old/settings.toml" ]; then
        cp "$home/skills/$old/settings.toml" "$next/settings.toml"
    fi
    hash=$(digest "$next")
    printf '%s\n' "$client" "$rev" "$previous" "$hold" "$hash" > "$next/$marker"
    verify_copy "$next"
    if [ -d "$dest" ]; then
        mkdir -p "$backups"
        mkdir "$backup"
        saved="$backup/work-orders"
        mv "$dest" "$saved"
    fi
    mv "$next" "$dest"
    if [ "$mode" = install ]; then
        legacy="$home/skills/$old"
        if [ -f "$legacy/SKILL.md" ] && [ ! -L "$legacy" ]; then
            if [ "$(tr -d '\r' < "$legacy/SKILL.md" | git hash-object --stdin)" = "$known" ]; then
                mkdir -p "$backup"
                mv "$legacy" "$backup/$old"
            else
                printf 'Custom %s left in place.\n' "$old"
            fi
        fi
        printf 'Installed %s. Open a fresh session.\n' "$dest"
    fi
    if [ -d "$backup" ]; then printf 'backup=%s\n' "$backup"; fi
    printf 'installed=%s\n' "$rev"
}

# Keep the caller running when a daily check fails. Explicit commands signal errors.
( set -e; main "$@" )
result=$?
if [ "$mode" = auto ] && [ "$result" -ne 0 ]; then
    printf 'work-orders: update deferred. Run update to retry.\n' >&2
    exit 0
fi
exit "$result"
