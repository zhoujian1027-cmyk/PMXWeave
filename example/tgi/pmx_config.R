# TGI study configuration: sequential PK-then-tumour estimation
# Workflow: references/sequential_pk.md (PK-first NLME).
#   Stage 1 (pk_stage.ctl)          fits the one-compartment oral PK model to the raw
#                                   concentration records (DVID 1, mg/L).
#   Stage 2 (sequential_response.ctl) refits the joint PK/tumour model with the fitted PK
#                                   population THETAs, PK OMEGA diagonals and PK SIGMA held
#                                   fixed; only the tumour-side population parameters are
#                                   estimated. Both controls use the raw DV column.

SEQUENTIAL_PK <- list(endpoint_column="DVID", endpoint=1L,
                      omega=1:3, sigma=1L)

# Endpoint metadata follows data_spec.csv: DVID 1 = drug concentration (mg/L),
# DVID 2 = tumour volume (cm^3). Both endpoints are fitted and displayed on their
# original measurement scale (scale="model"); every observed value is positive, so a
# log10 display axis is used for the observed profiles. Positive tumour volumes use a
# log10 axis for VPC and pcVPC. The tumour baseline comparison uses the day 30 assessment,
# which is supported by the scheduled tumour visits (days 0, 3, 6, 10, 12 ... 59).
NLME_ENDPOINT_COLUMN <- "DVID"
NLME_ENDPOINTS <- data.frame(
  index=c(1L,2L), label=c("Drug concentration","Tumor volume"),
  unit=c("mg/L","cm^3"), scale=c("model","model"),
  role=c("concentration","response"), observed_axis=c("log10","log10"),
  vpc_axis=c("linear","log10"), exposure_axis=c("linear","log10"),
  efficacy_time=c(NA_real_,30)
)

# Reviewed SCM scope. In the sequential design the PK population parameters are fixed at
# the stage-1 estimates, so covariate testing is confined to the tumour-side parameters.
# The reviewed target is the tumour growth rate TVALPHA0 (data_spec.csv documents the
# tumour growth marker as the mechanistic determinant of this parameter).
SCM_PARAMETERS <- "TVALPHA0"

# Reviewed covariate roles for every field inspected in tgi_data.csv / data_spec.csv.
COVARIATE_REVIEW <- data.frame(
  variable=c("ID","TIME","DV","LNDV","AMT","EVID","CMT","MDV","ADDL","II","RATE",
             "STUDYID","DVID","DOSE","BW","SEX","AGE","ALB","TGI_MARKER"),
  role=c("excluded","excluded","excluded","excluded","excluded","excluded","excluded",
         "excluded","excluded","excluded","excluded","excluded","excluded","excluded",
         "continuous","categorical","continuous","continuous","continuous"),
  reason=c(
    "Subject identifier; grouping key, not a covariate",
    "Time variable of the observation record",
    "Observed response on the original scale (outcome)",
    "Derived natural-log transform of DV; the sequential controls fit the raw DV column",
    "Dose amount on dosing events; part of the regimen, not a baseline covariate",
    "Event identifier (record type selector)",
    "Compartment/observation selector",
    "Missing dependent-variable flag on dosing records",
    "Constant zero: every dose is an explicit event record",
    "Constant zero: no dosing interval records are used",
    "Constant zero: no infusions in the study",
    "Single-study constant (101)",
    "Endpoint selector for the two observation types",
    "Assigned dose group label; treatment, not a baseline covariate",
    "Baseline body weight (kg); candidate size descriptor on the tumour growth rate",
    "Baseline sex (1 = male, 2 = female); categorical candidate",
    "Baseline age (years); candidate demographic descriptor",
    "Baseline serum albumin (g/dL); candidate physiological descriptor",
    "Baseline synthetic tumour growth marker (reference value 1); documented mechanistic determinant of tumour growth"
  ),
  stringsAsFactors=FALSE
)
