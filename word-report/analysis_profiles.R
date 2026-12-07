.pmx_profiles_file <- local({
  files <- vapply(sys.frames(), function(frame) {
    p <- frame$ofile
    if(is.character(p) && length(p)) p[1L] else ""
  },"")
  hit <- files[basename(files)=="analysis_profiles.R" & file.exists(files)]
  if(!length(hit)) stop("Load analysis_profiles.R from the toolkit")
  file.path(dirname(normalizePath(tail(hit,1L))),"analysis_profiles.json")
})
pmx_profiles <- jsonlite::fromJSON(.pmx_profiles_file,simplifyVector=FALSE)
pmx_profile <- function(id) {
  if(length(id)!=1L || is.na(id) || !id %in% names(pmx_profiles))
    stop("PMX_PROFILE_UNKNOWN: ",id,call.=FALSE)
  pmx_profiles[[id]]
}
pmx_is_type <- function(id,type) {
  length(id)==1L && !is.na(id) && id %in% names(pmx_profiles) &&
    identical(pmx_profiles[[id]]$type,type)
}
pmx_fit_report_stem <- function(family, data=Sys.getenv("PMX_DATA")) {
  if (!nzchar(data)) return(family)
  stem <- tools::file_path_sans_ext(basename(data))
  stem <- sub("[-_]data$", "", stem, ignore.case=TRUE)
  stem <- gsub('[[:cntrl:]<>:"|?*]', "_", stem)
  stem <- sub("[. ]+$", "", trimws(stem))
  if (nzchar(stem)) stem else family
}
pmx_fit_report_template <- function(family) basename(pmx_profile(family)$template)

pmx_fit_report_file <- function(family, extension, data=Sys.getenv("PMX_DATA"))
  paste0(pmx_fit_report_stem(family,data), "_report.", extension)

pmx_nlme_model <- function(id) {
  profile <- pmx_profile(id)
  if(!pmx_is_type(id,"nlme")) stop("PMX_PROFILE_TYPE: expected an NLME profile")
  list(id=id,data_csv=profile$data,model_ctl="base_model.ctl",
    refs=if(isTRUE(profile$legacy)) c(bw=70,age=40,crcl=90) else numeric(),
    ref_units=if(isTRUE(profile$legacy)) c(bw="kg",age="y",crcl="mL/min") else character(),
    labels=character(),typical=character(),residual=character(),
    read_data=function(path) pmx_read_data(path),
    build=function(effects) stop("Model contract not configured"),
    candidates=function(ref) list(),
    fit=function(ui,dat,cov,cov_method="s") {
      est <- Sys.getenv("PMX_EST","focei")
      if(est!="focei") stop("This backend supports FOCEI; use a compatible backend for SAEM or BAYES")
      nlmixr2(ui,dat,est=est,control=pmx_focei_control(if(cov) cov_method else "",cov))
    },
    output=function(final,chosen,refs)
      lst_text(final,chosen,refs,title=paste0("nlmixr2 FOCEI — ",toupper(id)," model imported from control stream")))
}

pmx_generic_sections <- function(type) {
  titles <- c(summary="Summary",introduction="1. Introduction",methods="3. Methodology",
    data="4.1 Data",base="4.2.2 Base model",selection="4.2.3 Model selection",
    final="4.2.4 Final model",diagnostics="4.2.5 Diagnostics",discussion="5. Discussion",
    conclusion="6. Conclusions")
  levels <- c(1L,1L,1L,rep(2L,5),1L,1L)
  if(type=="nlme") {
    titles <- c(summary="Summary",introduction="1. Introduction",objectives="2. Objectives",
      sources="3. Data",studies="3.1 Studies included in the analysis",dataset="3.2 Analysis dataset",
      assay="3.3 Bioanalytical methods",assembly="3.4 Data assembly",handling="3.5 Data handling",
      blq="3.5.1 Handling of observations below the limit of quantification",
      errors="3.5.2 Handling of suspected data errors",outliers="3.5.3 Handling of outliers",
      baseline_response="3.5.4 Baseline response",missing="3.5.5 Handling of missing covariates",methods="4. Methods",
      estimation="4.1 Software and strategy",exploratory="4.2 Exploratory analysis of data",
      development="4.3 Model development",base_development="4.3.1 Base model development",
      final_development="4.3.2 Final model development",evaluation="4.4 Model evaluation",
      gof_methods="4.4.1 GOF diagnostic plots",vpc_methods="4.4.2 VPC and pcVPC",
      shrinkage="4.4.3 Shrinkage",
      results="5. Results",data="5.1 Data",base="5.2 Base model",selection="5.3 Covariate selection",
      final="5.4 Final model",diagnostics="5.5 Model evaluation",
       exposure="5.6 Exposure and covariate impact",derived="5.7 Model-derived quantities",discussion="6. Discussion",
      conclusion="7. Conclusions",references="8. References",plan="Appendix A: Analysis plan",
      exclusions="Appendix B: Data exclusions",run="Appendix C: Run record",
      archive="Appendix D: Control stream and output, final model",
      control="D.1 Control stream (final_model.ctl)",fit_output="D.2 nlmixr2 fit output")
    levels <- c(rep(1L,4),rep(2L,5),rep(3L,5),1L,rep(2L,3),3L,3L,2L,rep(3L,3),
      1L,rep(2L,7),rep(1L,7),2L,2L)
  }
  unname(lapply(seq_along(titles),function(i)
    list(id=paste0("pmx-section-",names(titles)[i]),h=levels[i],t=unname(titles[i]))))
}

pmx_standard_results <- function(type) {
  sections <- pmx_generic_sections(type)
  ids <- paste0("pmx-section-",c("data","base","selection","final","diagnostics"))
  vapply(sections[vapply(sections,function(x) x$id %in% ids,TRUE)],function(x) x$t,"")
}

pmx_generic_method <- function(type) {
  if(type=="nlme")
    "The supplied model was fitted with nlmixr2 FOCEI. The report uses frozen estimates and native diagnostic predictions."
  else
    "Regression models were fitted on a fixed complete-record cohort within each endpoint. Optional terms were compared using BIC. Mixed models used maximum likelihood."
}
