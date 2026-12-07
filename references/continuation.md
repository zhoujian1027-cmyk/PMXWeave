# Running and resuming jobs

- Start one background `sh analyses_template/tools/run_study.sh nlme <study> --follow-chain --data=<file>` for a supplied or selected base. The controller advances verified checkpoints and returns the next action.
- For regression, use the returned submit/collect action. For either workflow, keep one background observer for an independently submitted job. Use `node analyses_template/tools/r-submit.mjs --attach <id> --follow --summary` with the returned ID. A controller owns its child jobs.
- On completion, collect once and continue the authorized next action. A genuine checkpoint can advance after new completed work. An unchanged retry, elapsed time or log growth is insufficient. Use the returned error and [troubleshooting](troubleshooting.md) for failures.
- During long work, leave the observer running and report the current status. Honor pause and cancellation. Preserve completed results. The host must support background completion notifications for automatic continuation.

After an interrupted turn, recover once from the exact job receipt or the regression wrapper's saved state. A published report awaiting narrative requires evidence review and a Word-only refresh after drafting. Reuse the fit and published HTML. Keep handoffs to the study, job ID or stage, and next action. Saved study artifacts carry the detailed evidence.

For a requested batch, scope each receipt and completion notice to its study. Retain the list of pending studies across handoffs. Continue the next study after collecting the current final report. Finish the batch once each requested study is complete or has a recorded blocker.
