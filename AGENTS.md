# PMX workspace

Use the human's latest instructions and English for maintained project files. Read [INDEX.md](INDEX.md) and only the relevant route.

## Scope

- Read the resolved toolkit and the user-named study. A study can sit outside the toolkit. Use the supplied path and native filesystem permissions. Ask for the exact path if a required input cannot be found.
- Write only where the user authorizes. For reports, preserve the original data and put the necessary study artifacts in the specified output directory. Change reusable sources, backups and maintained copies only on an explicit source-maintenance request.
- Use relative toolkit paths. External runtime configuration owns the worker and mount mappings. Follow [runtime setup](analyses_template/tools/runtime_paths.md).

## Model code

Follow [model authoring](references/model_authoring.md) and the requested dialect.

## Analysis and reporting

Choose regression or NLME from the requested model. Use the supplied model and study configuration to determine the endpoints, covariate targets and diagnostics. Use the published settings for exact matching example inputs. Use the shared workflow for other supported models. For a requested batch, record all named studies including regression studies and continue the next pending one after each report. Read [report rules](references/report_rules.md) for evidence and [continuation](references/continuation.md) after submitting a job. Reuse frozen results for report changes.

Fix reusable defects at their source when authorized. Avoid duplicate files or copied implementations. Refresh study templates through the supported wrapper during an authorized run.
