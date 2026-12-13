# Agent Work Orders

Write a task now. Let another agent pick it up later.

Agent Work Orders gives each task its own folder in the project you are working on. The `offload` skill for Codex writes the instructions and helps review the return. Another agent can pick up the order hours later on a different machine using only the files and its usual tools.

## One folder per task

```text
work-orders/
  2026-01-15-log-review/
    ORDER.md      Written by the primary agent
    inputs/       Optional files supplied with the order
    RESULT.md     Written by the worker when it reports back
    artifacts/    Optional evidence, tables and analysis from the worker
```

Only `ORDER.md` is required to start. Existing plans in `docs/` stay in place and can be cited in the order. This repository distributes the skill. Your work orders stay with your own project.

## Try a round trip

1. **On computer A**, send Codex `$offload once Group duplicate failures across the archived test logs and return a count per cause.` If the task qualifies, Codex writes an order with the target revision, inputs, scope, acceptance checks and return instructions. Use the ID it gives you.
2. **Transfer the order** through an approved project branch on GitHub or copy the folder privately. Make sure the worker has the referenced code and inputs. The primary can continue other work immediately.
3. **On computer B**, tell your agent, for example, `Read work-orders/2026-01-15-log-review/ORDER.md and carry it out. Follow its return instructions.` It writes `RESULT.md` and might attach `artifacts/counts.csv`. It needs no skill installation.
4. **Back on computer A**, fetch the approved return or copy it into the same folder. Send Codex `$offload review 2026-01-15-log-review`. It checks the version, evidence and gaps before accepting the result.

You start the worker and bring the results back. There is no background process, polling, automatic upload or remote execution.

Anyone with access to a repository can read its committed orders. Keep secrets, private data and raw logs outside Git. Share only reviewed files. Use private transfer for sensitive inputs and large datasets. Keep product changes in their own commits.

## Install

Copy the `offload` folder into `$HOME/.agents/skills/` on the primary machine. Keep one copy per installation. The worker needs no installation.

## Choose a conversation

Select **Offload** in Codex or mention `$offload` explicitly. Every new chat and project starts with handoffs off.

| Request | Effect |
| --- | --- |
| `$offload on` or `$offload` | Apply the policy here, including later requests in this chat and project. |
| `$offload once Group duplicate failures in last month's test reports.` | Apply the policy to one task. |
| `$offload review <id>` | Review one return without enabling new handoffs. |
| `$offload off` | Stop for this chat. Keep existing work orders. |
| `$offload show` | Check this chat's choice and the shared defaults. |
| `$offload set worker to Computer B / Gemini CLI` | Update the shared worker label without activating handoffs. |

Codex [disables implicit invocation](https://learn.chatgpt.com/docs/build-skills#optional-metadata) for this skill. The choice to continue lives in conversation context. If that context is lost, select the skill again.

## What gets handed off

Keep consequential work and decisions with the primary, regardless of cost. Delegate independent secondary work only when preparing the order and checking the result will save meaningful primary-model tokens. Keep all required tests and acceptance criteria.

For example, run a full suite locally when it returns a short summary. If thousands of historical failures also need grouping, the other agent can handle that analysis while the primary continues development.

Edit [settings.toml](offload/settings.toml) to change role labels and decision rules across projects. `enabled = false` prevents handoffs everywhere. Setting it to `true` still requires an explicit request in each chat. Labels do not select models or start remote work.
