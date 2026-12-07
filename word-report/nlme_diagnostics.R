pmx_nlme_observations <- function(result,cfg) {
  aug <- pmx_est_aug(result$final)
  if(!all(c("ID","TIME","DV","PRED","IPRED") %in% names(aug)))
    stop("REPORT_PREDICTIONS_REQUIRED: frozen predictions and observation keys are required")
  aug$PMX_SOURCE_ROW <- seq_len(nrow(aug))
  observed <- aug
  for(field in intersect(c("EVID","MDV"),names(observed)))
    observed <- observed[which(observed[[field]]==0),,drop=FALSE]
  observed <- observed[is.finite(observed$DV),,drop=FALSE]
  if(!nrow(observed)) stop("REPORT_PREDICTIONS_REQUIRED: no observations")
  selector <- cfg$NLME_ENDPOINT_COLUMN
  if(is.null(selector)) selector <- if("NMDVID" %in% names(observed)) "NMDVID" else "DVID"
  if(!selector %in% names(observed)) {
    if(!is.null(cfg$NLME_ENDPOINT_COLUMN)) stop("NLME_ENDPOINTS_REQUIRED: configured selector is missing")
    observed[[selector]] <- 1
  }
  ids <- unique(observed[[selector]])
  spec <- result$data_spec
  endpoints <- cfg$NLME_ENDPOINTS
  if(is.null(endpoints) && is.data.frame(spec) && all(c("variable","code","value_label") %in% names(spec))) {
    dictionary <- spec[toupper(spec$variable)==sub("^NM","",selector) &
                        as.character(spec$code) %in% as.character(ids),,drop=FALSE]
    if("status" %in% names(dictionary))
      dictionary <- dictionary[which(tolower(dictionary$status)=="confirmed"),,drop=FALSE]
    if(nrow(dictionary)==length(ids) && !anyDuplicated(dictionary$code)) {
      units <- rep("",nrow(dictionary))
      if(all(c("endpoint_unit","endpoint_unit_status") %in% names(dictionary))) {
        confirmed <- which(tolower(dictionary$endpoint_unit_status)=="confirmed" & !is.na(dictionary$endpoint_unit))
        units[confirmed] <- dictionary$endpoint_unit[confirmed]
      }
      endpoints <- data.frame(index=dictionary$code,label=dictionary$value_label,unit=units,
        scale=if(pmx_dv_is_log(result$ctl)) "exp" else "model")
    }
  }
  if(is.null(endpoints) && length(ids)==1L) {
    dv <- if(is.data.frame(spec)) spec[toupper(spec$variable)=="DV",,drop=FALSE] else NULL
    label <- if(length(dv$label) && !is.na(dv$label[1]) && nzchar(dv$label[1])) dv$label[1] else "Response"
    confirmed <- !length(dv$unit_status) || isTRUE(tolower(dv$unit_status[1])=="confirmed")
    unit <- if(confirmed && length(dv$unit) && !is.na(dv$unit[1])) dv$unit[1] else ""
    endpoints <- data.frame(index=ids,label=label,unit=unit,scale=if(pmx_dv_is_log(result$ctl)) "exp" else "model")
  }
  fields <- c("index","label","unit","scale")
  if(!is.data.frame(endpoints) || !all(fields %in% names(endpoints)) ||
     !nrow(endpoints) || anyNA(endpoints[fields]) || anyNA(ids) ||
     anyDuplicated(as.character(endpoints$index)) || any(!nzchar(endpoints$label)) ||
     !setequal(as.character(endpoints$index),as.character(ids)) ||
     any(!endpoints$scale %in% c("model","exp")))
    stop("NLME_ENDPOINTS_REQUIRED: declare index, label, unit and scale for every observed endpoint")
  if(!"role" %in% names(endpoints)) {
    concentration <- grepl("concentration|free ligand",endpoints$label,ignore.case=TRUE) &
      !grepl("target|biomarker|response",endpoints$label,ignore.case=TRUE)
    endpoints$role <- ifelse(concentration,"concentration","response")
  }
  if(anyNA(endpoints$role) || any(!endpoints$role %in% c("concentration","response")))
    stop("NLME_ENDPOINTS_REQUIRED: role must be concentration or response")
  endpoints$axis <- paste0(endpoints$label,ifelse(nzchar(endpoints$unit),paste0(" (",endpoints$unit,")"),""))
  list(aug=aug, observed=observed, selector=selector, endpoints=endpoints)
}

pmx_nlme_scale <- function(x,endpoint) if(endpoint$scale=="exp") exp(x) else x

pmx_nlme_display <- function(observed,selector,ep) {
  d <- observed[observed[[selector]]==ep$index,,drop=FALSE]
  for(field in c("DV","PRED","IPRED")) {
    value <- pmx_nlme_scale(d[[field]],ep)
    if(any(is.finite(d[[field]]) & !is.finite(value)))
      stop("NLME_ENDPOINT_SCALE: non-finite transformed values for ",ep$label)
    d[[field]] <- value
  }
  d
}

pmx_nlme_subject_fields <- function(path,observed) {
  if(!grepl("[.]csv$",path,ignore.case=TRUE)) return(observed)
  data <- read.csv(path,check.names=FALSE,stringsAsFactors=FALSE,na.strings=c("",".","NA"))
  names(data) <- toupper(sub("^[@#]","",names(data)))
  if(!"ID" %in% names(data)) return(observed)
  fields <- setdiff(names(data),names(observed))
  fields <- intersect(fields,c("DOSE","STUDYID","STUDY","PROTOCOL","STUDY_ID"))
  baseline <- pmx_fit_baseline_view(data,fields)
  key <- match(as.character(observed$ID),as.character(baseline$ID))
  for(v in fields) observed[[v]] <- baseline[[v]][key]
  observed
}

pmx_nlme_observed_plots <- function(d,ep,time_label) {
  d$Group <- if("DOSE" %in% names(d)) as.character(d$DOSE) else rep(NA_character_,nrow(d))
  grouped <- any(!is.na(d$Group) & nzchar(d$Group))
  d$Group[is.na(d$Group) | !nzchar(d$Group)] <- if(grouped) "Dose group unspecified" else "All subjects"
  d <- d[is.finite(d$TIME),,drop=FALSE]
  if(!nrow(d)) return(list())
  axis <- ep$observed_axis
  if(is.null(axis)) axis <- if(ep$scale=="exp") "log10" else "linear"
  log_axis <- identical(axis,"log10") && all(d$DV>0)
  if(log_axis) {
    summary <- dplyr::summarise(dplyr::group_by(d,Group,TIME),Centre=stats::median(DV),
      Lower=stats::quantile(DV,.25,names=FALSE),Upper=stats::quantile(DV,.75,names=FALSE),.groups="drop")
  } else {
    summary <- dplyr::summarise(dplyr::group_by(d,Group,TIME),Centre=mean(DV),
      Lower=Centre-stats::sd(DV),Upper=Centre+stats::sd(DV),.groups="drop")
  }
  across <- ggplot2::ggplot(summary,ggplot2::aes(TIME,Centre,colour=Group,group=Group)) +
    ggplot2::geom_line() + ggplot2::geom_point() +
    ggplot2::geom_errorbar(ggplot2::aes(ymin=Lower,ymax=Upper),alpha=.5,na.rm=TRUE) +
    ggplot2::labs(x=time_label,y=ep$axis,colour=if(grouped) "Dose group" else NULL) +
    ggplot2::theme_bw()
  if(log_axis) across <- across + ggplot2::scale_y_log10(breaks=pmx_fit_log_breaks,labels=pmx_fit_log_labels)
  if(!grouped) across <- across + ggplot2::guides(colour="none")
  interval <- if(log_axis) "median and interquartile range, log scale" else "mean and SD"
  list(list(plot=across,caption=paste0(ep$label," observed profiles by time (",interval,")")))
}

pmx_nlme_individual_plot <- function(d,ep,time_label,limit=12L) {
  ids <- unique(d$ID[is.finite(d$IPRED)])
  if(!length(ids)) return(NULL)
  if(length(ids)>2L*limit) ids <- ids[unique(round(seq(1,length(ids),length.out=2L*limit)))]
  panels <- split(ids,ceiling(seq_along(ids)/limit))
  lapply(seq_along(panels),function(i) {
    shown <- d[d$ID %in% panels[[i]],,drop=FALSE]
    plot <- ggplot2::ggplot(shown,ggplot2::aes(TIME,DV)) +
      ggplot2::geom_point(size=.8) + ggplot2::geom_line(ggplot2::aes(y=IPRED),colour="#255D91",na.rm=TRUE) +
      ggplot2::facet_wrap(~ID,scales="free_y",ncol=4) + ggplot2::labs(x=time_label,y=ep$axis) +
      ggplot2::theme_bw()
    list(plot=plot,caption=paste0("Individual fits (display subset): ",ep$label," (",i," of ",length(panels),")"),height=6)
  })
}

pmx_nlme_ebe_plot <- function(fit) {
  eta <- as.data.frame(fit$eta)
  fields <- setdiff(names(eta),"ID")
  if(!nrow(eta) || !length(fields)) return(NULL)
  d <- do.call(rbind,lapply(fields,function(v) data.frame(Effect=v,EBE=eta[[v]])))
  ggplot2::ggplot(d,ggplot2::aes(EBE)) + ggplot2::geom_histogram(bins=20L,fill="#255D91",colour="white") +
    ggplot2::facet_wrap(~Effect,scales="free",ncol=3) + ggplot2::labs(x="Empirical Bayes estimate",y="Subjects") +
    ggplot2::theme_bw()
}

pmx_nlme_vpc_sim <- function(result,records,n,seed) {
  d <- records$observed
  if(any(vapply(intersect(c("CENS","NMCENS"),names(d)),function(v) any(d[[v]]!=0,na.rm=TRUE),TRUE)))
    stop("Censored observations require a study-configured censored VPC")
  warnings <- character()
  solver_log <- capture.output(sim <- withCallingHandlers(
    as.data.frame(nlmixr2est::vpcSim(nlmixr2est::nlmixrClone(result$final),
      n=n,pred=TRUE,seed=seed,nretry=0L,cores=1L)),
    warning=function(w) { warnings <<- unique(c(warnings,conditionMessage(w))); invokeRestart("muffleWarning") }))
  solver_log <- grep("warning|illegal|failed",solver_log,value=TRUE,ignore.case=TRUE)
  if(length(solver_log)) warnings <- unique(c(warnings,solver_log))
  failed <- grep("illegal|non.?finite|excess work|convergence fail|solver fail",warnings,ignore.case=TRUE,value=TRUE)
  if(length(failed)) {
    message("REPORT_VPC_SOLVER: ",paste(head(failed,2L),collapse=" "))
    stop("Numerical integration errors prevented a valid VPC or pcVPC.",call.=FALSE)
  }
  key <- match(sim$nlmixrRowNums,d$PMX_SOURCE_ROW)
  sim <- sim[!is.na(key),,drop=FALSE]
  key <- key[!is.na(key)]
  if(!nrow(sim) || length(unique(sim$sim.id))!=n || anyNA(sim$sim.id) ||
     nrow(sim)!=n*nrow(d) || anyDuplicated(data.frame(Replicate=sim$sim.id,Row=key)) ||
     any(as.character(sim$id)!=as.character(d$ID[key])) ||
     !isTRUE(all.equal(as.numeric(sim$time),as.numeric(d$TIME[key]),tolerance=1e-8)) ||
     any(!is.finite(sim$sim)) || any(!is.finite(sim$pred)))
    stop("Each VPC replicate must reproduce the frozen observation rows, IDs and times with finite predictions")
  attr(sim,"warnings") <- warnings
  sim
}

pmx_nlme_vpc_plots <- function(d,sim,ep,time_label,bins) {
  key <- match(sim$nlmixrRowNums,d$PMX_SOURCE_ROW)
  sim <- sim[!is.na(key),,drop=FALSE]
  key <- key[!is.na(key)]
  by_rep <- order(sim$sim.id,key)
  sim <- data.frame(rep=sim$sim.id[by_rep],IPRED=pmx_nlme_scale(sim$sim[by_rep],ep))
  if(any(!is.finite(sim$IPRED))) stop("Non-finite simulated values on the display scale")
  axis <- as.character(ep$vpc_axis)
  if(!length(axis) || is.na(axis)) {
    log_response <- identical(as.character(ep$role),"response") &&
      identical(as.character(ep$observed_axis),"log10")
    axis <- if(identical(as.character(ep$scale),"exp") || log_response) "log10" else "linear"
  }
  if(!axis %in% c("linear","log10")) stop("NLME_ENDPOINTS: vpc_axis must be linear or log10")
  log_axis <- axis=="log10"
  if(log_axis && any(c(d$DV,sim$IPRED)<=0))
    stop("A logarithmic VPC requires positive observed and simulated values")
  obs <- data.frame(ID=d$ID,time=d$TIME,DV=d$DV,PRED=d$PRED)
  vpc <- pmx_vpc_binning(obs,sim,bins)
  fit_plot <- function(x,y) {
    stat <- tidyvpc::vpcstats(x,qpred=c(.05,.5,.95))
    p <- plot(stat,show.points=TRUE) + ggplot2::labs(x=time_label,
      y=y,title=NULL,subtitle=NULL)
    if(log_axis) p <- p+ggplot2::scale_y_log10(breaks=pmx_fit_log_breaks,labels=pmx_fit_log_labels) +
      ggplot2::theme(legend.box="vertical",legend.box.just="left")
    p
  }
  plots <- list(list(plot=fit_plot(vpc,ep$axis),caption=paste("Visual predictive check:",ep$label)))
  if(!all(is.finite(obs$PRED) & obs$PRED>0)) {
    attr(plots,"pcvpc_note") <- "Prediction correction requires positive finite reference predictions."
  } else {
    varies <- vapply(split(obs$PRED,vpc$obs$bin),function(x) max(x)>min(x)*(1+1e-8),TRUE)
    if(any(varies)) {
      plots[[2L]] <- list(plot=fit_plot(tidyvpc::predcorrect(vpc,pred=PRED),ep$axis),
        caption=paste("Prediction-corrected visual predictive check:",ep$label))
    } else {
      attr(plots,"pcvpc_note") <- "The reference predictions are constant within each time bin. Prediction correction would reproduce the VPC."
    }
  }
  plots
}

pmx_nlme_structure <- function(ctl) {
  block <- function(name) {
    text <- sub(paste0("^\\s*\\$",name,"\\b"),"",pmx_ctl_block(ctl,name),ignore.case=TRUE)
    lines <- trimws(strsplit(text,"\n",fixed=TRUE)[[1]])
    lines[nzchar(lines)]
  }
  compartments <- paste(block("MODEL"),collapse=" ")
  pattern <- "\\bCOMP(?:ARTMENT)?\\s*=?\\s*\\([^)]*\\)"
  compartments <- regmatches(compartments,gregexpr(pattern,compartments,ignore.case=TRUE,perl=TRUE))[[1L]]
  items <- list(block("SUBROUTINES"),compartments,c(block("DES"),block("AES")),
    grep("^A_0\\s*\\(",block("PK"),value=TRUE,ignore.case=TRUE),c(block("ERROR"),block("PRED")))
  if(!any(lengths(items))) return(NULL)
  data.frame(Component=rep(c("Model routine","Compartment","Dynamics","Initial condition","Observation"),lengths(items)),
    Specification=unlist(items,use.names=FALSE))
}

pmx_nlme_diagram <- function(ctl,cfg,endpoints,templates) {
  diagram <- cfg$NLME_MODEL_DIAGRAM
  if(!is.null(diagram)) {
    if(!is.character(diagram) || length(diagram)!=1L || is.na(diagram) ||
       !grepl("\\.(png|jpe?g)$",diagram,ignore.case=TRUE) || !file.exists(diagram))
      stop("NLME_MODEL_DIAGRAM requires an existing PNG or JPEG")
    return(list(png=diagram))
  }
  layout <- cfg$NLME_DIAGRAM_PROFILE
  if(is.null(layout)) {
    code <- toupper(paste(sub(";.*","",readLines(ctl,warn=FALSE)),collapse="\n"))
    has <- function(x) grepl(paste0("\\b(?:",x,")\\b"),code,perl=TRUE)
    layout <- if(has("KSS|TVKSS|KON|TVKON|KD|TVKD") && has("KINT|TVKINT")) "tmdd" else
      if(has("ALPHA0|TVALPHA0|W1|KG|TVKG")) "tgi" else
      if(any(endpoints$role=="concentration") && any(endpoints$role=="response")) "pkpd" else
      if(all(endpoints$role=="concentration")) "ppk" else NULL
  }
  if(is.null(layout)) return(NULL)
  spec <- pmx_diagram_spec(ctl,layout)
  counts <- pmx_nlme_structure(ctl)
  declared <- sum(counts$Component=="Compartment")
  if(declared) {
    expected <- 1L + spec$peripheral + switch(spec$route,oral=1L,parallel=2L,0L)
    expected <- expected + switch(spec$family,ppk=0L,
      pkpd=as.integer(spec$pd %in% c("turnover","effect")),
      tmdd=if(spec$binding_model %in% c("full","irreversible")) 2L else 1L,
      tgi=if(identical(spec$tgi,"transit")) 4L else 1L)
    if(declared!=expected)
      stop("The library diagram does not represent all declared compartments. Supply a source-matched NLME_MODEL_DIAGRAM.")
  }
  pmx_model_diagram(ctl,layout,template_dir=templates,
    out_dir=file.path(tempdir(),"model_structure"),show_title=FALSE)
}

pmx_nlme_binding <- function(result,cfg,endpoints) {
  binding <- cfg$NLME_OCCUPANCY
  code <- toupper(gsub("[[:blank:]]","",sub(";.*","",result$ctl)))
  estimate <- pmx_fixed_coefficients(result$final$theta,pmx_fixed_theta(result$ctl))
  theta <- stats::setNames(as.numeric(estimate),sub("^T[.]","",toupper(names(estimate))))
  derived <- NULL
  if(any(grepl("^KSYN=KDEG\\*RSS$",code)) && all(c("TVKDEG","TVRSS") %in% names(theta)))
    derived <- data.frame(Quantity="Baseline target synthesis rate",Expression="TVKDEG × TVRSS",
      Estimate=unname(theta["TVKDEG"]*theta["TVRSS"]))
  if(is.null(binding)) {
    relation <- c(TVKSS="^P=RTOT\\*L/\\(KSS\\+L\\)$",TVKD="^P=RTOT\\*L/\\(KD\\+L\\)$")
    hit <- names(relation)[vapply(relation,function(x) any(grepl(x,code)),TRUE)]
    endpoint <- which(grepl("free.*(drug|ligand)|(drug|ligand).*free",endpoints$label,ignore.case=TRUE))
    if(length(hit)==1L && length(endpoint)==1L)
      binding <- list(endpoint=endpoints$index[endpoint],parameter=hit)
  }
  if(is.null(binding)) return(list(table=derived,occupancy=NULL))
  ep <- endpoints[as.character(endpoints$index)==as.character(binding$endpoint),,drop=FALSE]
  k <- unname(theta[toupper(binding$parameter)])
  if(nrow(ep)!=1L || length(k)!=1L || !is.finite(k) || k<=0 || ep$role!="concentration")
    stop("NLME_OCCUPANCY requires a concentration endpoint and a positive fitted binding constant in the same units")
  derived <- rbind(derived,data.frame(Quantity="Binding constant",Expression=toupper(binding$parameter),Estimate=k))
  list(table=derived,occupancy=list(endpoint=ep,k=k))
}


pmx_nlme_response_plan <- function(records) {
  ep <- records$endpoints
  time <- ep$efficacy_time
  if(is.null(time)) time <- rep(NA_real_,nrow(ep))
  if(!is.numeric(time) || any(!is.na(time) & (!is.finite(time) | time<=0 | ep$role!="response")))
    stop("NLME_ENDPOINTS: efficacy_time requires a positive time for a response endpoint")
  i <- which(ep$role=="response")
  plans <- lapply(i,function(j) {
    d <- records$observed[records$observed[[records$selector]]==ep$index[j],,drop=FALSE]
    visits <- split(d$TIME[is.finite(d$TIME)],as.character(d$ID[is.finite(d$TIME)]))
    first <- vapply(visits,min,0)
    last <- vapply(visits,max,0)
    if(!length(last)) return(NULL)
    limit <- if(is.na(time[j])) c(min(first),max(last)) else c(0,max(last-first))
    if(!is.na(time[j]) && time[j]>limit[2L])
      stop("The efficacy time exceeds follow-up for ",ep$label[j])
    if(diff(limit)<=0) return(NULL)
    list(first=first,last=last,time=time[j],
      grid=sort(unique(c(seq(limit[1L],limit[2L],length.out=161L),time[j]))))
  })
  stats::setNames(plans,as.character(ep$index[i]))
}

pmx_nlme_profiles <- function(result,records,cfg) {
  fit <- nlmixr2est::nlmixrClone(result$final)
  source <- as.data.frame(fit$origData)
  names(source) <- tolower(names(source))
  if(!all(c("id","time","evid","amt","cmt") %in% names(source)))
    stop("Recorded dose events and native event fields are required")
  obs <- records$observed
  ends <- records$endpoints
  selector <- records$selector
  if(nrow(source)!=nrow(records$aug) ||
     any(as.character(source$id[obs$PMX_SOURCE_ROW])!=as.character(obs$ID)) ||
     !isTRUE(all.equal(source$time[obs$PMX_SOURCE_ROW],obs$TIME,check.attributes=FALSE)))
    stop("Native event records do not match the fit observation identities")
  args <- as.data.frame(fit$eta)
  if(!"ID" %in% names(args)) args <- data.frame(ID=unique(source$id))
  cov_names <- setdiff(intersect(tolower(fit$ui$covariates),names(source)),
    c("id","time","cmt","dvid","nmcmt","nmdvid","amt","rate","evid","mdv","ii","addl","ss","dv","cens","limit"))
  model <- fit$simulationModel
  pars <- fit$theta
  err <- rownames(fit$simulationSigma)
  pars[err] <- rep(0,length(err))
  observed_endpoints <- c("cmt","dvid","nmcmt","nmdvid")
  selectors <- intersect(observed_endpoints,names(source))
  dose_fields <- intersect(c("rate","ii","addl","ss"),names(source))
  base_window <- cfg$NLME_EXPOSURE_WINDOW
  if(!is.null(base_window) && (!is.numeric(base_window) || length(base_window)!=1L ||
      !is.finite(base_window) || base_window<=0))
    stop("NLME_EXPOSURE_WINDOW must be a positive duration in the study time unit")
  pick <- split(seq_len(nrow(source)),as.character(source$id))
  windows <- vapply(pick,function(ix) {
    dose <- source$time[ix][which(source$evid[ix] %in% c(1L,4L))]
    follow <- obs$TIME[as.character(obs$ID)==as.character(source$id[ix[1]])]
    if(length(follow)) max(follow)-min(if(length(dose)) dose else follow) else NA_real_
  },0.0)
  window <- if(!is.null(base_window)) base_window else max(c(NA_real_,windows),na.rm=TRUE)
  if(!is.finite(window) || window<=0) stop("No positive sampling window after the recorded doses")
  values <- list()
  trajectories <- list()
  audit <- list()
  response <- pmx_nlme_response_plan(records)
  for(id in names(pick)) {
    one <- function() {
      individual <- source[pick[[id]],,drop=FALSE]
      doses <- individual[which(individual$evid!=0),,drop=FALSE]
      first_dose <- which(doses$evid %in% c(1L,4L) & is.finite(doses$amt) & doses$amt>0)
      if(any(!is.finite(doses$time))) stop("Invalid event time")
      admin <- which(doses$evid %in% c(1L,4L))
      if(any(!is.finite(doses$amt[admin]))) stop("Missing quantity on an administration record")
      study_obs <- obs[as.character(obs$ID)==id,,drop=FALSE]
      if(!nrow(study_obs)) stop("No native observations for this subject")
      no_dose <- !length(first_dose)
      if(no_dose) doses <- doses[!seq_len(nrow(doses)) %in% admin,,drop=FALSE]
      for(v in cov_names) {
        x <- unique(individual[[v]][!is.na(individual[[v]])])
        if(length(x)!=1L) stop("Missing or time-varying model covariate: ",v)
        individual[[v]] <- x
        doses[[v]] <- rep(x,nrow(doses))
      }
      random <- args[as.character(args$ID)==id,,drop=FALSE]
      theta <- pars
      terms <- setdiff(names(random),"ID")
      if(nrow(random)!=1L || any(!is.finite(unlist(random[terms],use.names=FALSE))))
        stop("Frozen individual effects are unavailable")
      theta[terms] <- as.numeric(random[1,terms])
      start <- if(no_dose) min(study_obs$TIME) else min(doses$time[first_dose])
      stop_time <- start+window
      doses <- doses[doses$time<=stop_time,,drop=FALSE]
      points <- sort(unique(c(seq(start,stop_time,length.out=241),doses$time[doses$time>=start])))
      row_offset <- 0L
      grid <- lapply(seq_len(nrow(ends)),function(i) {
        if(no_dose && ends$role[i]=="concentration") return(NULL)
        ep_obs <- study_obs[study_obs[[selector]]==ends$index[i],,drop=FALSE]
        if(!nrow(ep_obs)) return(NULL)
        rows <- source[ep_obs$PMX_SOURCE_ROW,,drop=FALSE]
        mapping <- unique(rows[selectors])
        if(nrow(mapping)!=1L || anyNA(mapping)) stop("Ambiguous native observation selectors")
        plan <- response[[as.character(ends$index[i])]]
        times <- points
        if(ends$role[i]=="response") {
          if(is.null(plan)) return(NULL)
          first <- plan$first[[id]]
          last <- plan$last[[id]]
          if(is.na(plan$time)) {
            times <- sort(unique(c(first,plan$grid[plan$grid>=first & plan$grid<=last],last)))
          } else {
            times <- first + plan$grid[plan$grid<=last-first+1e-8]
          }
        }
        x <- individual[rep(1L,length(times)),,drop=FALSE]
        for(v in selectors) x[[v]] <- mapping[[v]][1L]
        x$time <- times
        for(v in c("evid","amt",dose_fields,intersect(c("mdv","cens","limit","dv"),names(x)))) x[[v]] <- 0
        x$PMX_REPORT_ROW <- row_offset+seq_along(times)
        row_offset <<- row_offset+length(times)
        x
      })
      doses$PMX_REPORT_ROW <- rep(0L,nrow(doses))
      events <- rbind(doses,do.call(rbind,grid))
      if(!any(events$PMX_REPORT_ROW>0L)) stop("No response endpoint to profile without a positive recorded dose")
      events <- events[order(events$time,-as.integer(events$evid!=0)),,drop=FALSE]
      warnings <- character()
      x <- withCallingHandlers(as.data.frame(rxode2::rxSolve(model,params=theta,events=events,
        atol=1e-12,rtol=1e-10,cores=1L,addDosing=TRUE,subsetNonmem=FALSE,keep="PMX_REPORT_ROW",
        omega=NA,sigma=NA)),
        warning=function(w) { warnings <<- unique(c(warnings,conditionMessage(w))); invokeRestart("muffleWarning") })
      if(length(warnings)) stop(paste(warnings,collapse="; "))
      curves <- list()
      out <- lapply(seq_len(nrow(ends)),function(i) {
        if(is.null(grid[[i]])) return(NULL)
        ep <- ends[i,]
        map <- x[!is.na(x$PMX_REPORT_ROW) & x$PMX_REPORT_ROW>0L,,drop=FALSE]
        if(anyDuplicated(map$PMX_REPORT_ROW)) stop("Duplicate predictions for a simulation grid row")
        take <- match(grid[[i]]$PMX_REPORT_ROW,map$PMX_REPORT_ROW)
        if(anyNA(take) || !"ipredSim" %in% names(map)) stop("Incomplete predictions on the simulation grid")
        pred <- pmx_nlme_scale(map$ipredSim[take],ep)
        plan <- response[[as.character(ep$index)]]
        if(any(!is.finite(pred))) stop("Non-finite prediction on the simulation grid")
        if(!is.null(plan)) {
          first <- plan$first[[id]]
          landmark <- !is.na(plan$time)
          time <- grid[[i]]$time
          if(landmark) time <- head(plan$grid,length(time))
          curves[[as.character(ep$index)]] <<- data.frame(ID=id,Index=as.character(ep$index),Time=time,Value=pred)
          if(!landmark || first>start || pred[1L]<=0) return(NULL)
          hit <- match(plan$time,time)
          if(is.na(hit)) return(NULL)
          metric <- 100*(pred[hit]/pred[1L]-1)
          names_metric <- "Change from baseline"
          metric_window <- plan$time
        } else {
          metric <- pmx_fit_profile_metrics(data.frame(time=points,value=pred),"value",identity,start,window)
          if(any(!is.finite(metric))) stop("Non-finite prediction on the simulation grid")
          names_metric <- c("Cmax","Cavg","Clast")
          metric_window <- window
        }
        data.frame(ID=id,Endpoint=ep$label,Index=as.character(ep$index),Role=ep$role,
          Metric=names_metric,Value=as.numeric(metric),Window=metric_window,
          Regimen=if(no_dose) "No positive administration recorded" else "Recorded dosing",
          SingleDose=if(length(first_dose)==1L && sum(individual$evid!=0,na.rm=TRUE)==1L &&
            !any(doses$addl>0,na.rm=TRUE) && !any(doses$ss>0,na.rm=TRUE)) doses$amt[first_dose] else NA_real_,
          DoseCMT=if(length(first_dose)==1L) doses$cmt[first_dose] else NA_real_)
      })
      list(values=do.call(rbind,out),trajectories=do.call(rbind,curves))
    }
    value <- tryCatch(one(),error=function(e)e)
    if(inherits(value,"error")) audit[[id]] <- data.frame(ID=id,Reason=conditionMessage(value))
    else {
      values[[id]] <- value$values
      trajectories[[id]] <- value$trajectories
    }
  }
  measurements <- do.call(rbind,values)
  curves <- do.call(rbind,trajectories)
  for(index in names(response)) {
    plan <- response[[index]]
    if(!is.null(plan) && !is.na(plan$time) && !any(measurements$Index==index))
      stop("No predictions supported at the efficacy time for endpoint ",index)
  }
  list(values=measurements,trajectories=curves,unavailable=do.call(rbind,audit),window=window)
}

pmx_nlme_efficacy_plots <- function(profiles,observed,endpoints,time_label) {
  curves <- profiles$trajectories
  if(!NROW(curves)) return(list())
  by_dose <- "DOSE" %in% names(observed) && any(!is.na(observed$DOSE) & nzchar(as.character(observed$DOSE)))
  if(by_dose) {
    dose <- pmx_fit_baseline_view(observed,"DOSE")
    curves$Group <- pmx_generic_dose_group(dose$DOSE)[match(curves$ID,as.character(dose$ID))]
  } else curves$Group <- "All subjects"
  plots <- lapply(unique(curves$Index),function(index) {
    ep <- endpoints[as.character(endpoints$index)==index,,drop=FALSE]
    d <- curves[curves$Index==index & !is.na(curves$Group),,drop=FALSE]
    if(!nrow(d)) stop("No dose groups match the efficacy predictions for ",ep$label)
    band <- dplyr::summarise(dplyr::group_by(d,Group,Time),Median=median(Value),
      Q1=unname(stats::quantile(Value,.25)),Q3=unname(stats::quantile(Value,.75)),.groups="drop")
    landmark <- length(ep$efficacy_time)>0L && !is.na(ep$efficacy_time)
    p <- ggplot2::ggplot(band,ggplot2::aes(Time,Median,colour=Group,fill=Group)) +
      ggplot2::geom_ribbon(ggplot2::aes(ymin=Q1,ymax=Q3),alpha=.15,colour=NA) +
      ggplot2::geom_line(linewidth=.75) +
      ggplot2::labs(x=if(landmark) sub("^Time","Time since baseline",time_label) else time_label,y=ep$axis,
        colour="Dose group",fill="Dose group") + ggplot2::theme_bw() +
      ggplot2::theme(legend.position=if(by_dose) "bottom" else "none")
    if(landmark) p <- p + ggplot2::geom_vline(xintercept=ep$efficacy_time,linetype=2,colour="grey45")
    if(identical(as.character(ep$exposure_axis),"log10") && all(d$Value>0))
      p <- p + ggplot2::scale_y_log10(breaks=pmx_fit_log_breaks,labels=pmx_fit_log_labels)
    list(plot=p,caption=paste(c("Model-predicted",ep$label,"over time",if(by_dose) "by dose group"),collapse=" "))
  })
  plots
}

pmx_nlme_exposure_plots <- function(profiles,observed,endpoints,spec) {
  d <- profiles$values
  if(is.null(d) || !nrow(d)) return(list())
  dictionary <- if(is.data.frame(spec)) spec[spec$type %in% c("continuous","categorical"),,drop=FALSE] else NULL
  labels <- pmx_fit_metadata()$levels
  variables <- intersect(c("DOSE",pmx_generic_covariates(observed,dictionary)),names(observed))
  base <- pmx_fit_baseline_view(observed,variables)
  plots <- list()
  for(v in variables) {
    groups <- base[[v]]
    definition <- dictionary[which(toupper(dictionary$variable)==v),,drop=FALSE]
    label <- if(NROW(definition) && !is.na(definition$label[1])) definition$label[1] else if(v=="DOSE") "Dose group" else v
    continuous <- identical(definition$type[1],"continuous")
    xlab <- if(continuous) unname(pmx_fit_covariate_labels(stats::setNames(label,v))) else label
    if(v=="DOSE") groups <- pmx_generic_dose_group(groups)
    else if(continuous) groups <- pmx_fit_impact_groups(v,groups)
    else {
      raw <- as.character(groups)
      mapped <- unname(labels[[v]][raw])
      if(!length(mapped)) mapped <- rep(NA_character_,length(raw))
      text <- !is.na(raw) & !grepl("^[+-]?[0-9]+(?:[.][0-9]+)?$",raw,perl=TRUE)
      mapped[is.na(mapped) & text] <- raw[is.na(mapped) & text]
      groups <- factor(mapped)
    }
    d$Group <- groups[match(d$ID,as.character(base$ID))]
    for(i in seq_len(nrow(endpoints))) {
      ep <- endpoints[i,]
      show <- d[d$Index==as.character(ep$index) & !is.na(d$Group),,drop=FALSE]
      if(length(unique(show$Group))<2L) next
      efficacy <- all(show$Metric=="Change from baseline")
      if(efficacy) {
        groups <- droplevels(as.factor(show$Group))
        counts <- table(groups)
        levels(groups) <- paste0(levels(groups),"\n(n = ",as.integer(counts),")")
        ratio <- identical(as.character(ep$exposure_axis),"log10") && all(show$Value> -100)
        shown <- data.frame(Group=groups,EXPO=if(ratio) 1+show$Value/100 else show$Value)
        spec_plot <- list(data=shown,variable="Group",height=4.5,
          ylab=if(ratio) paste(ep$label,"/ baseline") else "Change from baseline (%)")
        reference <- if(ratio) 1 else 0
        p <- pmx_fit_covariate_plot(spec_plot,xlab,log_axis=ratio) +
          ggplot2::geom_hline(yintercept=reference,linetype=2,colour="grey40") +
          ggplot2::expand_limits(y=reference)
        unit <- sub("^Time \\((.*)\\)$","\\1",pmx_fit_time_label(spec))
        time <- unique(show$Window)
        caption_time <- if(tolower(unit) %in% c("d","day","days")) paste("day",time) else
          paste(time,if(unit=="Time") "study time units" else unit,"after baseline")
        measure <- if(ratio) paste(ep$label,"ratio to baseline") else paste("change in",ep$label,"from baseline")
        spec_plot$caption <- paste("Model-predicted",measure,"at",caption_time,"by",label)
      } else {
        axis <- as.character(ep$exposure_axis)
        if(!length(axis) || is.na(axis)) {
          log_response <- identical(as.character(ep$role),"response") &&
            identical(as.character(ep$observed_axis),"log10")
          axis <- if(log_response) "log10" else "linear"
        }
        if(!axis %in% c("linear","log10")) stop("NLME_ENDPOINTS: exposure_axis must be linear or log10")
        log_axis <- axis=="log10" && all(show$Value>0)
        shown <- data.frame(Group=show$Group,EXPO=show$Value,METRIC=show$Metric,ROLE="PK",BASIS="recorded-regimen")
        spec_plot <- pmx_fit_covariate_figures(shown,c(Group=""),c(Group=label),c(PK=as.character(ep$label)),
          c(PK=ep$axis),positive_roles=character(),panel_width=2.6)[[1L]]
        p <- pmx_fit_covariate_plot(spec_plot,xlab,log_axis=log_axis)
      }
      evidence <- if(v=="DOSE") {
        show$Unit <- if(efficacy) "%" else ep$unit
        show$Metric <- unname(c(Cmax="Peak concentration",Cavg="Average concentration",Clast="End-of-window concentration",
          "Change from baseline"="Change from baseline")[as.character(show$Metric)])
        dplyr::summarise(dplyr::group_by(show,Endpoint,Group,Metric,Unit,Window),
          Subjects=dplyr::n_distinct(ID),Median=median(Value),Q1=unname(stats::quantile(Value,.25)),
          Q3=unname(stats::quantile(Value,.75)),.groups="drop")
      }
      plots[[length(plots)+1L]] <- list(plot=p,caption=spec_plot$caption,height=spec_plot$height,
        dose_evidence=evidence,variable=v,label=label)
    }
  }
  plots
}

pmx_nlme_dose_auc <- function(profiles,observed,endpoints) {
  d <- profiles$values
  if(is.null(d) || !"DOSE" %in% names(observed)) return(list())
  baseline <- pmx_fit_baseline_view(observed,"DOSE")
  d$Group <- baseline$DOSE[match(d$ID,as.character(baseline$ID))]
  plots <- list()
  for(i in which(endpoints$role=="concentration")) {
    ep <- endpoints[i,]
    show <- d[which(d$Index==as.character(ep$index) & d$Metric=="Cavg" &
      is.finite(d$SingleDose) & d$SingleDose>0 & !is.na(d$Group)),,drop=FALSE]
    if(length(unique(show$Group))<2L || length(unique(show$DoseCMT))!=1L || any(show$Value<0)) next
    show$NormalizedAUC <- show$Value*show$Window/show$SingleDose
    p <- ggplot2::ggplot(show,ggplot2::aes(factor(Group),NormalizedAUC)) +
      ggplot2::geom_boxplot(fill="steelblue",alpha=.55) +
      ggplot2::labs(x="Dose group",y="Model-predicted AUC / administered amount") + ggplot2::theme_bw()
    plots[[length(plots)+1L]] <- list(plot=p,caption=paste("Dose-normalized partial AUC:",ep$label))
  }
  plots
}
