SEQUENTIAL_PK <- list(endpoint_column="DVID", endpoint=1L,
                      omega=1:3, sigma=1L)
NLME_ENDPOINT_COLUMN <- "DVID"
NLME_ENDPOINTS <- data.frame(
  index=c(1L,2L), label=c("Drug concentration","Tumor volume"),
  unit=c("mg/L","cm^3"), scale=c("model","model"),
  role=c("concentration","response"), observed_axis=c("log10","log10"),
  vpc_axis=c("linear","log10"), exposure_axis=c("linear","log10"), efficacy_time=c(NA_real_,30)
)
SCM_PARAMETERS <- "TVALPHA0"
