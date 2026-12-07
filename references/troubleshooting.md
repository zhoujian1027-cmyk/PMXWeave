# Troubleshooting

| Message | Next action |
|---|---|
| PMX_RUNTIME_REQUIRED, RPATH_OFF_MOUNT | Check the configured worker and the actual study mount. See [runtime setup](../analyses_template/tools/runtime_paths.md). |
| QUEUE_GUARD_BUSY, RSUB_DUPLICATE, CHAIN_CONTROLLER_ACTIVE | Follow the existing job or controller. |
| RSUB_POLL_THROTTLED, RSUB_POLL_STOP | End the probe and retain its existing observer. |
| RUN_STATE FAILED, CHAIN_NO_PROGRESS | Read the named result or one relevant log excerpt. Repair the actual cause before retrying. |
| PMX_COVARIATE_INTAKE_REQUIRED, SCM_SCOPE_INCOMPLETE, SCM_PARAMETER_SCOPE | Check the actual data review, declared targets and candidate pairs. See [study configuration](model_contract.md). |
| FIT_QUALITY_REVIEW_REQUIRED | Review optimizer exit, objective, parameter estimates, variance estimates and warnings. Preserve recorded fits. |
| SCM_BUDGET_INFEASIBLE, CHAIN_STAGE_TIMEOUT | Check the available window and fitted-work estimate. Preserve progress and report the actual timeout or budget limit. |
| S2_SIMULATOR_REQUIRED, S2_SIMULATOR_INVALID | Prepare or correct the named simulator from frozen results. Resume S2. |
| REPORT_FIT_ROWS_AMBIGUOUS, PMX_SIMULATOR_PREDICTION_MISMATCH | Review row mapping, observation scales and evidence. Repair reporting at its source and reuse frozen results. |
| NARRATIVE_REQUIRED, NARRATIVE_REVIEW_REQUIRED | Use current evidence to write or correct the narrative, then refresh Word. |
| WORD_ENV_BROKEN, WORD_RUNTIME_REQUIRED | Repair the R worker dependencies and reuse the completed HTML and frozen results. |

Keep stages and artifacts intact during diagnosis. Use [continuation](continuation.md) for the normal collect/resume procedure.

If a diagnostic is missing, check the study's endpoint definitions, frozen predictions and the diagnostic availability table. Update the affected setting and refresh from S4. The study model and configuration determine which diagnostics apply.

`NARRATIVE_REQUIRED_RESULTS` identifies sections that still need verified interpretation. For a draft that already has Discussion and Conclusion, complete the listed Results sections using current tables and figures, then use the Word-only refresh. Study settings and frozen model fits remain the basis for that report.
