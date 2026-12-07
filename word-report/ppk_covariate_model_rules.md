# NLME covariate effects

Choose targets from the supplied model and the scientific question. Use the direct THETA symbol in covariates.csv. Specify each reviewed variable/parameter pair and its effect form in the [covariate schema](covariates_template.csv). The plan can include prespecified effects and explicit pair exclusions. Preserve factor coding and reference values.

| Form | Use |
|---|---|
| power | Positive covariate/reference ratio. Leave the exponent blank to estimate it. |
| expo | Exponential effect with the declared centering reference. |
| linear | Linear multiplier with the declared centering reference. |
| cat | Relative change for each declared nonreference level. |

Fixed allometric exponents apply when specified in the original control stream or approved for that parameter. For example, a study may use an exponent of 0.75 on clearance and 1 on volume. Apply its reference weight in the input unit. Any fitted bounds must come from the study model. Avoid silently clipping invalid parameters or changing the model form. Record whether a covariate was tested, unavailable, retained, or prespecified.
