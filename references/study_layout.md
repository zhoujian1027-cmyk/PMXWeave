# Study artifacts

Use the user-designated study folder and preserve the original data. Inputs and final HTML/Word reports sit in the study folder. Store study configuration in pmx_config.R and, when applicable, data_spec.csv, covariates.csv, base_model.ctl and final_model.ctl.

| Workflow | Work outputs |
|---|---|
| Regression | output/ for frozen results and run context, table/ and figure/ for extracted assets |
| NLME | 01_screen/ for candidate fits, 02_html/ for fitting and frozen report inputs, 03_word/ for extracted assets |
| Queue and staging | .pmx/ and the configured worker queue |

Previously published flat layouts remain readable. Preserve live staging, saved results and valid caches. Generated output should be readable and traversable by the study owner. Report or layout work does not authorize moving or refitting completed analyses.

For NLME, the selected input stem determines final HTML and Word names. All NLME studies stage the same Rmd. The selected fit settings determine how the frozen fit is archived. Retain the base/final controls and current evidence sidecars. Appendix D prints the study root control and the saved native fit. Word requires the current HTML extraction manifests, so changing or renaming HTML by hand can leave a stale gate. Use the wrapper for refresh.

For regression, the study root holds the used Rmd/configuration and the published report pair. `output/` holds structured results and manifests. The extracted figure and table directories support a Word-only refresh. Existing studies may use the supported flat layout.
