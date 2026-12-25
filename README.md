# Agent Work Orders

One explicitly invoked skill for asynchronous handoffs between GitHub project clones. The primary keeps important decisions and delegates independent work when reading and interpreting the evidence would consume substantial context.

Dispatch is complete once GitHub confirms delivery to the project queue. Orders have no named recipient. Any authorized person or agent can fulfill one. Review the returned evidence against the order ID, pinned revisions and acceptance criteria.

| Step | Example | Effect |
| --- | --- | --- |
| 1. Dispatch | `$work-orders` | Find suitable work from this project and send it once. No task description required. |
| 2. Pick up | `$work-orders pickup` | Start or resume work immediately. Automatically return completed results. |
| 3. Submit if needed | `$work-orders submit` | Return existing results after a discussion or interruption, even from a new chat in the same clone. |
| 4. Review | `$work-orders review` | Reassess the project, review new returns, close accepted orders and continue authorized work. |

The examples use Codex syntax. In Claude Code, use `/work-orders` with the same arguments. Both clients support all actions. The user starts each session. No watcher, additional repository, hook, manual file transfer or background agent is needed.

## Install once per machine

Use Git 2.28+, a POSIX shell (Git Bash on Windows), a configured Git identity and push access to the project. Clone this distribution **outside** your project and choose the installer for your client.

```sh
git clone --depth 1 https://github.com/Freedom-Jack/agent-work-orders.git
cd agent-work-orders
sh install.sh claude
```

For Codex use `sh install.sh codex` instead. The installer places one `work-orders` directory in the client's skills directory. Defaults are `~/.claude/skills` and `~/.agents/skills`. Explicit `CLAUDE_CONFIG_DIR` or `CODEX_HOME` takes precedence. The installer preserves `settings.toml` and backs up recognized previous installations outside the skills directory.

Open a fresh session in a trusted project clone with the intended GitHub `origin`. Grant normal tool permissions as required by your client. A first-time sign-in or tool approval can still require attention. The skill cannot start another machine or bypass permissions.

## Automatic updates

**Upgrading from a version without automatic updates?** Run this once in the existing **agent-work-orders** clone on each machine that uses an installed copy. For Codex substitute `codex` for `claude`. Open a new session afterward.

```sh
git pull --ff-only && sh install.sh claude
```

On the first use each local day the installed skill checks [this repository's main branch](https://github.com/Freedom-Jack/agent-work-orders/tree/main). All projects using the same installation share the check. There is no background process. The original distribution clone is no longer needed. An update downloads the new revision, checks its history, required files and shell syntax, keeps your settings and switches the installation. The project remote and its orders are separate.

- Use `/work-orders update` or `$work-orders update` to check again immediately. An offline or failed daily check leaves the installed version available and tries again on the next day of use.
- Use `/work-orders rollback` or `$work-orders rollback` to restore the previous managed version offline, retaining your current settings. Automatic checks skip the reverted revision until a newer revision appears. Explicit `update` can reinstall it.
- The installation records its revision in `.work-orders-version`. Check state and backups live in `work-orders-updates/` and `work-orders-backups/` under the client home. The first upgrade from a legacy copy saves a manual backup. Automatic rollback is available after the first managed upgrade.
- Self-updates require network access to GitHub and write access to the client home. Only install if you trust future changes on main. Local edits outside `settings.toml` stop replacement. Unmanaged source directories and development links are left alone. Run `sh tests/update.sh` from this distribution for an offline test with temporary client homes.

## Everyday use

- The bare command and `once` do the same thing. Check the project and queue, then send suitable, authorized work. If nothing qualifies, explain why. Use `once TASK` to narrow the assignment. A one-time dispatch preserves any existing `on` or `off` choice.
- `on` enables ongoing routing for this conversation in this project. The first `on` checks unread returns without starting a new work cycle. The primary considers related tasks together as work progresses. `off` stops ongoing routing. Other conversations and projects start inactive.
- `show` displays the settings and queue. `set` edits [settings.toml](work-orders/settings.toml) for this installation. The optional `primary` label describes the local dispatcher. Updates preserve older settings, but the skill ignores legacy `worker` labels in settings and orders.
- `pickup` handles one order, preferring interrupted work. `pickup all` processes the queue sequentially. If a permission or quota decision is needed, the worker completes independent checks, saves a local checkpoint and leaves the order open. Answer in the current conversation or resume with `pickup` from the same clone. Use one worker per project at a time. There is no distributed lock.
- [Submit](work-orders/references/submit.md) is optional after a normal run. To end an attempt early, `submit` returns the current evidence as partial or blocked. It never starts fresh work or repeats tests. It still requires the original upload authorization. If several attempts are open, identify the intended one by title.
- `review` checks unread returns. The primary first reassesses the user's goal and current gaps, then weighs the findings against that assessment. An explicit `review` or `review all` resumes authorized work even with dispatch off or after a cycle pause. Add “review only” to limit the action to review and closure. Completing an assignment and accepting the product are separate decisions.
- Once the primary accepts the work, the skill removes its entire tracked order directory from the current branch and verifies the push. It provides a link to the prior commit for access to reports and artifacts. Partial or unresolved work stays in place. Previously read reports reappear on change or with `review all`. A worker cannot close an order by marking its own report complete.

## What goes where

The helper creates a separate Git repository under the clone's Git directory. It pushes only the independent `work-orders` branch of the same GitHub remote. Its root contains only `orders/`.

```text
orders/<id>/
  ORDER.md
  inputs/       optional reference files
  RESULT.md     worker summary
  artifacts/    individually permitted evidence
```

Write `ORDER.md` so someone new to the project can tell what to do, where to start and what to return without reading the original chat or reconstructing project history. Include the necessary inputs, constraints and acceptance criteria. Leave the worker free to choose how to proceed within those limits.

[Dispatch](work-orders/references/dispatch.md) reuses existing code branches. The candidate and optional baseline can both be pinned to different commits reachable from one branch. Only order-specific inputs, reports and selected artifacts belong in the exchange. [Pickup](work-orders/references/pickup.md) prepares isolated copies. The original checkout and staging area stay in place. Checkpoints, raw data and [review](work-orders/references/review.md) receipts stay local. Never merge the exchange into a development branch.

**All branches of a public repository are public.** Use this workflow only for material approved for that repository. The worker inspects the report and attachments for sensitive data. The helper limits paths and sizes, not the meaning of file contents. Both automatic and explicit return require `delivery github` in a trusted order. The report is limited to 32 KiB and each explicitly named artifact to 256 KiB. Unapproved files stay local. A verified push completes delivery. Interrupted work resumes locally. A delivered partial or blocked report closes that attempt. Resolve any failed push before starting the same work again.
