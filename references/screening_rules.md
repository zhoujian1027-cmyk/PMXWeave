# Candidate base-model screening

- Use this route only when the user requests a new-model comparison. Use a supplied base directly.
- Compare the requested structures in one bounded round. Default width is six; explicit user counts and the configured candidate limit govern the round. Keep actual endpoint coding, input layout and scientifically appropriate starts. Preserve a requested structural feature in every candidate that requires it.
- Submit one `fit_ladder.sh` job using the analysis fit settings. Pass the actual data path and follow the returned ID. Retain every candidate's terminal status, including timeout or unstarted. Compare successful eligible fits using the same records, applicable estimator settings, BIC, fit quality and model plausibility.
- Record the selected candidate and reason in base_selection.dcf. Use the fitted selected base and its evidence in subsequent stages. Preserve failures that reached estimation. If validation or translation rejects a malformed control before estimation, correct only that defect and retry once where the existing workflow permits. Starting another round after a completed screen requires a user request. Preserve the ledger.
- Retain estimates on resumption and record export-only operations separately. Follow [fit workflow](fit_workflow.md) for the common fit-verdict and uncertainty rules.
