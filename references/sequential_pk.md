# Sequential PK and response estimation

Use this workflow when the user requests a PK fit followed by a fit with the PK population parameters fixed. The standard NLME workflow estimates the model jointly.

1. Review the PK and response endpoints, dosing history, units and raw DV. Use the original observation scale in both controls unless a different estimation method is requested. Keep the original study data and supplied base control unchanged.
2. Add a PK-only control as `pk_stage.ctl` and a compatible multi-endpoint control as `sequential_response.ctl` in the study. The same directly assigned THETA names must represent the same PK parameters in both controls. Align the PK random effects, residual models, compartment assignments and dosing behavior. Use diagonal OMEGA and SIGMA records for this runner. A response model with PK–response covariance, an incompatible PK structure or a different observation-error model needs its own fitting implementation. Each control uses the study's input layout.
3. In `pmx_config.R`, set `SEQUENTIAL_PK` to a list with `endpoint_column` (original `DVID` or `CMT`), `endpoint` (the PK code), `omega` (response control OMEGA positions in PK control order), and `sigma` (response control PK SIGMA positions in PK control order). `dv_column` defaults to `"DV"`. Set `NLME_ENDPOINTS` with the original scales (`scale="model"`), the endpoint labels, units and roles. Set the optional `observed_axis="log10"` for a log axis in observed profiles when all values are positive. This display setting leaves DV unchanged. Set `SCM_PARAMETERS` and the reviewed covariate plan to the intended response parameters. For positive tumor responses, set `vpc_axis="log10"` for both predictive checks.
4. Run the usual `run_study.sh nlme <study> --follow-chain --data=<file> --skip-nca` workflow. The PK stage uses PK observations and their dose records. The response stage reuses the fitted PK THETAs, diagonal OMEGAs and PK SIGMAs as fixed values. Its PK records still inform individual random effects, so the PK EBEs can change. Response uncertainty is conditional on the PK population estimates. Resume by the returned job ID as usual.

The R backend binds fixed population PK coefficients by name before fitting, using rxode2 `rxFixPop()`. This keeps the saved-fit diagnostic predictions aligned with the model equations. The exported control stream retains the fitted PK values and its FIX records.

The PK control with fitted values, response-stage base with fixed PK values and PK checkpoint are written under the study's HTML stage (in a flat layout, under the study root).

[Example controls and configuration](../analyses_template/nlme/sequential/) show a one-compartment oral PK model with tumor growth inhibition. Copy `tgi_pk.ctl` to `pk_stage.ctl` and `tgi_response.ctl` to `sequential_response.ctl`. Use `tgi_config.R` for the sequential settings and review the study's own covariate plan.

The TGI response control uses lognormal residual variability for the positive tumor volumes. The supplied DV and predictions remain in the original measurement units.
