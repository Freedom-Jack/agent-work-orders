#!/bin/sh
# Run from a trusted project clone or the top of a private transfer folder.
set -eu
export LC_ALL=C
fail() { printf '%s\n' "$*" >&2; exit 1; }
valid() { case "$1" in ''|-*|*[!a-z0-9-]*) return 1;; esac; }
cmd=${1:-status}
if [ "$#" -gt 0 ]; then shift; fi
if [ "$cmd" = install ]; then
    source_dir=$(cd "$(dirname "$0")" && pwd -P)
    case "${1:-}" in
        offload) dest=${2:-"$HOME/.agents/skills/offload"};;
        pickup) dest=${2:-"$HOME/.claude/skills/pickup"};;
        *) fail 'Use install offload or install pickup.';;
    esac
    [ ! -e "$dest" ] || fail 'An installation already exists. Update the skill files manually and preserve settings.toml.'
    mkdir -p "$dest"
    cp -R "$source_dir/$1/." "$dest/"
    cp "$source_dir/orders.sh" "$dest/orders.sh"
    printf 'Installed %s\n' "$dest"
    exit
fi
case "$cmd" in new|status|pickup|review|seen|send) ;; *) fail 'Unknown action.';; esac

# Folder transfers take precedence only in a transfer directory. A Git clone uses
# one separate local repository under its private Git directory, never its index.
root=orders
roots='orders .work-orders work-orders'
mode=git
if [ "${1:-}" = --folder ]; then
    mode=folder
    shift
elif [ ! -e .git ] && { [ -d orders ] || [ -d .work-orders ] || [ -d work-orders ]; }; then
    mode=folder
elif ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    mode=folder
fi
if [ "$mode" = folder ]; then
    [ "$cmd" != send ] || fail 'Return the files privately from this folder.'
else
    url=$(git remote get-url origin) || fail 'No origin. Use a private transfer folder.'
    case "$url" in ./*|../*) url=$(cd "$url" && pwd -P);; esac
    box="$(git rev-parse --absolute-git-dir)/agent-work-orders"
    if [ ! -d "$box/.git" ]; then
        [ ! -e "$box" ] || fail 'Exchange directory already in use.'
        git init -q -b work-orders "$box"
        git -C "$box" remote add origin "$url"
    fi
    cd "$box"
    [ "$(git remote get-url origin)" = "$url" ] || fail 'Project origin changed. Check the exchange before continuing.'
    [ "$(git symbolic-ref --short HEAD)" = work-orders ] || fail 'Unexpected exchange branch.'
    receipts=.git/local-review
    # The other machine may add orders during a long run. Bring them in before
    # committing. A racing push still fails safely without a forced update.
    if [ "$cmd" != seen ]; then
        if git ls-remote --exit-code origin refs/heads/work-orders >/dev/null; then
            git fetch -q --no-tags origin refs/heads/work-orders
            # Older branches can still have pending orders in .work-orders.
            entries=$(git ls-tree --name-only FETCH_HEAD)
            [ -n "$entries" ] || fail 'Empty exchange tree.'
            while IFS= read -r entry; do
                case "$entry" in orders|.work-orders) ;; *) fail 'This branch contains other project files. Stop and check it.';; esac
                [ "$(git cat-file -t "FETCH_HEAD:$entry")" = tree ] || fail 'Expected an order directory.'
            done <<EOF
$entries
EOF
            git merge -q --ff-only FETCH_HEAD >/dev/null || fail 'Exchange diverged. Keep both versions and reconcile before continuing.'
            [ "$(git rev-parse HEAD)" = "$(git rev-parse FETCH_HEAD)" ] || fail 'An unpublished exchange commit needs attention.'
        else
            [ "$?" -eq 2 ] || fail 'Could not reach the project remote.'
            if git rev-parse --verify HEAD >/dev/null 2>&1; then fail 'Remote exchange branch is missing.'; fi
        fi
    fi
fi
base=$(pwd -W 2>/dev/null || pwd -P)
for prefix in $roots; do
    [ ! -L "$prefix" ] || fail 'Use real directories for the exchange.'
done
printf 'mode=%s location=%s/%s\n' "$mode" "$base" "$root"
check_dir() {
    valid "$1" || fail 'Invalid order ID.'
    dir=''
    for prefix in $roots; do
        [ -d "$prefix/$1" ] || continue
        [ -z "$dir" ] || fail "Duplicate order ID $1 across layouts. Keep one authoritative copy before continuing."
        dir="$prefix/$1"
        if [ "$mode" = folder ]; then receipts="$prefix/.local-review"; fi
    done
    [ -n "$dir" ] && [ ! -L "$dir" ] && [ ! -L "$receipts" ] || fail 'Missing or linked order folder.'
    [ -z "$(find "$dir" -type l -print -quit)" ] || fail 'Order contains a symbolic link.'
}
fingerprint() {
    # The worker must update the report whenever it changes evidence.
    git hash-object --no-filters "$dir/ORDER.md" "$dir/RESULT.md" | git hash-object --stdin
}
case "$cmd" in
    new)
        id="$(date -u +%Y%m%d-%H%M%S)-$$"
        for prefix in $roots; do [ ! -e "$prefix/$id" ] || fail 'Order ID collision. Retry.'; done
        mkdir -p "$root"
        mkdir "$root/$id"
        printf 'new=%s\n' "$id"
        ;;
    pickup|review|status)
        first='' resume='' count=0
        for file in orders/*/ORDER.md .work-orders/*/ORDER.md work-orders/*/ORDER.md; do
            [ -f "$file" ] || continue
            name=$(dirname "$file")
            id=${name##*/}
            check_dir "$id"
            [ -z "${1:-}" ] || [ "$1" = "$id" ] || continue
            if [ "$dir" != "$root/$id" ]; then printf 'legacy=%s path=%s/%s\n' "$id" "$base" "$dir"; fi
            if [ -f "$dir/RESULT.md" ]; then
                state=returned
                if [ "$mode" = git ] && [ -n "$(git status --porcelain -- "$dir/RESULT.md")" ]; then
                    printf 'local-return=%s\n' "$id"
                    continue
                fi
                if [ "$cmd" = review ]; then
                    key=$(fingerprint)
                    if [ ! -f "$receipts/$id" ] || [ "$(cat "$receipts/$id")" != "$key" ]; then
                        printf 'review=%s %s\n' "$id" "$key"
                        count=$((count+1))
                    fi
                fi
            elif [ -f "$dir/CHECKPOINT.md" ]; then
                state=resume
                if [ -z "$resume" ] || [ "$id" \< "$resume" ]; then resume=$id; fi
            else
                state=ready
                if [ -z "$first" ] || [ "$id" \< "$first" ]; then first=$id; fi
            fi
            if [ "$cmd" = status ]; then printf '%s %s\n' "$state" "$id"; fi
            if [ "$cmd" = pickup ] && [ "$state" != returned ]; then count=$((count+1)); fi
        done
        if [ "$cmd" = pickup ]; then
            selected=${resume:-$first}
            printf 'next=%s pending=%s\n' "${selected:-none}" "$count"
        elif [ "$cmd" = review ]; then
            printf 'unreviewed=%s\n' "$count"
        fi
        ;;
    seen)
        check_dir "$1"
        [ -f "$dir/RESULT.md" ] && [ -f "$dir/ORDER.md" ] && [ "$(fingerprint)" = "$2" ] || fail 'Order or result changed. Review again.'
        mkdir -p "$receipts"
        [ ! -L "$receipts/$1" ] || fail 'Invalid receipt.'
        printf '%s\n' "$2" > "$receipts/$1"
        ;;
    send)
        check_dir "$1"
        [ -s "$dir/ORDER.md" ] || fail 'Missing order.'
        case "$2" in
            order)
                [ "$dir" = "$root/$1" ] || fail 'Create new orders under orders/.'
                if git cat-file -e "HEAD:$dir/ORDER.md" 2>/dev/null; then fail 'This order already exists. Preserve the original.'; fi
                file=ORDER.md; sub=inputs;;
            result)
                git cat-file -e "HEAD:$dir/ORDER.md" && git diff --quiet HEAD -- "$dir/ORDER.md" "$dir/inputs" || fail 'Original order or inputs unavailable or changed.'
                file=RESULT.md; sub=artifacts;;
            *) fail 'Specify order or result.';;
        esac
        message="Share $2 for $1"
        shift 2
        [ -s "$dir/$file" ] || fail 'Missing report.'
        for path in "$@"; do
            case "/$path/" in */../*|*/./*|*//*|*\\*) fail 'Invalid attachment path.';; esac
            case "$path" in "$sub"/*) ;; *) fail 'Attachment belongs in the designated subfolder.';; esac
            [ -f "$dir/$path" ] || fail 'Specify individual attachment files.'
        done
        git diff --cached --quiet || fail 'Review existing staged changes first.'
        cd "$dir"
        git --literal-pathspecs add -- "$file" "$@"
        if ! git diff --cached --quiet; then git commit -q -m "$message"; fi
        git push -q origin HEAD:refs/heads/work-orders
        head=$(git rev-parse HEAD)
        tip=$(git ls-remote origin refs/heads/work-orders)
        [ "${tip%%[[:space:]]*}" = "$head" ] || fail 'Remote revision not confirmed.'
        printf 'verified=%s\n' "$head"
        ;;
esac
