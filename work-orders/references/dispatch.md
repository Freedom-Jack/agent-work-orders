# Dispatch

1. Read [settings](../settings.toml) before routing. Missing or invalid settings or `enabled = false` disable new orders. Apply `policy.keep` first. Keep high-impact work, hard-to-verify judgments, critical debugging and anything needed immediately. Delegate independent, lower-stakes work only if briefing and review cost substantially less primary context than doing it locally. A slow command with short output may be cheap. Preserve all required tests and acceptance criteria. Delegate the analysis alone when appropriate.
2. Run `status`. Match existing work by title, scope and target. Reuse relevant checkpoints. Never duplicate a running assignment. Verify the target commit is reachable from the project's remote code branch. Publish unpublished code only under explicit authority. Keep code and test fixtures on code branches.
3. For authorized GitHub delivery run `new` and write `ORDER.md` in the returned ID directory. Include a title, ID, goal, worker, scope, limits, entry point, inputs, checkpoints, remaining work, acceptance criteria, and expected evidence. Name exact allowed return files. Require a concise, repository-safe `RESULT.md`. Include these standalone lines inside a plain fenced block, replacing the placeholders.

```text
source BRANCH FULL_COMMIT
baseline OTHER_BRANCH FULL_COMMIT
delivery github
artifact artifacts/coverage.csv
```

   Use one `source` line with a full lowercase 40-character commit. Omit `baseline` unless comparing revisions. Include `delivery github` only when automatic return to the same project is authorized. Include zero or more `artifact` lines, one per approved optional file. Never embed secrets or private paths. Use `inputs/` only for small approved reference material. Avoid dependencies on local archives.
4. Check the order and every selected file, then run `dispatch ID [inputs/file ...]` with exact relative paths. Check the verified commit. If the target or return cannot be shared, surface the specific obstacle and continue independent work.
5. Report the title and delivery status. The worker runs `/work-orders pickup` in the matching clone. Continue primary work without monitoring, waiting or redoing pending tasks. If missing evidence later becomes critical, resolve it before acceptance.
