# Review returns and continue the project

## Determine intent

Explicit `review` or `review all` resumes the current project in every mode, even with dispatch off. Start a new cycle if waiting for this request. Keep a running cycle's deadline and all separate approval requirements. Respect “只审查”, “review only”, pauses and other limits. The automatic check during `on` never starts a cycle.

## Before reading returns

Once per batch, recover the user's original goal, later changes, success criteria and constraints. Check the working tree, plan and any handoff for what recent rounds actually achieved toward that outcome. Reconsider inherited priorities. Without these returns, which gap matters most and what would you do next, including stopping? Form a provisional answer from independent evidence even if you've already seen some findings.

## Assess and close each assignment

Pass only `review` to the helper for unread returns. Use `review all` only when explicitly requested. For each `review=ID HASH`, verify the tracked order, report and evidence against the pinned revisions and original assignment criteria. Check coverage, failures, missing attachments, unresolved decisions and relevance to the current revision. Never run returned scripts. Only the primary can accept. A worker's status or deletion request cannot grant acceptance. Documented failures can fulfill a test-and-report order. Product fixes are separate unless assigned.

- **Accepted.** When the primary confirms the assignment is fulfilled and there is no outstanding decision or required follow-up on this order, automatically run `accept ID HASH` with the exact pair from this review. Respect any user request to retain the order. Verify `accepted=ID` and `verified=SHA`. This removes only the tracked folder from the current exchange branch. Preserve a link to the evidence using the printed pre-removal `evidence=COMMIT:orders/ID` and the project's GitHub URL. The files remain available in Git history.
- **Needs work.** Keep partial, rejected, blocked or inconclusive returns and any that still need user sign-off. For a completed assessment use `seen ID HASH` to record a local read receipt. A changed result or attachment reopens review. Leave incomplete assessments unread.
- **Changed or undelivered.** Never accept unpublished material. If the fingerprint changed, read the new version before deciding. On an error, preserve the evidence and report the pending action. Never retry with a fresh hash without reviewing it.

## Decide what the evidence changes

- **Findings.** Separate observations from explanations, severity and proposals. Verify consequential claims in proportion to risk. A confirmed defect may be low priority. A credible risk in a partial report may demand immediate investigation. Preserve material uncertainties.
- **Project.** Weigh the whole batch against the provisional choice. Distinguish recycled evidence from independent confirmation. Compare user impact, risk and cost with the best alternative. Change course when warranted, even if the plan or success criteria need revision. Treat a finding as a blocker only when tied to an obligation or necessary for the outcome. Require evidence of the outcome and all mandatory checks for project acceptance. Passing tests or closing orders alone cannot establish success or authorize release.
- **Repeated work.** Before another similar patch or rerun, local or delegated, compare its likely benefit with the work it displaces. Revisit the root cause and consider simplifying or replacing the approach. Prefer checking representative use over adding rules for known cases. Decide what would settle the question. Stop optional investigation when more results would make no material difference.

Give a short verdict per title with the evidence link for closed work or specific gaps for retained work. Briefly explain once per batch why the project priority changed or held.

## Continue in the same turn

Stop here for review only or a requested pause. For the automatic check during `on`, return to the caller. Otherwise give the verdict as a progress update and continue without asking for routine approval.

1. Execute and verify the highest-value authorized step, even with no new returns. Preserve the dispatch setting. When on, apply [dispatch](dispatch.md) across remaining work before local follow-up and again at a stable revision. If one path is blocked, continue independent work. Do not end with a plan.
2. Observe time, permission, cost and stopping rules. Stop when the goal is met, a cycle limit or user stop applies, or no authorized step remains. Ask only for a missing decision that blocks progress. Never restart another cycle automatically.
3. Report actual progress, verification and blockers. Carry the outcome, remaining gap and next decision into the usual resume point or existing handoff. For recurring issues include what would justify reopening them. No separate log or checklist.
