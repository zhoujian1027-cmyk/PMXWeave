pmx_sequential_rows <- function(ctl, key) {
  body <- ctl_body(ctl,key)
  body <- trimws(body[nzchar(trimws(body))])
  pattern <- if(key=="THETA") "^([^[:space:]]+|\\([^)]*\\))[[:space:]]*(FIX(ED)?)?$" else
    "^[-+]?[0-9]*\\.?[0-9]+([eEdD][-+]?[0-9]+)?([[:space:]]+FIX(ED)?)?$"
  if(any(!grepl(pattern,body,ignore.case=TRUE)))
    stop("SEQUENTIAL_PK: use one ",key," entry per line; OMEGA and SIGMA must be diagonal")
  body
}

pmx_sequential_approve <- function(entries) {
  existing <- Sys.getenv("PMX_FIXED_APPROVED")
  Sys.setenv(PMX_FIXED_APPROVED=paste(c(existing,entries)[nzchar(c(existing,entries))],collapse=";"))
}

pmx_sequential_fix_ctl <- function(pk_fitted, response, omega, sigma) {
  source <- tempfile(fileext=".ctl",tmpdir=getwd())
  on.exit(unlink(source))
  writeLines(pk_fitted,source)
  pk_names <- toupper(pmx_theta_names(source))
  mapping <- list(THETA=match(pk_names,toupper(pmx_theta_names(response))),
                  OMEGA=omega,SIGMA=sigma)
  lines <- pmx_expand_records(readLines(response,warn=FALSE))
  block <- cumsum(grepl("^\\s*\\$",lines))
  keys <- toupper(sub("^\\s*\\$([A-Z0-9]+).*$","\\1",lines[grepl("^\\s*\\$",lines)],ignore.case=TRUE))
  code <- trimws(sub(";.*$","",lines))
  approvals <- character()
  for(key in names(mapping)) {
    values <- pmx_sequential_rows(source,key)
    target <- pmx_sequential_rows(response,key)
    slots <- mapping[[key]]
    if(!is.numeric(slots) || anyNA(slots) || any(!slots %in% seq_along(target)) ||
       anyDuplicated(slots) || length(slots)!=length(values))
      stop("SEQUENTIAL_PK: map every PK ",key," to a unique response-stage ",key)
    rows <- which(block %in% which(keys==key) & nzchar(code) & !grepl("^\\$",code))
    if(length(rows)!=length(target)) stop("SEQUENTIAL_PK: use a single ",key," record")
    for(i in seq_along(slots)) {
      line <- rows[slots[i]]
      value <- sub("[[:space:]]+FIX(ED)?$","",values[i],ignore.case=TRUE)
      if(key=="THETA" && startsWith(value,"("))
        value <- trimws(strsplit(sub("^\\((.*)\\)$","\\1",value),",",fixed=TRUE)[[1]][2])
      comment <- if(grepl(";",lines[line],fixed=TRUE)) sub("^[^;]*","",lines[line]) else ""
      lines[line] <- trimws(paste(value,"FIX ; PMX_FIXED: PK stage",comment))
      approvals <- c(approvals,sprintf("%s(%d)=%s",key,slots[i],value))
    }
  }
  list(lines=pmx_clean_ctl(lines),approvals=approvals,mapping=mapping)
}

pmx_sequential_pk <- function(model, config, targets, phase, fresh) {
  pk <- pmx_resolve("pk_stage.ctl")
  response <- pmx_resolve("sequential_response.ctl")
  if(!all(file.exists(c(pk,response))))
    stop("SEQUENTIAL_PK: provide pk_stage.ctl and sequential_response.ctl in the study")
  column <- config$endpoint_column
  code <- config$endpoint
  raw <- config$dv_column
  if(is.null(raw)) raw <- "DV"
  if(!is.character(column) || length(column)!=1L || !toupper(column) %in% c("DVID","CMT") ||
     !is.numeric(code) || length(code)!=1L || !is.finite(code) || code<1 || code!=floor(code))
    stop("SEQUENTIAL_PK: specify a single original DVID or CMT and its positive integer PK code")
  for(ctl in c(pk,response)) {
    for(key in c("THETA","OMEGA","SIGMA")) pmx_sequential_rows(ctl,key)
    pmx_validate_input_roles(ctl,model$data_csv)
    input <- strsplit(trimws(paste(ctl_body(ctl,"INPUT"),collapse=" ")),"[[:space:],]+")[[1]]
    header <- readLines(model$data_csv,n=1L,warn=FALSE)
    sep <- if(grepl("\t",header,fixed=TRUE)) "\t" else if(grepl(",",header,fixed=TRUE)) "," else if(grepl(";",header,fixed=TRUE)) ";" else ""
    fields <- names(read.table(text=header,sep=sep,nrows=0,header=TRUE,check.names=FALSE))
    dv_input <- grepl("^DV(=|$)",toupper(input)) & !grepl("=(DROP|SKIP)$",toupper(input))
    if(!identical(toupper(sub("^[@#]","",fields[dv_input])),toupper(raw)) ||
       any(grepl("\\b(?:LOG|LN|LOG10)\\s*\\(",ctl_body(ctl,"ERROR"),ignore.case=TRUE,perl=TRUE)))
      stop("SEQUENTIAL_PK: map the original-scale DV column in both controls and use raw predictions")
  }
  pk_names <- toupper(pmx_theta_names(pk))
  if(any(toupper(targets) %in% pk_names))
    stop("SEQUENTIAL_PK: SCM_PARAMETERS must contain only response parameters")
  response_ep <- pmx_native_endpoints(response)
  if(is.null(response_ep) || !startsWith(response_ep$selector,paste0(toupper(column),"=")))
    stop("SEQUENTIAL_PK: the response control must define separate native endpoint branches")
  levels <- as.integer(strsplit(sub("^[^=]*=","",response_ep$selector),",",fixed=TRUE)[[1]])
  pk_index <- match(code,levels)
  if(is.na(pk_index)) stop("SEQUENTIAL_PK: the response control has no PK branch for the specified code")
  pk_terms <- function(lines) {
    residual <- lines[grepl("~",lines,fixed=TRUE)]
    gsub("\\(sd[[:alnum:]_]*\\)","",sub("^.*~[[:space:]]*","",residual))
  }
  response_residuals <- response_ep$lines[grepl("~",response_ep$lines,fixed=TRUE)]
  indices <- function(line) as.integer(sub("^sd","",unlist(regmatches(line,gregexpr("sd[0-9]+",line)))))
  if(!identical(as.integer(config$sigma),indices(response_residuals[pk_index])) ||
     any(config$sigma %in% indices(response_residuals[-pk_index])) ||
     !identical(unname(pk_terms(pmx_endpoint(pk)$lines)),unname(pk_terms(response_residuals[pk_index]))))
    stop("SEQUENTIAL_PK: match the PK residual model and use separate residual terms for the response")
  pmx_sequential_fix_ctl(readLines(pk,warn=FALSE),response,config$omega,config$sigma)
  cache <- "_pk_stage.rds"
  dst <- "_sequential_base.ctl"
  signature <- list(md5=unname(tools::md5sum(c(model$data_csv,pk,response,contract_source,
    file.path(dirname(contract_source),"sequential_pk.R")))),config=config)
  previous <- if(file.exists(cache)) tryCatch(readRDS(cache),error=function(e) NULL)
  if(!fresh && !is.null(previous) && identical(previous$signature,signature)) {
    current <- previous
  } else {
    if(phase!="search") stop("SEQUENTIAL_PK: the PK checkpoint is missing or stale; complete the search stage")
    pk_model <- pmx_configure_model(model,pk,model$data_csv)
    data <- pk_model$read_data(model$data_csv)
    selector <- data[[tolower(column)]]
    if(is.null(selector)) stop("SEQUENTIAL_PK: original endpoint column is missing from the dataset")
    keep <- which(data$evid!=0 | (data$evid==0 & selector==code))
    observed <- data$evid[keep]==0 & data$mdv[keep]==0 & is.finite(data$dv[keep])
    if(!any(observed)) stop("SEQUENTIAL_PK: no observed PK records for the configured endpoint")
    keep <- keep[data$id[keep] %in% unique(data$id[keep[observed]])]
    cat(sprintf("SEQUENTIAL_PK_START %d PK observations\n",sum(observed)))
    ui <- pk_model$build(list())
    if(NROW(ui$predDf)!=1L) stop("SEQUENTIAL_PK: the first control must fit a single PK endpoint")
    warnings <- character()
    fit <- withCallingHandlers(pk_model$fit(ui,data[keep,,drop=FALSE],cov=FALSE),
      warning=function(w) {
        warnings <<- unique(c(warnings,conditionMessage(w)))
        invokeRestart("muffleWarning")
      })
    quality <- pmx_fit_quality(fit,warnings)
    if(!quality$ok) stop("SEQUENTIAL_PK: ",paste(quality$problems,collapse=" | "))
    if(length(quality$warnings)) cat("SEQUENTIAL_PK_WARNINGS ",paste(quality$warnings,collapse=" | "),"\n",sep="")
    fitted <- pmx_frozen_ctl(pk,fit)
    fixed <- pmx_sequential_fix_ctl(fitted,response,config$omega,config$sigma)
    current <- list(signature=signature,ctl=fixed,pk_ctl=fitted,fit=fit,quality=quality,n=sum(observed))
    temporary <- tempfile(tmpdir=getwd())
    saveRDS(current,temporary)
    if(!file.rename(temporary,cache)) stop("SEQUENTIAL_PK: could not save the PK checkpoint")
  }
  writeLines(current$pk_ctl,"_pk_stage_fitted.ctl")
  pmx_sequential_approve(current$ctl$approvals)
  writeLines(current$ctl$lines,dst)
  cat("SEQUENTIAL_PK_READY ",dst,"; PK population parameters fixed\n",sep="")
  list(ctl=dst,quality=current$quality,n=current$n)
}
