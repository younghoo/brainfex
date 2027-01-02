#! /bin/bash

## Author: Yang Hu / free_learner@163.com

## Make the segment line
if [[ ! -z ${BrainFex} ]]
then
    segline=$(bash ${BrainFex}/code/ZOTHERS/make_segline.sh)
fi

## Print script usage
Usage () {
    cat <<USAGE
$segline
This script extracts subcortical volume from recon-all output and a parcellation atlas
$segline
Usage example:
bash $0 
        -a /home/alex/reconout
        -b AsegN14
        -c /home/alex/output
        -d AsegN14_volume.txt
$segline
Required arguments:
        -a: recon-all output folder
        -b: parcellation atlas name
        -c: output folder
        -d: output filename
$segline
Subcortical parcellations available: 
        1. AsegN14: 14 structures from Aseg Atlas including bilateral thalamus, caudate, putamen, pallidum, hippocampus, amygdala and accumbens
        2. HippoAmygSub: FreeSurfer hippocampal and amygdalar subregions
$segline
USAGE
    exit 1
}

## Parse arguments
if [[ $# -lt 8 ]]
then
    Usage >&2
    exit 1
else
    while getopts "a:b:c:d:" OPT
    do
        case $OPT in
            a) ## recon-all output folder
                RECONOUT=$OPTARG
                ;;
            b) ## parcellation atlas name
                PARCNAME=$OPTARG
                ;;
            c) ## output folder
                OUTDIR=$OPTARG
                ;;
            d) ## output filename
                OUTFILE=$OPTARG
                ;;
            *) ## invalid option
                echo "BrainFex Error: Unrecognized option -$OPT $OPTARG. Please check !!!"
                exit 1
                ;;
      esac
    done
fi

## If BrainFex environment variable set?
if [[ -z ${BrainFex} ]]
then
    echo "BrainFex Error: Please set the BrainFex environment variable !!!"
    exit 1
fi

## If INPUT/OUTPUT folders exist?
bash ${BrainFex}/code/ZOTHERS/check_inout.sh -b ${RECONOUT} -b ${OUTDIR}
if [[ $? -eq 1 ]]
then
    exit 1
fi

## Set FreeSurfer environment variables
export SUBJECTS_DIR=$(dirname ${RECONOUT})
SUBJECT=$(basename ${RECONOUT})

## Extract volume
if [[ ${PARCNAME} == HippoAmygSub ]]
then
    LH_HP_FILE_NUM=$(ls ${RECONOUT}/mri/lh.hippoSfVolumes-*.v22.txt 2>/dev/null | wc -l)
    if [[ ${LH_HP_FILE_NUM} -ne 1 ]]
    then
        echo "BrainFex Error: Failed to determine the HippoAmygSub raw output files. Please check !!!"
        exit 1
    fi
    LH_HP_FILE=$(ls ${RECONOUT}/mri/lh.hippoSfVolumes-*.v22.txt 2>/dev/null)
    LH_HP_BASE=$(basename ${LH_HP_FILE})
    OUTTAG=${LH_HP_BASE#lh.hippoSfVolumes-}
    OUTTAG=${OUTTAG%.v22.txt}
    LH_HP_FILE=${RECONOUT}/mri/lh.hippoSfVolumes-${OUTTAG}.v22.txt
    RH_HP_FILE=${RECONOUT}/mri/rh.hippoSfVolumes-${OUTTAG}.v22.txt
    LH_AM_FILE=${RECONOUT}/mri/lh.amygNucVolumes-${OUTTAG}.v22.txt
    RH_AM_FILE=${RECONOUT}/mri/rh.amygNucVolumes-${OUTTAG}.v22.txt
    Rscript ${BrainFex}/code/FreeSurferX/ZR/merge_hippoamygsub_volume.R \
        ${LH_HP_FILE} ${RH_HP_FILE} ${LH_AM_FILE} ${RH_AM_FILE} ${OUTDIR}/tmpo_${PARCNAME}_volume.txt
else
    STATS_FILE=${PARCNAME}.stats
    if [[ ${PARCNAME} == Aseg* ]]
    then
        STATS_FILE=aseg.stats
    fi
    asegstats2table --subjects ${SUBJECT} --meas volume --stats ${STATS_FILE} --tablefile ${OUTDIR}/tmpo_${PARCNAME}_volume.txt
fi

## Prepare node info
NODEINFO=${BrainFex}/data/atlases/${PARCNAME}/${PARCNAME}_node_info.csv
## Deal with Aseg Atlas
if [[ ${PARCNAME} == Aseg* ]]
then
    NODEINFO=${BrainFex}/data/atlases/Aseg/${PARCNAME}_node_info.csv
fi

## Clean up the volume data
Rscript ${BrainFex}/code/FreeSurferX/ZR/clean_subcort_volume.R ${PARCNAME} ${OUTDIR}/tmpo_${PARCNAME}_volume.txt ${OUTDIR}/${OUTFILE} ${NODEINFO}

## Remove intermediate files
rm ${OUTDIR}/tmpo_${PARCNAME}_volume.txt

## Check the success of volume extraction
if [[ ! -f ${OUTDIR}/${OUTFILE} ]]
then
    echo "BrainFex Error: The extraction of subcortical volume failed. Please check !!!"
    exit 1
fi

