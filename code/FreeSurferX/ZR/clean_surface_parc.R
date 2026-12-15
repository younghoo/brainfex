## Clean a surface parcellation by cortex.label and calculate coverage
## Get the commandline arguments
cmd_args <- commandArgs(trailingOnly = TRUE)
lh_annot  <- cmd_args[1]
rh_annot  <- cmd_args[2]
lh_cortex  <- cmd_args[3]
rh_cortex  <- cmd_args[4]
lh_out  <- cmd_args[5]
rh_out  <- cmd_args[6]
cov_out <- cmd_args[7]
## Function to calculate coverage and do masking
clean_parc <- function(in_annot, cortex_file, hemi, out_annot) {
    ## Load annot
    annot_dat <- freesurferformats::read.fs.annot(in_annot)
    ct <- annot_dat$colortable_df
    ct$code_rgb <- ct$r + ct$g * 2^8 + ct$b * 2^16
    noncort <- grepl("^unknown$|corpuscallosum|medial[ _]?wall|background|^\\?+$|^$",
                     ct$struct_name, ignore.case = TRUE)
    cort_ct <- ct[!noncort, , drop = FALSE]
    cort_codes <- as.integer(cort_ct$code_rgb)
    all_codes <- as.integer(annot_dat$label_codes)
    ## Load cortex label
    label_dat <- freesurferformats::read.fs.label(cortex_file)
    cortex_mask <- logical(length(annot_dat$label_codes))
    cortex_mask[label_dat] <- TRUE
    ## Calculate coverage
    cov_dat <- lapply(seq_len(nrow(cort_ct)), function(idx) {
        curr_code <- as.integer(cort_ct$code_rgb[idx])
        n_total <- sum(all_codes == curr_code, na.rm = TRUE)
        n_inside <- sum(all_codes == curr_code & cortex_mask, na.rm = TRUE)
        data.frame(
            NodeName = paste0(hemi, "_", cort_ct$struct_name[idx]),
            TotalCount = n_total,
            CortCount = n_inside,
            Coverage = ifelse(n_total > 0, n_inside/n_total, NA_real_),
            stringsAsFactors = FALSE
        )
    })
    cov_dat <- do.call(rbind, cov_dat)
    ## Mask cortical labels outside cortex.label to unknown
    unknown_idx <- which(tolower(ct$struct_name) == "unknown")
    if (length(unknown_idx) == 1) {
        unknown_code <- as.integer(ct$code_rgb[unknown_idx])
    }else{
        unknown_code <- 0L
    }
    all_codes[!cortex_mask & (all_codes %in% cort_codes)] <- unknown_code
    annot_dat$label_codes <- all_codes
    freesurferformats::write.fs.annot(out_annot, fs.annot = annot_dat)
    return(cov_dat)
}
## Run for each hemi
output <- rbind(
    clean_parc(lh_annot, lh_cortex, "lh", lh_out),
    clean_parc(rh_annot, rh_cortex, "rh", rh_out)
)
## Save
write.table(output, cov_out, quote = FALSE, row.names = FALSE)

