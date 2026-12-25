# Dispatch

A supplied task sets the scope. For a bare invocation or `once` without a task, use the user's goal, current handoff or backlog, recent commits and working tree. Send eligible, authorized work in this invocation once ready. If nothing qualifies, send nothing. For a standalone request, explain why. Ask only for a decision that would change scope, cost or authority.

1. Read [settings](../settings.toml) before routing. Missing or invalid settings or `enabled = false` disable new orders. Apply `policy.keep` first. Keep architecture, core work, critical debugging, high-impact judgments and final acceptance with the primary.

   - Choose by impact on the user's goal before comparing delegation costs. Identify the deliverable or decision the work advances. Preserve required tests and acceptance criteria. Availability, ease of measurement and worker suggestions alone never justify work.
   - Send a follow-up only if you can explain what is still missing and how the result could change a decision or fulfill a requirement. For repeated checks, reconsider the approach, weigh the new information against work displaced and define when to stop. A new revision alone need not invalidate evidence.
   - Credit completed checks. Run the smallest useful local checks for the next primary decision, investigate critical issues locally and track required coverage through verification.
   - Group independent regression, compatibility, repeated verification or preparation work sharing a revision and criteria. Compare the cumulative primary context cost with briefing, handoff and review. Delegate eligible work when savings are substantial. Avoid fixed token thresholds and one order per small check.
2. Run `status`. Before choosing a package, check for overlapping scope and targets even under different titles. Reuse checkpoints. Never duplicate a running assignment. Reuse the project's existing branches and pin the exact commits. A single branch can contain both the candidate and a prior baseline. Verify that each commit is reachable. Never create a branch per version or order just for transport. If code is unpublished, use an authorized existing development branch and respect publication limits. Keep code and test fixtures in Git, and avoid duplicate source archives.
3. Once the inputs are stable and GitHub delivery is authorized, run `new` and write `ORDER.md` in the returned ID directory.

   - Write for someone unfamiliar with the project and your conversation. Include the title, ID, goal, scope, limits, entry point and inputs. Omit the assignee and any assumptions about their machine, client or model. State actual task prerequisites when relevant. Summarize only the facts, prior checkpoints and remaining work needed to start. Point directly to relevant files or sections so the reader can start without reconstructing project history.
   - State the deliverable or decision, acceptance criteria and expected evidence. Leave room for contrary findings. Omit speculative explanations and preferred solutions unless they are part of the task. Leave methods, sequencing and additional reading to the worker within the task's requirements and applicable constraints.
   - Name exact allowed return files. Require a concise, repository-safe `RESULT.md`. Include these standalone lines inside a plain fenced block, replacing the placeholders.

```text
source BRANCH FULL_COMMIT
baseline BRANCH BASELINE_COMMIT
delivery github
artifact artifacts/coverage.csv
```

   Use one `source` line with a full lowercase 40-character commit. Omit `baseline` unless comparing revisions. The same branch name can appear on both lines. Include `delivery github` only when automatic return to the same project is authorized. Include zero or more `artifact` lines, one per approved optional file. Never embed secrets or private paths. Use `inputs/` only for small approved reference material. Avoid dependencies on local archives.
4. Before sending, check that `ORDER.md` alone makes clear what to do, where to start and what to return. Check the order and every selected file, then run `dispatch ID [inputs/file ...]` with exact relative paths. Check the verified commit. If the target or return cannot be shared, surface the specific obstacle and continue independent work.
5. Report the title and verified commit or the delivery obstacle. Verified delivery to the queue completes dispatch. Do not infer pickup or completion, wait for acknowledgment or prescribe how to collect the order. For a standalone dispatch, stop here. Otherwise continue the requested primary work without monitoring or redoing pending tasks. Resolve missing required evidence before the decision that depends on it.
