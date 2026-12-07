# Analysis configuration

Work in the named study directory with the original dataset and a study pmx_config.R. Use the [runtime setup](tools/runtime_paths.md) before submitting. Review candidate covariates using COVARIATE_REVIEW. It is a data.frame with variable, role and reason columns. See [report rules](../references/report_rules.md).

## Regression

~~~sh
sh analyses_template/tools/run_study.sh regression /path/to/study --data=analysis.csv --async
~~~

Declare named model definitions. Engines are `linear`, `mixed` for Gaussian random effects with maximum likelihood, `logistic` and `cox`. The formula declares the response and terms in the base model. For Cox models use `survival::Surv(time, event)`. Candidate names are optional reviewed covariate columns. Comparisons use BIC on the same complete records for each endpoint. Set the optional per-model levels list for categorical contrasts. Name each entry by column and put its reference level first.

~~~r
COVARIATE_REVIEW <- data.frame(
  variable=c("Subject", "Response", "Exposure", "Age"),
  role=c("excluded", "excluded", "excluded", "continuous"),
  reason=c("Grouping key", "Outcome", "Base-model predictor", "Candidate")
)
REGRESSION_MODELS <- list(
  response=list(engine="mixed", formula=Response ~ Exposure + (1 | Subject),
                candidates="Age", label="Response")
)
~~~

## Nonlinear mixed-effects

~~~sh
sh analyses_template/tools/run_study.sh nlme /path/to/study --follow-chain --data=analysis.csv
~~~

The NLME entry uses the shared report for supported structural models. For matching published examples, it stages the released analysis settings and selects the released report layout. Output filenames derive from the input dataset.

Provide a base_model.ctl using a format and observation model supported by the bundled FOCEI backend. Use the actual DATA/INPUT layout and observation scale. A supplied structure absent from the library uses these same steps. For candidate selection, use `fit_ladder.sh <study> --family=nlme --data=<file>` before the report workflow. NCA is optional and available for suitable PK data. Use `--run-nca` to request it.

Declare SCM_PARAMETERS as direct THETA symbols from the model and write the corresponding pairs in covariates.csv. Set SCM_PARAMETERS to character() with a reviewed empty covariate scope and a header-only covariates.csv when SCM is unnecessary. Use the [covariate schema](../word-report/covariates_template.csv).

For example, a study may declare:

~~~r
SCM_PARAMETERS <- c("TVKG", "TVKD")
NLME_ENDPOINT_COLUMN <- "DVID"
NLME_ENDPOINTS <- data.frame(
  index=c(1,2), label=c("Drug concentration","Tumor size"),
  unit=c("mg/L","mm"), scale=c("exp","model"),
  role=c("concentration","response")
)
~~~

Match endpoint indices to the declared column in the frozen observation frame. Use model for the fitted scale and exp only for a log-scale endpoint. Confirm labels and units in data_spec.csv and declare mixed endpoint scales explicitly. The optional role selects concentration or response summaries.

The shared report includes observed profiles, model structure, base and final estimates, SCM, GOF, CWRES, VPC, pcVPC and recorded-regimen predictions as supported by the fit. VPC_NSIM defaults to 200 and can be set to zero to omit built-in VPC simulation. NLME_VPC_BINS controls the bin count. Set vpc_axis to "log10" or "linear" for each endpoint to control VPC and pcVPC display in the original measurement units. The default is log10 for log-transformed endpoints and for response endpoints with observed_axis="log10". Set exposure_axis to "log10" or "linear" for recorded-regimen and covariate-impact boxplots. Positive responses inherit a log10 axis from observed_axis="log10" unless overridden. Response endpoints default to predicted trajectories. To add a baseline comparison, declare a positive efficacy_time from the baseline assessment. Positive ratios use decade ticks and a reference of 1 when exposure_axis="log10". A linear display reports percentage change. Use study-provided plots or tables for other endpoint metrics. Both hooks can read result$response_trajectories (ID, Index, Time and Value). Time uses the study scale or time from baseline when efficacy_time is configured. Subjects with follow-up shorter than the landmark are excluded from that comparison. Boxplot statistics use the original measurement units. Use a linear axis if any prediction is non-positive. Set NLME_EXPOSURE_WINDOW to override the default common prediction window, in the same unit as TIME. Study-specific figures can be supplied by NLME_REPORT_PLOTS(result, observations), returning entries with a ggplot and caption. NLME_REPORT_TABLES(result, observations) can return named data frames for additional model-derived quantities. Use a study-specific VPC when censoring requires a different method.

The report includes the supplied model equations and uses a library diagram when one matches the structure. Specify a study-authored PNG or JPEG with NLME_MODEL_DIAGRAM when a library layout does not represent the model. NLME_DIAGRAM_PROFILE can explicitly select a matching library layout. After replacing a custom diagram, refresh from S4. For a verified binding relationship of the form concentration / (constant + concentration), NLME_OCCUPANCY may declare the measured free-concentration endpoint code and fitted binding-constant parameter. The constant and endpoint must use the same units.

## Optional presets and compatibility

- Existing PPK, PK/PD and TMDD studies can explicitly retain their reviewed legacy fit settings with --family=ppk, --family=pkpd or --family=tmdd. All three use the shared NLME report.
- [ER](er/README.md) retains its logistic and time-to-event analysis through `run_er.sh`.
- [c-QTc](cqtc/README.md) retains ECG definitions, its model strategy and simulations through `run_cqtc.sh`.

The [profile registry](../word-report/analysis_profiles.json) identifies the workflow type and fit settings. New NLME studies use the shared report without registering a profile.

NLME report filenames use the actual input stem with its extension and a final _data or -data removed. For example, tgi_data.csv produces tgi_report.html and tgi_report.docx. ER and c-QTc keep their published report filenames.

Reuse the reviewed pmx_config.R and covariates.csv when repeating an analysis. Matching input data alone does not establish matching endpoint definitions, candidate scope, reference levels or safety models.

## Reproduce published examples

The standard launchers recognize the published inputs by content. NLME also checks the supplied base model. This stages the Git release configuration and, where applicable, the exact SCM candidate table, including the fixed weight exponents and the power form for age. The published PK/PD and TMDD inputs may omit the redundant WTBL column. For a custom NLME run on the same data, explicitly select --family=nlme. For a custom regression run, pass --config or --template.

Keep matching fit settings for reproducibility and use the study's current evidence for the interpretation. For TGI, generate the updated synthetic dataset before using the reusable log-volume control stream. The older TGI data and direct-volume control reproduce the old numerical problem. A failed predictive simulation is recorded in diagnostics.
