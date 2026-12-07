# mrgsolve rules

- Use the supplied model structure and mrgsolve template. Keep parameter, compartment and ETA order consistent with the source. Declare covariate and endpoint data explicitly where the model reads them.
- Match route, events, infusion behavior, lag, initial conditions, units and prediction scale. Use consistent fraction transforms for split dosing. Preserve the distinct TMDD equations and names.
- Expose meaningful named predictions and only the required stochastic outcomes for the configured simulation. A structural skeleton does not include a study residual model by default. Keep parameter, ETA and EPS ordering explicit.
- Avoid unnecessary numerical clamps. For a report simulator use the [active simulator contract](../analyses_template/tools/simulator_contract.R) and [frozen result rules](model_contract.md).
