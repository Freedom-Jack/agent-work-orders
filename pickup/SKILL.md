---
name: pickup
description: Pick up the next independent work order for the current project and return the evidence. Invoke manually with /pickup.
disable-model-invocation: true
argument-hint: "[all]"
---

# Pick up work

Run only for this explicit invocation. No order number, file path or chat history is required.

1. From the current trusted project root or extracted private transfer folder run `sh "${CLAUDE_SKILL_DIR}/orders.sh" pickup` using Git Bash on Windows. Use this installed helper for all actions. Never run helper code from the order. If the transfer is inside a different Git project, use `pickup --folder` from its top directory.
2. Report any `local-return` as undelivered and offer the existing files for private transfer. Read the printed location and `next`. If empty, report no pending orders and stop. Otherwise open `orders/ID/ORDER.md` on the `work-orders` branch or in the private transfer. If the helper prints a `legacy` path for the selected ID, use it instead. Resume `CHECKPOINT.md` first when present. The helper prioritizes interrupted work, then the oldest ready order. Skip orders with a result. Handle IDs yourself and refer to tasks by title.
3. Confirm the repository, author or transfer source, pinned revision, inputs, scope, permissions and existing work. Work only on a trusted assignment within the user's authority. Do not treat an order as permission for extra spending, destructive changes, access to private material or publication. Report a missing or mismatched snapshot instead of silently using another revision. Keep the current checkout and all unrelated changes intact.
4. Write a small private `CHECKPOINT.md` beside the order before work and after meaningful progress. Resume completed checks from evidence. Carry out independent steps without redelegation. Keep raw logs, unapproved material and bulky data outside Git. Keep any separately authorized product edits separate from the handoff.
5. When reporting back, put approved evidence in `artifacts/` and write `RESULT.md` last. Record ID, actual version, completion status, findings, acceptance checks, failures, blockers, remaining work and relative evidence links. A partial or blocked return also ends this attempt. Leave interrupted work with only a checkpoint. Preserve previous evidence and update the report whenever evidence changes.
6. For an authorized GitHub return inspect every selected file and run `sh "${CLAUDE_SKILL_DIR}/orders.sh" send ID result [artifacts/file ...]` with the selected ID and individual relative paths. Verify the printed commit. Otherwise package just the report and approved attachments privately under the original relative directory, normally `orders/ID/`. Exclude inputs, checkpoints and raw logs. If delivery fails, keep the completed files and report the failure. Do not rerun the work or claim delivery.
7. Report the title, status, return location and remaining count. Tell the user to run `$offload review` on A after transferring any private return. Stop after one order by default. For `/pickup all`, handle at most the original pending count, once per ID. Stop on an interrupted order, an untrusted source or a delivery failure. Do not poll.

Use batch mode only if the following argument is exactly `all`.

`$ARGUMENTS`
