#!/bin/sh
# Run from the trusted project clone. Keep product files and branches untouched.
set -eu
# On Windows an automatic update must be able to rename this script's folder.
if [ "${OS:-}" = Windows_NT ] && [ "${1:-}" != --loaded ]; then
    program=$(cat "$0")
    exec sh -c "$program" "$0" --loaded "$@"
fi
if [ "${1:-}" = --loaded ]; then shift; fi
export LC_ALL=C
fail() { printf '%s\n' "$*" >&2; exit 1; }
valid_id() { case "$1" in ''|-*|*[!a-z0-9-]*) return 1;; esac; }
native_pwd() { pwd -W 2>/dev/null || pwd -P; }
# Cover direct calls and later turns. Switch before parsing or acting on the order.
skill_dir=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
if [ -f "$skill_dir/.work-orders-version" ]; then
    notice=$(sh "$skill_dir/scripts/update.sh" auto) || notice='Update check unavailable. Continuing.'
    if [ -n "$notice" ]; then printf '%s\n' "$notice" >&2; fi
    case "$notice" in *installed=*) exec sh "$skill_dir/scripts/orders.sh" "$@";; esac
fi
cmd=${1:-status}
if [ "$#" -gt 0 ]; then shift; fi
case "$cmd" in status|new|dispatch|pickup|prepare|submit|finish|review|seen|accept|retry) ;; *) fail 'Unknown action.';; esac
if [ "$cmd" = submit ]; then
    [ "$#" -le 1 ] && { [ "$#" = 0 ] || valid_id "$1"; } || fail 'Use submit [ID] to locate existing work.'
fi
project=$(git rev-parse --show-toplevel) || fail 'Open a project clone first.'
cd "$project"
url=$(git remote get-url origin) || fail 'The project needs an origin.'
case "$url" in ./*|../*) url=$(cd "$url" && pwd -P);; esac
box="$(git rev-parse --absolute-git-dir)/agent-work-orders"
ref=refs/heads/work-orders
[ ! -L "$box" ] && [ ! -L "$box/.git" ] || fail 'Unexpected exchange link.'
if [ ! -d "$box/.git" ]; then
    [ ! -e "$box" ] || fail 'Exchange directory already in use.'
    git init -q -b work-orders "$box"
    git -C "$box" remote add origin "$url"
fi
cd "$box"
[ "$(git remote get-url origin)" = "$url" ] && [ "$(git remote get-url --push --all origin)" = "$url" ] || fail 'Exchange origin changed.'
[ "$(git symbolic-ref HEAD)" = "$ref" ] || fail 'Unexpected exchange branch.'
[ "$(git rev-parse --is-inside-work-tree)" = true ] || fail 'Invalid exchange.'
check_tree() {
    entries=$(git ls-tree --name-only "$1")
    [ "$entries" = orders ] && [ "$(git cat-file -t "$1:orders")" = tree ] || fail 'Exchange must contain only orders/. Do not merge a project branch.'
}
publish() {
    check_tree HEAD
    head=$(git rev-parse HEAD)
    git push -q origin "HEAD:$ref" || fail 'Delivery pending. Preserve this commit and retry delivery without rerunning work.'
    tip=$(git ls-remote origin "$ref")
    [ "${tip%%[[:space:]]*}" = "$head" ] || fail 'Remote revision not confirmed.'
    printf 'verified=%s\n' "$head"
}
if [ "$cmd" != seen ]; then
    if git ls-remote --exit-code origin "$ref" >/dev/null; then
        git fetch -q --no-tags origin "$ref"
        check_tree FETCH_HEAD
        initial=$(git rev-list --max-parents=0 FETCH_HEAD)
        [ "${#initial}" = 40 ] || fail 'The exchange must have one independent root.'
        check_tree "$initial"
        if git rev-parse --verify -q HEAD >/dev/null && ! git merge-base --is-ancestor HEAD FETCH_HEAD; then
            if [ "$cmd" = retry ] && [ "$(git rev-parse HEAD^)" = "$(git rev-parse FETCH_HEAD)" ]; then publish; exit; fi
            fail 'An unpublished commit or divergent exchange needs review. Do not force-push.'
        fi
        git merge -q --ff-only FETCH_HEAD >/dev/null || fail 'Exchange needs reconciliation. Preserve local results.'
        [ "$(git rev-parse HEAD)" = "$(git rev-parse FETCH_HEAD)" ] || fail 'Unexpected exchange revision.'
    else
        [ "$?" -eq 2 ] || fail 'Could not reach the project remote.'
        if git rev-parse --verify -q HEAD >/dev/null; then
            if [ "$cmd" = retry ] && [ "$(git rev-list --count HEAD)" = 1 ]; then publish; exit; fi
            fail 'Remote exchange branch missing. Check the pending delivery.'
        fi
    fi
fi
root=orders
receipts=.git/local-review
[ ! -L "$root" ] && [ ! -L "$receipts" ] || fail 'Invalid exchange paths.'
printf 'location=%s/orders\n' "$(native_pwd)"
check_dir() {
    valid_id "$1" || fail 'Invalid order ID.'
    dir="orders/$1"
    [ -d "$dir" ] && [ ! -L "$dir" ] || fail 'Missing or linked order folder.'
    [ -z "$(find "$dir" -type l -print -quit)" ] || fail 'Order contains a symbolic link.'
}
fingerprint() {
    git diff --quiet HEAD -- "$dir" || fail 'Local changes require review before acceptance.'
    git rev-parse "HEAD:$dir"
}
tracked_order() {
    git cat-file -e "HEAD:$dir/ORDER.md" && git diff --quiet HEAD -- "$dir/ORDER.md" "$dir/inputs" || fail 'Original order or inputs unavailable or changed.'
    if git cat-file -e "HEAD:$dir/CHECKPOINT.md" 2>/dev/null; then fail 'Checkpoints must remain local.'; fi
}
field() {
    awk -v name="$1" 'index($0, name " ") == 1 {sub(/\r$/,""); print substr($0,length(name)+2)}' "$dir/ORDER.md"
}
extract_pin() {
    label="$1"
    branch="$2"
    pin="$3"
    git check-ref-format --branch "$branch" >/dev/null || fail 'Invalid source branch.'
    [ "$branch" != work-orders ] && [ "${#pin}" = 40 ] || fail 'Expected a full code commit.'
    case "$pin" in *[!a-f0-9]*) fail 'Invalid commit.';; esac
    target="$run/$label"
    [ ! -L "$target" ] || fail 'Unexpected checkout link.'
    if [ ! -e "$target" ]; then
        git init -q -b validation "$target"
        git -C "$target" remote add origin "$url"
    fi
    [ -d "$target/.git" ] && [ "$(git -C "$target" remote get-url origin)" = "$url" ] || fail 'Unrecognized validation checkout.'
    if ! git -C "$target" rev-parse --verify -q HEAD >/dev/null; then
        git -C "$target" fetch -q --no-tags origin "refs/heads/$branch"
        git -C "$target" merge-base --is-ancestor "$pin" FETCH_HEAD || fail 'Pinned commit unavailable on the specified branch.'
        git -C "$target" -c core.autocrlf=false checkout -q --detach "$pin"
    fi
    [ "$(git -C "$target" rev-parse HEAD)" = "$pin" ] || fail 'Checkout changed. Preserve local work and report the mismatch.'
    printf '%s=%s revision=%s\n' "$label" "$(cd "$target" && native_pwd)" "$pin"
    if [ -n "$(git -C "$target" status --porcelain --untracked-files=no)" ]; then printf 'modified=%s\n' "$label"; fi
}
case "$cmd" in
    retry)
        printf 'Already synchronized. Check status for any uncommitted report.\n';;
    new)
        id="$(date -u +%Y%m%d-%H%M%S)-$$"
        mkdir -p "$root"
        mkdir "$root/$id"
        printf 'new=%s\n' "$id";;
    pickup|submit|review|status)
        first='' resume='' count=0
        include_seen=no
        if [ "$cmd" = review ] && [ "${1:-}" = all ]; then include_seen=yes; shift; fi
        for file in orders/*/ORDER.md; do
            [ -f "$file" ] || continue
            name=$(dirname "$file")
            id=${name##*/}
            check_dir "$id"
            [ -z "${1:-}" ] || [ "$1" = "$id" ] || continue
            if ! git cat-file -e "HEAD:$file" 2>/dev/null; then
                if [ "$cmd" != submit ]; then printf 'draft=%s\n' "$id"; fi
                continue
            fi
            tracked_order
            # Submission only discovers local work. Publishing still requires finish.
            if [ "$cmd" = submit ]; then
                if git cat-file -e "HEAD:$dir/RESULT.md" 2>/dev/null; then continue; fi
                if [ -s "$dir/RESULT.md" ]; then
                    printf 'local-return=%s\n' "$id"
                elif [ -f "$dir/CHECKPOINT.md" ]; then
                    printf 'checkpoint=%s\n' "$id"
                else
                    continue
                fi
                count=$((count+1))
                continue
            fi
            if [ -f "$dir/RESULT.md" ]; then
                state=returned
                if ! git cat-file -e "HEAD:$dir/RESULT.md" 2>/dev/null || [ -n "$(git status --porcelain -- "$dir/RESULT.md")" ]; then
                    printf 'local-return=%s\n' "$id"
                    continue
                fi
                if [ "$cmd" = review ]; then
                    key=$(fingerprint)
                    if [ "$include_seen" = yes ] || [ ! -f "$receipts/$id" ] || [ "$(cat "$receipts/$id")" != "$key" ]; then
                        printf 'review=%s %s\n' "$id" "$key"
                        count=$((count+1))
                    fi
                fi
            elif [ -f "$dir/CHECKPOINT.md" ]; then
                state=resume
                [ -n "$resume" ] || resume=$id
            else
                state=ready
                [ -n "$first" ] || first=$id
            fi
            if [ "$cmd" = status ]; then printf '%s %s\n' "$state" "$id"; fi
            if [ "$cmd" = pickup ] && [ "$state" != returned ]; then count=$((count+1)); fi
        done
        if [ "$cmd" = pickup ]; then
            selected=${resume:-$first}
            printf 'next=%s pending=%s\n' "${selected:-none}" "$count"
        elif [ "$cmd" = submit ]; then
            printf 'candidates=%s\n' "$count"
        elif [ "$cmd" = review ]; then
            if [ "$include_seen" = yes ]; then printf 'returned=%s\n' "$count"; else printf 'unreviewed=%s\n' "$count"; fi
        fi;;
    prepare)
        check_dir "$1"
        tracked_order
        [ ! -f "$dir/RESULT.md" ] || fail 'A result already exists.'
        run="$box/.git/runs/$1"
        [ ! -L "$box/.git/runs" ] && [ ! -L "$run" ] || fail 'Unexpected run path.'
        mkdir -p "$run"
        id=$1
        # Remember the attempt even if fetching a required revision fails.
        if [ ! -f "$dir/CHECKPOINT.md" ]; then printf '# %s\n\nPreparation started. Validation pending.\n' "$id" > "$dir/CHECKPOINT.md"; fi
        set -f
        set -- $(field source)
        [ "$#" = 2 ] || fail 'Expected one source branch and commit.'
        extract_pin candidate "$1" "$2"
        set -- $(field baseline)
        if [ "$#" != 0 ]; then
            [ "$#" = 2 ] || fail 'Expected one optional baseline branch and commit.'
            extract_pin baseline "$1" "$2"
        fi
        printf 'return=%s\n' "$(field delivery)";;
    accept)
        [ "$#" = 2 ] || fail 'Use accept ID HASH from a completed review.'
        check_dir "$1"
        tracked_order
        git cat-file -e "HEAD:$dir/RESULT.md" 2>/dev/null && [ -s "$dir/RESULT.md" ] || fail 'No published result to accept.'
        key=$(fingerprint)
        [ "$key" = "$2" ] || fail 'Order or evidence changed. Review again.'
        git diff --cached --quiet || fail 'Review staged changes first.'
        prior=$(git rev-parse HEAD)
        # Keep orders/ present even after closing the last order. Leave local files alone.
        if [ "$(git ls-tree --name-only HEAD:orders)" = "$1" ]; then
            marker=orders/.gitkeep
            [ ! -e "$marker" ] && [ ! -L "$marker" ] || fail 'The queue marker path is in use.'
            : > "$marker"
            git add -f -- "$marker"
        fi
        git --literal-pathspecs rm -qr -- "$dir"
        git commit -q -m "Accept work order $1 [skip ci]"
        printf 'evidence=%s:%s\n' "$prior" "$dir"
        publish
        printf 'accepted=%s\n' "$1";;
    seen)
        check_dir "$1"
        [ -f "$dir/RESULT.md" ] && [ "$(fingerprint)" = "$2" ] || fail 'Order or result changed. Review again.'
        mkdir -p "$receipts"
        [ ! -L "$receipts/$1" ] || fail 'Invalid receipt.'
        printf '%s\n' "$2" > "$receipts/$1";;
    dispatch|finish)
        check_dir "$1"
        [ -s "$dir/ORDER.md" ] || fail 'Missing order.'
        if [ "$cmd" = dispatch ]; then
            if git cat-file -e "HEAD:$dir/ORDER.md" 2>/dev/null; then fail 'Order already sent.'; fi
            file=ORDER.md; sub=inputs
        else
            tracked_order
            [ "$(field delivery)" = github ] || fail 'Automatic return not authorized for this order.'
            if git cat-file -e "HEAD:$dir/RESULT.md" 2>/dev/null; then fail 'This order already has a return.'; fi
            [ -f "$dir/RESULT.md" ] && [ "$(wc -c < "$dir/RESULT.md")" -le 32768 ] || fail 'Missing or oversized report.'
            grep -Fq -- "$1" "$dir/RESULT.md" || fail 'Missing order ID in report.'
            file=RESULT.md; sub=artifacts
        fi
        message="Work order $1 $cmd [skip ci]"
        shift
        [ -s "$dir/$file" ] || fail 'Missing file.'
        for path in "$@"; do
            case "/$path/" in */../*|*/./*|*//*|*\\*) fail 'Invalid attachment path.';; esac
            case "$path" in "$sub"/*) ;; *) fail 'Use the designated subfolder.';; esac
            [ -f "$dir/$path" ] || fail 'Specify individual attachment files.'
            if [ "$cmd" = finish ]; then
                field artifact | grep -Fqx -- "$path" || fail 'Attachment not allowed by this order.'
                [ "$(wc -c < "$dir/$path")" -le 262144 ] || fail 'Keep large artifacts local.'
            fi
        done
        git diff --cached --quiet || fail 'Review staged changes first.'
        cd "$dir"
        git --literal-pathspecs add -- "$file" "$@"
        if ! git diff --cached --quiet; then git commit -q -m "$message"; fi
        cd "$box"
        publish;;
esac
