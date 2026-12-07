pmx_regression_model <- function(engine,formula,data) {
  if(!engine %in% c("linear","mixed","logistic","cox")) stop("Unsupported regression engine: ",engine)
  if(engine=="mixed") {
    fit <- pmx_regression_checked(lme4::lmer(formula,data=data,REML=FALSE,na.action=na.fail))
    if(lme4::isSingular(fit) || length(fit@optinfo$conv$lme4$messages))
      stop("REGRESSION_FIT_UNUSABLE: singular or nonconverged mixed model")
    return(fit)
  }
  pmx_regression_checked(switch(engine,
    linear=stats::lm(formula,data=data,na.action=na.fail),
    logistic=stats::glm(formula,data=data,family=stats::binomial(),na.action=na.fail),
    cox=survival::coxph(formula,data=data,model=TRUE,na.action=na.fail)))
}

pmx_regression_estimates <- function(fit) {
  co <- if(inherits(fit,"merMod")) lme4::fixef(fit) else stats::coef(fit)
  se <- sqrt(diag(as.matrix(stats::vcov(fit))))[names(co)]
  data.frame(term=names(co),estimate=unname(co),se=unname(se),
    lower=unname(co-1.96*se),upper=unname(co+1.96*se),row.names=NULL)
}

pmx_regression_search <- function(spec,data,review,max_rse=pmx_covariate_rse_limit()) {
  engine <- spec$engine
  if(!is.character(engine) || length(engine)!=1L || !engine %in% c("linear","mixed","logistic","cox"))
    stop("REGRESSION_CONFIG: engine must be linear, mixed, logistic, or cox")
  if(is.null(spec$formula)) stop("REGRESSION_CONFIG: provide a response formula")
  base_formula <- stats::as.formula(spec$formula,env=environment())
  if(length(base_formula)!=3L) stop("REGRESSION_CONFIG: a response is required")
  optional <- spec$candidates
  if(is.null(optional)) optional <- character()
  if(!is.character(optional) || anyNA(optional) || anyDuplicated(optional) ||
     any(!optional %in% review$variable[review$role %in% c("continuous","categorical")]) ||
     any(optional %in% all.vars(base_formula)))
    stop("REGRESSION_CONFIG: optional candidates must be distinct reviewed columns outside the base formula")
  if(any(make.names(optional)!=optional)) stop("REGRESSION_CONFIG: use syntactic names for candidate columns")
  needed <- unique(c(all.vars(base_formula),optional))
  if(any(!needed %in% names(data)))
    stop("REGRESSION_CONFIG: columns absent: ",paste(setdiff(needed,names(data)),collapse=", "))
  model_data <- data[,needed,drop=FALSE]
  categories <- intersect(needed,review$variable[review$role=="categorical"])
  levels <- spec$levels
  if(!is.null(levels) && (!is.list(levels) || is.null(names(levels)) ||
     anyDuplicated(names(levels)) || any(!names(levels) %in% categories)))
    stop("REGRESSION_CONFIG: levels must be named categorical fields")
  for(v in categories) {
    order <- levels[[v]]
    if(!is.null(order) && (!is.character(order) || anyNA(order) ||
       anyDuplicated(order) || !all(stats::na.omit(unique(as.character(model_data[[v]]))) %in% order)))
      stop("REGRESSION_CONFIG: invalid configured factor levels for ",v)
    if(is.null(order)) model_data[[v]] <- factor(model_data[[v]]) else
      model_data[[v]] <- factor(model_data[[v]],levels=order)
  }
  rows <- complete.cases(model_data)
  for(v in names(model_data)[vapply(model_data,is.numeric,TRUE)])
    rows <- rows & is.finite(model_data[[v]])
  model_data <- droplevels(model_data[rows,,drop=FALSE])
  for(v in names(levels)) if(!levels[[v]][1L] %in% base::levels(model_data[[v]]))
    stop("REGRESSION_CONFIG: configured reference has no complete observations for ",v)
  if(!nrow(model_data)) stop("REGRESSION_CONFIG: no complete observations for the declared model and candidates")
  fitted <- function(terms) {
    formula <- base_formula
    for(term in terms) formula[[3L]] <- call("+",formula[[3L]],as.name(term))
    fit <- pmx_regression_model(engine,formula,model_data)
    if(stats::nobs(fit)!=nrow(model_data) || !is.finite(stats::BIC(fit)))
      stop("REGRESSION_FIT_UNUSABLE: unexpected sample or non-finite BIC")
    fit
  }
  base <- final <- fitted(character())
  retained <- character()
  trials <- list()
  for(direction in c("Forward","Backward")) repeat {
    candidates <- if(direction=="Forward") setdiff(optional,retained) else retained
    if(!length(candidates)) break
    fits <- lapply(candidates,function(v) tryCatch(
      fitted(if(direction=="Forward") c(retained,v) else setdiff(retained,v)),error=identity))
    failed <- vapply(fits,inherits,TRUE,"error")
    bics <- vapply(fits,function(x) if(inherits(x,"error")) NA_real_ else stats::BIC(x),0)
    change <- bics-stats::BIC(final)
    selected <- rep(FALSE,length(candidates))
    eligible <- which(is.finite(change) & change<0)
    status <- ifelse(failed,"Not estimable","Evaluated")
    for(i in eligible[order(change[eligible])]) {
      terms <- if(direction=="Forward") c(retained,candidates[i]) else setdiff(retained,candidates[i])
      problem <- pmx_rse_issue(pmx_regression_covariate_rse(fits[[i]],terms),max_rse)
      if(!nzchar(problem)) {selected[i] <- TRUE; break}
      status[i] <- problem
    }
    trials[[length(trials)+1L]] <- data.frame(Direction=direction,Candidate=candidates,
      N=nrow(model_data),BIC=bics,Delta_BIC=change,Selected=selected,Status=status,check.names=FALSE)
    if(!any(selected)) break
    v <- candidates[selected]
    retained <- if(direction=="Forward") c(retained,v) else setdiff(retained,v)
    final <- fits[[which(selected)]]
  }
  list(base=base,final=final,data=model_data,retained=retained,search=do.call(rbind,trials),
    n=nrow(model_data),excluded=sum(!rows),engine=engine)
}

pmx_regression_variance <- function(fit) {
  if(!inherits(fit,"merMod")) return(NULL)
  as.data.frame(lme4::VarCorr(fit))
}

pmx_regression_plot <- function(result,description) {
  fit <- result$final
  frame <- stats::model.frame(fit)
  if(result$engine=="cox") {
    d <- data.frame(fitted=as.numeric(stats::predict(fit,type="lp")),observed=as.numeric(residuals(fit,type="martingale")))
    return(ggplot2::ggplot(d,ggplot2::aes(fitted,observed)) + ggplot2::geom_point() +
      ggplot2::geom_hline(yintercept=0) + ggplot2::theme_bw() +
      ggplot2::labs(x="Linear predictor",y="Martingale residual"))
  }
  y <- stats::model.response(frame)
  if(is.factor(y)) y <- as.integer(y)-1L
  d <- data.frame(fitted=as.numeric(stats::fitted(fit)),observed=as.numeric(y))
  ggplot2::ggplot(d,ggplot2::aes(fitted,observed)) + ggplot2::geom_point(alpha=.5) +
    ggplot2::geom_abline(slope=1,intercept=0) + ggplot2::theme_bw() +
    ggplot2::labs(x=if(result$engine=="logistic") "Fitted probability" else "Fitted",
      y="Observed") + ggplot2::theme(plot.margin=ggplot2::margin(10,10,10,10))
}
