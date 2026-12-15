#!/bin/sh
# One shared skill. Adapt invocation metadata to the selected client.
set -eu
fail() { printf '%s\n' "$*" >&2; exit 1; }
src=$(cd "$(dirname "$0")/work-orders" && pwd -P)
case "${1:-}" in
    codex) home=${CODEX_HOME:-"$HOME/.agents"}; old=offload; known=8edb2f8e4d3b879610cd8dfa1953302ba49b3f19;;
    claude) home=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}; old=pickup; known=c1bccdf17cc0c7bc56823b2d990367f21ce07330;;
    *) fail 'Run sh install.sh codex or sh install.sh claude.';;
esac
dest="$home/skills/work-orders"
legacy="$home/skills/$old"
backup="$home/work-orders-backups/$(date -u +%Y%m%d-%H%M%S)-$$"
mkdir -p "$home/skills"
[ ! -L "$dest" ] || fail 'Update the linked installation at its source.'
if [ -e "$dest" ]; then
    [ -f "$dest/SKILL.md" ] && grep -q '^name: work-orders' "$dest/SKILL.md" || fail 'Destination already in use.'
    [ "$(cd "$dest" && pwd -P)" != "$src" ] || fail 'Install from a separate copy of the distribution.'
    mkdir -p "$backup"
    mv "$dest" "$backup/work-orders"
fi
if [ -f "$legacy/SKILL.md" ] && [ ! -L "$legacy" ]; then
    if [ "$(tr -d '\r' < "$legacy/SKILL.md" | git hash-object --stdin)" = "$known" ]; then
        mkdir -p "$backup"
        mv "$legacy" "$backup/$old"
    else
        printf 'Custom %s left in place. Check it before retiring it.\n' "$old"
    fi
fi
mkdir "$dest"
cp -R "$src/." "$dest/"
if [ "$1" = claude ]; then
    awk 'NR==2 {print "disable-model-invocation: true"; print "argument-hint: \"[once | on | off | pickup | submit | review | show | set]\""} {print}' "$src/SKILL.md" > "$dest/SKILL.md"
    printf '\nInstalled directory: `${CLAUDE_SKILL_DIR}`\nRequested action: `$ARGUMENTS`\n' >> "$dest/SKILL.md"
fi
for previous in "$backup/work-orders" "$backup/$old"; do
    if [ -f "$previous/settings.toml" ]; then
        cp "$previous/settings.toml" "$dest/settings.toml"
        break
    fi
done
if [ -d "$backup" ]; then printf 'Previous installation saved in %s\n' "$backup"; fi
printf 'Installed %s. Open a fresh session.\n' "$dest"
