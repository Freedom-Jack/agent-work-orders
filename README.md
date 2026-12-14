# Agent Work Orders

Hand off a task between two machines without copying a prompt, remembering a task number or keeping both agents online.

| Where | What you type | What happens |
| --- | --- | --- |
| Computer A · Codex | `$offload` | Enable delegation in this conversation. Continue working normally. |
| Computer B · Claude Code | `/pickup` | Resume an interrupted task or start the oldest waiting one. Return a report and selected evidence. |
| Computer A · Codex | `$offload review` | Find new reports, check them against the orders and surface decisions. |

Both machines open the same project, even on different development branches. The agents resolve the branch, paths and IDs. You start each side. There is no watcher, server, shared chat or background model call.

## Install once per machine

Use Git 2.28 or newer and a POSIX shell. On Windows use Git Bash. Clone this distribution once outside your project and enter it.

```sh
git clone --depth 1 https://github.com/Freedom-Jack/agent-work-orders.git
cd agent-work-orders
```

**A** runs `sh orders.sh install offload` to install in `~/.agents/skills/offload/`.

**B** runs `sh orders.sh install pickup` to install in `~/.claude/skills/pickup/`.

Open each client in its own clone of the project. Both clones need the same trusted `origin`. For Git delivery, configure Git authorship and grant both machines access to the exchange branch. If the client does not show the command, start a fresh session.

For a manual install, copy the chosen skill folder to its destination and place the top-level `orders.sh` next to its `SKILL.md`. To upgrade, update those files and any `agents/` metadata. Preserve your own `settings.toml`. The installer refuses to overwrite an existing installation.

## First run

1. On A, try `$offload once Group duplicate failures in the archived CI reports. Return counts and representative cases.` Specify what may be shared. For example, authorize the project's work-orders branch for the order and reviewed aggregate counts only. Ensure B can access the target revision and inputs.
2. On B, type `/pickup`. The worker reads the instructions, checks the target and carries out the work. It can return a report and selected files through the agreed channel. If interrupted, run `/pickup` again. For a batch, `/pickup all` processes up to the initial pending count.
3. On A, type `$offload review` when ready. Each new report gets a verdict. Reviewed reports stay out of the next review on this clone. A changed report surfaces again. A read receipt records review, independent of whether the primary accepts the work.

A full regression can be cheap when the primary reads a short summary. Examining thousands of failures can be expensive. The primary keeps important decisions, critical development and anything needed immediately. It hands off independent work when the expected token savings justify preparing the order and reviewing the evidence. Required coverage stays intact.

## Where the files live

Each project uses its own `work-orders` branch. Every new assignment lives in `orders/<id>/` on that branch. On each machine a small independent Git repository under the clone's Git directory holds this exchange. Sending and receiving leave the development branch, index, source files and `docs/` alone. The public repository you installed from never receives your tasks.

```text
orders/
  <automatic-id>/
    ORDER.md         primary's instructions and pinned target
    inputs/          optional approved inputs
    CHECKPOINT.md    local progress on B
    RESULT.md        worker's report
    artifacts/       optional tables, analysis or evidence
```

The ID is for the tools. The primary writes the order once. A checkpoint takes precedence over fresh tasks. A returned report closes the attempt, including a blocked or partial attempt. Look at the result before deciding on follow-up work. Keep one worker per project in this version. Change the report when revising evidence.

Anyone who can read the project repository can read its `work-orders` branch. Keep secrets, personal data, raw logs and private snapshots out of Git. Only share trusted, reviewed files with explicit permission. The helper stages named attachments, verifies the remote head and never force-pushes. A failed delivery leaves local files intact.

## Private or offline transfer

A can send a ZIP containing just `orders/<id>/ORDER.md` and any approved inputs under `orders/<id>/inputs/`. On B, extract it into a separate directory and open the directory containing `orders/` in Claude Code. Type `/pickup`. Return `orders/<id>/RESULT.md` and linked files under `orders/<id>/artifacts/`. On A, place them beside the original order and run `$offload review` from the transfer root. Keep the original order and inputs.

Update both skills together. The new helper can finish existing assignments under `.work-orders/` and read older ZIPs under `work-orders/`. It keeps each return beside its original order and stops if the same ID appears in multiple directories.

## Controls

- `$offload on` or `$offload` applies to this project and conversation. A new chat starts inactive. Re-enable after context loss.
- `$offload off` stops new delegation. Pending orders remain.
- `$offload once ...` applies to one request. `$offload review` checks returns without enabling delegation.
- `$offload show` displays the chat choice, defaults and queue. `$offload set ...` changes shared settings only on explicit request.
- [settings.toml](offload/settings.toml) controls labels, availability and the decision policy. Labels do not select models or install skills.

The command names use [Codex explicit skills](https://learn.chatgpt.com/docs/build-skills#optional-metadata) and [Claude Code manual invocation](https://code.claude.com/docs/en/skills). Host permissions still apply.
