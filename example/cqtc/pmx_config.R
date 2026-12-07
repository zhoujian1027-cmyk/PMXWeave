# c-QTc study configuration (reviewed from cqtc_dummy_data.csv + data_spec.csv)

# Report identity / units
DRUG            <- "drug"          # PCTEST analyte label; default report identity
ANALYTE_NAME    <- ""              # single analyte "drug" in PCTEST
CONC_UNIT       <- ""              # PKCONC unit not supplied (data_spec: unspecified); no conversion
QT_CHANGE_SOURCE <- "auto"         # paired QTCFAG/BQTCF usable -> derived change

# Covariate review: every inspected input field, role + reason
COVARIATE_REVIEW <- data.frame(
  variable = c(
    "STUDYID","USUBJID","ADY","ATPTN","ATPT","TSFD","PCTEST","PKCONC","PKBLQ",
    "QTCFAG","BQTCF","CFBQTCF","HRAG","BHR","CFBHR","TRTA","AVISIT",
    "AGE","SEX","RACE","AETHNIC","ECOGBL","TUMTP"
  ),
  role = c(
    "excluded","excluded","excluded","excluded","excluded","excluded","excluded","excluded","excluded",
    "excluded","prespecified","excluded","excluded","continuous","excluded","excluded","excluded",
    "continuous","categorical","categorical","categorical","categorical","categorical"
  ),
  reason = c(
    "Study identifier (constant)",
    "Subject identifier",
    "Analysis day (time)",
    "Nominal time-point ordering code (time)",
    "Nominal sampling time point (time)",
    "Time since first dose (time)",
    "Analyte label (constant single value 'drug')",
    "Observed concentration (exposure)",
    "Below-quantification filter flag",
    "Observed QTcF (response endpoint)",
    "Baseline QTcF: prespecified base-model adjustment (mandatory_cov)",
    "Observed change-from-baseline QTcF (derived response)",
    "Observed heart rate (endpoint)",
    "Baseline heart rate: subject-level baseline clinical measurement (consistent within subject)",
    "Change-from-baseline heart rate (postbaseline derived)",
    "Treatment regimen / dose group",
    "Analysis visit (time/cycle)",
    "Baseline age",
    "Baseline sex (source coding F/M)",
    "Baseline race (source coding)",
    "Baseline ethnicity (source coding)",
    "Baseline ECOG performance status (source coding 0/1)",
    "Baseline tumour type (source coding)"
  ),
  stringsAsFactors = FALSE
)

# Optional screening scope (must equal reviewed continuous + categorical; BQTCF kept in mandatory_cov)
cov_want         <- c("AGE","BHR","SEX","RACE","AETHNIC","ECOGBL","TUMTP","BQTCF")
cov_categorical  <- c("SEX","RACE","AETHNIC","ECOGBL","TUMTP")
mandatory_cov    <- c("BQTCF")     # prespecified base adjustment, not BIC-screened

# Display labels
cov_label <- c(
  AGE     = "Age (years)",
  BHR     = "Baseline heart rate (beats/min)",
  RACE    = "Race",
  SEX     = "Sex",
  AETHNIC = "Ethnicity",
  ECOGBL  = "ECOG performance status",
  TUMTP   = "Tumour type",
  BQTCF   = "Baseline QTcF (ms)"
)

# Categorical level display (keys match actual source coding)
cov_levels <- list(
  SEX     = c(M = "Male", F = "Female"),
  RACE    = c(ASIAN = "Asian", "BLACK OR AFRICAN AMERICAN" = "Black or African American", WHITE = "White"),
  AETHNIC = c("NOT HISPANIC OR LATINO" = "Not Hispanic or Latino", "HISPANIC OR LATINO" = "Hispanic or Latino"),
  ECOGBL  = c("0" = "0", "1" = "1"),
  TUMTP   = c(NSCLC = "NSCLC", Colorectal = "Colorectal", Breast = "Breast", Gastric = "Gastric", Ovarian = "Ovarian")
)

# Reference level for categorical contrasts: most frequent (modal) level
cov_ref <- "modal"
