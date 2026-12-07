pmx_generic_section <- function(type,key) {
  section <- Filter(function(x) identical(x$id,paste0("pmx-section-",key)),pmx_generic_sections(type))
  if(length(section)!=1L) stop("Unknown section: ",key)
  section <- section[[1L]]
  pmx_generic_heading(section)
}

pmx_generic_heading <- function(section) {
  cat("\n\n",strrep("#",section$h), " ",section$t," {#",section$id,"}\n\n",sep="")
  invisible(section$t)
}

pmx_generic_text <- function(text) {
  if(length(text)) cat(paste(htmltools::htmlEscape(text),collapse="\n\n"),"\n\n",sep="")
}

pmx_generic_table <- function(table,caption) {
  if(!is.null(table) && nrow(table))
    cat(knitr::kable(table,format="html",caption=htmltools::htmlEscape(caption)),sep="\n")
  cat("\n\n")
}

pmx_generic_estimate_table <- function(table,caption) {
  if(!is.null(table)) {
    numeric_columns <- vapply(table,is.numeric,TRUE)
    table[numeric_columns] <- lapply(table[numeric_columns],pmx_report_estimate)
  }
  pmx_generic_table(table,caption)
}

pmx_generic_dose_group <- function(x) {
  x <- trimws(as.character(x))
  x[is.na(x) | !nzchar(x)] <- "Unspecified"
  levels <- unique(x)
  scaled <- grepl("^[-+]?[0-9]+(?:\\.[0-9]+)?(?:[[:space:]]|$)",levels,perl=TRUE)
  numeric_labels <- levels[scaled]
  amount <- as.numeric(sub("^([-+]?[0-9]+(?:\\.[0-9]+)?).*$","\\1",numeric_labels,perl=TRUE))
  unit <- trimws(sub("^[-+]?[0-9]+(?:\\.[0-9]+)?","",numeric_labels,perl=TRUE))
  if(length(unique(unit))==1L) numeric_labels <- numeric_labels[order(amount)]
  factor(x,levels=c(numeric_labels,levels[!scaled]))
}

pmx_generic_covariates <- function(observed,spec) {
  fields <- intersect(unique(toupper(spec$variable[spec$type %in% c("continuous","categorical")])),names(observed))
  if(length(fields)<2L) return(fields)
  for(field in fields) {
    rows <- spec[toupper(spec$variable)==field,,drop=FALSE]
    description <- if("description" %in% names(rows)) rows$description else rows$definition
    if(!any(grepl("\\b(alias|duplicat\\w*)\\b",description,ignore.case=TRUE,perl=TRUE))) next
    same <- setdiff(fields,field)
    same <- same[vapply(same,function(x) identical(as.character(observed[[field]]),as.character(observed[[x]])),TRUE)]
    if(length(same)) fields <- setdiff(fields,field)
  }
  fields
}

pmx_generic_sample_summary <- function(observed, selector, endpoints, by_dose=FALSE) {
  if(by_dose && !"DOSE" %in% names(observed)) return(NULL)
  if(by_dose) {
    dose <- pmx_generic_dose_group(observed$DOSE)
    if(length(unique(dose))<2L) return(NULL)
    rows <- lapply(split(observed,dose,drop=TRUE),pmx_generic_sample_summary,selector=selector,endpoints=endpoints)
    return(do.call(rbind,Map(function(group,summary) data.frame(Dose=group,summary),names(rows),rows)))
  }
  if(!"ID" %in% names(observed)) return(NULL)
  do.call(rbind,lapply(seq_len(nrow(endpoints)),function(i) {
    count <- as.integer(table(observed$ID[observed[[selector]]==endpoints$index[i]]))
    if(!length(count)) return(NULL)
    data.frame(Endpoint=endpoints$label[i], Subjects=length(count), Observations=sum(count), Minimum=min(count),
      Median=stats::median(count), Maximum=max(count))
  }))
}

pmx_generic_baseline_summary <- function(observed,spec) {
  if(!"ID" %in% names(observed) || !is.data.frame(spec) ||
     !all(c("variable","type","label","unit") %in% names(spec))) return(NULL)
  spec$variable <- toupper(spec$variable)
  fields <- pmx_generic_covariates(observed,spec)
  definitions <- spec[match(fields,spec$variable),,drop=FALSE]
  labels <- ifelse(is.na(definitions$label) | !nzchar(definitions$label),fields,definitions$label)
  units <- !is.na(definitions$unit) & nzchar(definitions$unit)
  if("unit_status" %in% names(definitions))
    units <- units & !is.na(definitions$unit_status) & tolower(definitions$unit_status)=="confirmed"
  labels[units] <- paste0(labels[units]," (",definitions$unit[units],")")
  study <- intersect(c("STUDYID","STUDY","PROTOCOL","STUDY_ID"),names(observed))
  study <- study[vapply(study,function(x) any(!is.na(observed[[x]]) & nzchar(trimws(as.character(observed[[x]])))),TRUE)]
  groups <- if(length(study)) split(observed,addNA(factor(observed[[study[1L]]]),ifany=TRUE)) else list(observed)
  baseline_fields <- union(fields,intersect(c(study,"DOSE"),names(observed)))
  baseline <- do.call(rbind,lapply(groups,pmx_fit_baseline_view,variables=baseline_fields))
  continuous <- fields[definitions$type=="continuous"]
  categorical <- fields[definitions$type=="categorical"]
  labels <- stats::setNames(labels,fields)
  if("DOSE" %in% names(baseline) && !"DOSE" %in% fields) {
    categorical <- c(categorical,"DOSE")
    labels["DOSE"] <- "Dose group"
  }
  pmx_patient_characteristics(baseline,continuous,categorical,labels,
    level_display=pmx_fit_level_display,id="ID",label_column="Covariates")
}

pmx_generic_image <- function(file,caption) {
  cat('<div class="figure"><img src="',knitr::image_uri(file),
    '" alt="" /><p class="caption">',htmltools::htmlEscape(caption),'</p></div>\n\n',sep="")
}

pmx_generic_plot <- function(plot,caption,height=4.5) {
  file <- tempfile(fileext=".png")
  on.exit(unlink(file))
  ggplot2::ggsave(file,plot,width=7.5,height=height,dpi=130,bg="white")
  pmx_generic_image(file,caption)
}

pmx_generic_narrative <- function(type,family,input) {
  bundle <- pmx_result_bundle(getwd(),family,input)
  prose <- pmx_study_prose(getwd(),bundle)
  for(field in c("Discussion","Conclusion")) {
    pmx_generic_section(type,tolower(field))
    pmx_generic_text(prose[[field]])
  }
}
