## Merge left/right hippocampal/amygdalar subregion volumes into one file
cmd_args <- commandArgs(trailingOnly = TRUE)
lh_hp_fname <- cmd_args[1]
rh_hp_fname <- cmd_args[2]
lh_am_fname <- cmd_args[3]
rh_am_fname <- cmd_args[4]
out_fname   <- cmd_args[5]
## Funtion to refine subregion names
RefineName <- function(x) {
    x <- tolower(x)
    x <- gsub("-", "_", x)
    x <- stringr::str_replace(x, 'hippocampal_tail', 'hp_tail')
    return(x)
}
## Function to read data of a single hemisphere
ReadOneHemi <- function(fname, hemi) {
    dat <- read.table(fname, header = FALSE, stringsAsFactors = FALSE, col.names = c("Region", "Volume"))
    dat$NodeName <- paste0(hemi, "_", RefineName(dat$Region))
    return(dat)
}
## Load raw data
lh_hp_dat <- ReadOneHemi(lh_hp_fname, "lh")
rh_hp_dat <- ReadOneHemi(rh_hp_fname, "rh")
lh_am_dat <- ReadOneHemi(lh_am_fname, "lh")
rh_am_dat <- ReadOneHemi(rh_am_fname, "rh")
## Combine all
all_dat <- rbind(lh_hp_dat, rh_hp_dat, lh_am_dat, rh_am_dat)
## Convert long to wide format
output <- as.data.frame(as.list(setNames(all_dat$Volume, all_dat$NodeName)))
## Save
write.table(output, out_fname, quote = FALSE, row.names = FALSE, col.names = TRUE)

