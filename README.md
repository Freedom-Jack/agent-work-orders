# Agent Work Orders

One explicitly invoked skill for asynchronous handoffs between GitHub project clones. The primary keeps important decisions and delegates independent work when reading and interpreting the evidence would consume substantial context.

| Step | Example | Effect |
| --- | --- | --- |
| 1. In the project on A | `$work-orders` | Enable dispatch for the current Codex conversation and project. Keep working. |
| 2. In the same project on B | `/work-orders pickup` | Find a pending order, fetch pinned code, resume or run the checks, and automatically push the authorized return. |
| 3. Back on A | `$work-orders review` | Verify new results, remove accepted orders and keep unresolved work. |

Use `$work-orders` in Codex and `/work-orders` in Claude Code. Both clients support all actions. The user starts each session. No watcher, additional repository, hook, manual file transfer or background agent is needed.

## Install once per machine

Use Git 2.28+, a POSIX shell (Git Bash on Windows), a configured Git identity and push access to the project. Clone this distribution **outside** your project and choose the installer for your client.

```sh
git clone --depth 1 https://github.com/Freedom-Jack/agent-work-orders.git
cd agent-work-orders
sh install.sh claude
```

For Codex use `sh install.sh codex` instead. The installer places one `work-orders` directory in the client's skills directory. Defaults are `~/.claude/skills` and `~/.agents/skills`. Explicit `CLAUDE_CONFIG_DIR` or `CODEX_HOME` takes precedence. For updates, run `git pull --ff-only` in this distribution and rerun the installer. It preserves settings and backs up recognized previous installations outside the skills directory. Check custom or linked installations manually.

Open a fresh session in a trusted project clone with the intended GitHub `origin`. Grant normal tool permissions as required by your client. A first-time sign-in or tool approval can still require attention. The skill cannot start another machine or bypass permissions.

## Everyday use

- `on` enables routing here, `off` stops it, and `once TASK` applies to one task. Other conversations and projects start inactive.
- `show` displays the settings and queue. `set` edits [settings.toml](work-orders/settings.toml) for this installation. For example, `$work-orders set worker to Computer B / Claude Code`. Labels describe the machines. Choose the actual model in your client.
- `pickup` handles one order, preferring interrupted work. `pickup all` processes the queue sequentially. Use one worker per project at a time. There is no distributed lock.
- `review` checks new returns. Once the primary accepts the work, the skill removes its entire tracked order directory from the current branch and verifies the push. It provides a link to the prior commit for access to reports and artifacts. Partial or unresolved work stays in place. Previously read reports reappear on change or with `review all`. A worker cannot close an order by marking its own report complete.

## What goes where

The helper creates a separate Git repository under the clone's Git directory. It pushes only the independent `work-orders` branch of the same GitHub remote. Its root contains only `orders/`.

```text
orders/<id>/
  ORDER.md
  inputs/       optional reference files
  RESULT.md     worker summary
  artifacts/    individually permitted evidence
```

[Dispatch](work-orders/references/dispatch.md) reuses existing code branches. The candidate and optional baseline can both be pinned to different commits reachable from one branch. Only order-specific inputs, reports and selected artifacts belong in the exchange. [Pickup](work-orders/references/pickup.md) prepares isolated copies. The original checkout and staging area stay in place. Checkpoints, raw data and [review](work-orders/references/review.md) receipts stay local. Never merge the exchange into a development branch.

**All branches of a public repository are public.** Use this workflow only for material approved for that repository. The worker inspects the report and attachments for sensitive data. The helper limits paths and sizes, not the meaning of file contents. Automatic return requires `delivery github` in a trusted order. The report is limited to 32 KiB and each explicitly named artifact to 256 KiB. Unapproved files stay local. A verified push completes delivery. Interrupted work resumes locally. A delivered partial or blocked report closes that attempt. Resolve any failed push before starting the same work again.
