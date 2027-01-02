## Extract subcortical volume and remove uninteresting data
## Get the commandline arguments
cmd_args <- commandArgs(trailingOnly = TRUE)
atlas_name <- cmd_args[1]
in_fname <- cmd_args[2]
out_fname <- cmd_args[3]
info_fname <- cmd_args[4]
## Load data
all_dat <- read.table(in_fname, header = TRUE, check.names = FALSE)
## Deal with AsegN14 Atlas
if (atlas_name == 'AsegN14'){
    ## Select structures of interest
    in_idx <- stringr::str_detect(names(all_dat), 'Thalamus|Caudate|Putamen|Pallidum|Hippocampus|Amygdala|Accumbens')
    all_dat <- all_dat[, in_idx]
    ## Refine column names
    names(all_dat) <- stringr::str_replace_all(names(all_dat), stringr::fixed('-'), '_')
    names(all_dat) <- stringr::str_replace_all(names(all_dat), c('Left'='lh', 'Right'='rh'))
    names(all_dat) <- stringr::str_remove_all(names(all_dat), '_area')
    names(all_dat) <- tolower(names(all_dat))
}
## Deal with HippoAmygSub Atlas
if (atlas_name == 'HippoAmygSub'){
    ## Remove whole-volume summary columns
    whole_idx <- stringr::str_detect(names(all_dat),'^(lh|rh)_whole')
    all_dat <- all_dat[, !whole_idx, drop = FALSE]
}
## Detect missing or unexpected extra regions
node_info <- read.csv(info_fname, stringsAsFactors = FALSE)
node_names <- node_info$NodeName
all_missing <- setdiff(node_names, names(all_dat))
if (length(all_missing) > 0) {
    for (curr_missing in all_missing) {
        all_dat[[curr_missing]] <- NA
    }
    warning(sprintf("Missing subcortical regions detected: %s", paste(all_missing, collapse = ", ")))
}
all_extra <- setdiff(names(all_dat), node_names)
if (length(all_extra) > 0) {
    warning(sprintf("Unexpected subcortical regions detected: %s", paste(all_extra, collapse = ", ")))
}
## Reorder
all_dat <- all_dat[, node_names, drop = FALSE]
## Save
write.table(all_dat, out_fname, quote=FALSE, row.names=FALSE, col.names=TRUE)

