# Report specification

## Shared requirements

Use the [study configuration](model_contract.md) and current frozen results. Document the analyzed population, source data, units, coding, handling and exclusions from actual study evidence. Record reviewed covariate roles and reasons in COVARIATE_REVIEW. Assess eligible baseline variables even if absent from examples. Exclude administrative fields, events, outcomes, postbaseline values, constants and exact aliases from candidate screening unless the analysis plan explicitly calls for a distinct use. Keep exclusions, unavailable effects, prespecified effects and tested non-retention distinct.

Use stable section IDs, a caption outside each image and the Word reference styles. Preserve figure proportions. Combine consecutive references after final numbering, for example Figure 12-29.

## HTML and Word deliverables

- **HTML:** Publish the analytical output first. Include data and methods summaries where applicable, results tables, figures, diagnostics and configured predictions or simulations. Keep factual captions and generated summaries. For HTML-only work, stop when the analytical output is published.
- **Word:** Assemble the formal report from the published results and assets. Use the study's report outline, with supported Results interpretation, Discussion and Conclusion. Explain the regimen, model, covariate decisions and material diagnostics. Bind the narrative to current evidence and validate it with report_narrative.mjs and check_narrative.mjs. Visual claims require image input or human review.
- **Completion:** Refresh Word prose through the family’s Word-only path and deliver the existing analytical HTML. The absence of Discussion, Conclusion or agent-authored interpretation in HTML never triggers a rerender or refit. Refresh HTML only when its analytical content, figures or tables need to change. See [Word refresh instructions](../word-report/README.md).

## Regression report

Describe endpoints, coding and analyzed samples. Report the formula, available base and final estimates with uncertainty, matched-record selection and outcome-appropriate fit or effect plots. Interpret fitted contrasts in the actual units and reference groups. Optional preset-specific outputs follow the configured study requirements.

## Full NLME Word report

Use the published Word layout when reproducing a matched release example. Use the shared full layout for other supported models. Include Summary, Introduction, Objectives, Data, Methods, Results, Discussion, Conclusions and References. Appendices A–D contain the analysis plan, documented exclusions, the run record, and the control stream and native fit output. Sections 5.1–5.5 cover data and baseline summaries, base model and estimates, covariate assessment, final estimates and model evaluation. Explain the actual structure, estimation method, observation model and retained effects. Summarize covariate selection in Results and place the candidate-by-candidate history in Appendix C. Include model-specific evidence under the same Results structure. Use tables with a defined question, identified groups, units and a clear window. Keep raw numerical diagnostics and pooled prediction summaries in the evidence rather than printing unexplained metrics in the report.

| Evidence | Report when applicable |
|---|---|
| Analyzed response data | Observed profiles and sample counts by endpoint. Add the study's documented groups when meaningful. |
| Fitted response data | Observed versus population and individual predictions, and native CWRES on the fitted scale. Use original record identities and the confirmed time and endpoint units. |
| Valid stochastic simulation | VPC on the matching observation design. Preserve well-sampled scheduled times. Add pcVPC when the reference predictions vary within time bins. For censoring, use a check that reproduces the censoring mechanism. |
| Fixed and random effects | Base and final estimates, uncertainty, covariate selection evidence and shrinkage where available. Keep variance, correlation and SD distinct. Use CV only for appropriate log-normal effects. |
| Regimen predictions | Review dose-group medians and interquartile ranges before interpreting plots. Assess dose groups separately from covariate strata. Use independent evidence for each material claim. Cite only the relevant plots. Use the actual dosing and time scale. Identify the prediction window and distinguish its end from a validated steady-state trough. |
| Study-specific questions | Add a sourced diagnostic or derived quantity only when it answers an objective or supports the observation mechanism. For an absolute neutrophil count model, an ANC-time plot is already an endpoint profile. Add nadir, time of nadir or recovery summaries when requested or prespecified. Recovery requires a defined criterion and observation or simulation window. |

Keep endpoint scales separate and transform values at most once. Keep native CWRES distinct from other residuals. Maintain the same objective and level of evidence for unseen structures. A study can add a source-matched diagram, figure or derived table through the [shared report configuration](../analyses_template/README.md#nonlinear-mixed-effects). The standard sections remain in place when an optional graph is unavailable.

Report material optimizer and run warnings in the conversation and preserve them in the run record. Keep the formal report focused on supported results and scientific limitations.

Keep values in the tables and figures. In narrative prose, interpret the evidence and cite the asset. Retain a result number only when it changes the interpretation, with a specific reason and a source citation. The narrative binding step enforces this for every report profile. Keep the procedures, comparison criteria and thresholds, covariate coding and reference values in Methods. Results describe the findings and their uncertainty.
