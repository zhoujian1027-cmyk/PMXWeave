# Model authoring

1. Determine the requested dialect, model scope, route and observation endpoints from the supplied information.
2. Use one targeted filename lookup in the requested dialect and read at most two applicable examples. For paired code, read one example per dialect. Editing, saving or continuing the same model uses the existing evidence.
3. Compose once and use the actual model topology. Keep covariates out of a new base unless requested. Preserve user-provided structure and starts within the stated request. Match source units, compartments, residual scale and endpoint coding.
4. Use the chat delivery format in SYSTEM_PROMPT.md. Save model files only on explicit request at the supplied destination.

When converting, preserve equations, parameter and random-effects order, dose events, initial conditions, prediction definitions and units. A fixed parameter needs an explicit user-approved value. Use brief parameter-name and unit comments. For report models, see the [study contract](model_contract.md) and [NLME workflow](fit_workflow.md).

## Turnover

For a constant positive effect, compare Rss = KIN_eff / KOUT_eff with R0. Inhibiting KIN or stimulating KOUT lowers the response. Stimulating KIN or inhibiting KOUT raises it. Resolve conflicting requests before composing.

At baseline steady state, estimate R0 and KOUT, derive KIN = R0 * KOUT, and initialize the response at R0. Match the study for other initial states. Use bounded individual inhibition fractions.
