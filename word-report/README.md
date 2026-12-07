# Report assembly

The two [analysis workflows](../analyses_template/README.md) generate HTML from current frozen results. Word uses the HTML asset manifests, the structured result bundle and reference.docx. The generic reports assign stable section IDs to assets. Existing reports also accept older manifests with section titles. See [report rules](../references/report_rules.md) for tables, figures and narrative.

## Narrative and refresh

The analysis HTML supplies results and figures. Discussion and Conclusion are Word sections.
Keep the published HTML when refreshing Word prose.

1. Read the current evidence with `node analyses_template/tools/report_narrative.mjs <study> --brief`.
2. Write supported paragraphs and use its returned asset reference tokens. Bind the draft using `--write <draft.json>` and validate it with `check_narrative.mjs`.
3. Refresh the authorized outputs. NLME uses `--from=s5` for a Word-only change or `--from=s4 --refresh-templates` to regenerate HTML and extract assets. Regression uses `--word-only --async` for a Word-only change. Keep the frozen fit inputs.

## Dependencies

The worker needs the installed reporting dependencies, Pandoc and Python. `apply_reference.py` preserves Word styles and marks contents and figure/table lists for field updates. See [runtime setup](../analyses_template/tools/runtime_paths.md) for environment checks and [troubleshooting](../references/troubleshooting.md) for specific failures.

## Full NLME layout

Every NLME report contains Summary, Introduction, Objectives, Data, Methods, Results, Discussion, Conclusions, References and Appendices A–D. Endpoint metadata and the frozen fit determine the observed profiles, diagnostics, simulation figures and model-derived quantities. Word takes the report figures and tables from the current HTML extraction manifests. Methods preserve the detailed development and evaluation subsections. Include the equations and notation that apply to the fitted model. Link interpretation to the endpoint diagnostics and the separate dose and covariate groups. Keep the control stream and frozen fit output in the technical appendices.

Data sections describe the actual study identifiers, cohort, dosing, observation definitions, scale and exclusions. Optional `report_metadata.dcf` fields allow a study to provide verified details.

| Field | Information to supply |
|---|---|
| StudiesIncluded and AnalysisDataset | Study identifiers, population, regimens, eligible participants and endpoints |
| BioanalyticalMethods and DataAssembly | Verified assay, matrix, units, sample matching and observation transformation |
| BLQHandling, DataErrors and OutlierHandling | Implemented handling, supporting rationale and affected records |
| BaselineResponse and MissingCovariates | Baseline source or initial condition, missingness and implemented handling |
| DataExclusions | Documented exclusions with counts and reasons for the NLME appendix |

For regression, the first Word output is named *_report_draft.docx until the current narrative passes validation. After validating the prose, refresh Word and collect the result to publish *_report.docx. An absent or stale narrative leaves the draft pending. Use the exact Results section targets along with Discussion and Conclusion. Link accepted claims to current tables and figures. Use the fitted factor meaning, numeric contrast, scale and uncertainty from the evidence. Treat study-specific thresholds and clinical interpretation as evidence-dependent. Content and source hashes establish traceability. Scientific and visual review establish the adequacy of the interpretation.

Use the study wrapper to refresh the report. An NLME S5 refresh reuses current S4/S3 assets. If HTML, assets or report content must be rebuilt, request a report-only S4 refresh and preserve valid upstream fits. ER and c-QTc reuse their published HTML for a Word-only refresh. A full ER report also requires the current graphical and regression Results sections.

Word uses the reference styles, repeated table headers, figure proportions and final captions. Contents, figure and table lists are updateable Word fields. Update the fields in a paginating Word client to populate page numbers.
