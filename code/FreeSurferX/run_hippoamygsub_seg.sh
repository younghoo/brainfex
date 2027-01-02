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
This script runs hippocampal subfield and amygdalar nuclei segmentation
$segline
Usage example:
bash $0 
        -a /home/alex/reconout
        -b 1
$segline
Required arguments:
        -a: recon-all output folder
Optional arguments:
        -b: segmentation mode (1/2/3; default 1)
        -c: additional image path (required for mode 2/3)
        -d: analysis ID for the additional image, e.g., T2, FLAIR (required for mode 2/3)
        -e: merge left and right hemisphere masks (0/1; default 0)
$segline
Note:
        Mode 1: use T1 image only
        Mode 2: use T1 and additional image
        Mode 3: use additional image only

        Using Mode 2 is advised when the additional image is of comparable resolution as the T1, 
        or when the additional image does not cover the whole hippocampi and amygdalae
        
        Using Mode 3 is advised when the additional image is of higher resolution than the T1,
        while covering the whole hippocampi and amygdalae
$segline
USAGE
    exit 1
}

## Parse arguments
if [[ $# -lt 2 ]]
then
    Usage >&2
    exit 1
else
    while getopts "a:b:c:d:e:" OPT
    do
        case $OPT in
            a) ## recon-all output folder
                RECONOUT=$OPTARG
                ;;
            b) ## segmentation mode
                SEGMODE=$OPTARG
                ;;
            c) ## additional image
                EXTRAIMAGE=$OPTARG
                ;;
            d) ## analysis ID
                ANALYSISID=$OPTARG
                ;;
            e) ## merge left and right hemisphere masks
                MergeLR=$OPTARG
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

## If recon-all folder exists?
bash ${BrainFex}/code/ZOTHERS/check_inout.sh -b ${RECONOUT}
if [[ $? -eq 1 ]]
then
    exit 1
fi

## Set segmentation mode
if [[ -z ${SEGMODE} ]]
then
    SEGMODE=1
fi

## Check additional image and analysis ID for mode 2/3
if [[ ${SEGMODE} == 2 ]] || [[ ${SEGMODE} == 3 ]]
then
    if [[ -z ${EXTRAIMAGE} ]]
    then
        echo "BrainFex Error: additional image is required for mode ${SEGMODE}. Please check !!!"
        exit 1
    fi
    bash ${BrainFex}/code/ZOTHERS/check_inout.sh -a ${EXTRAIMAGE}
    if [[ $? -eq 1 ]]
    then
        exit 1
    fi
    if [[ -z ${ANALYSISID} ]]
    then
        echo "BrainFex Error: analysis ID (-d) is required for mode ${SEGMODE}. Please check !!!"
        exit 1
    fi
fi

## If merge left and right hemisphere masks
if [[ -z ${MergeLR} ]]
then
    MergeLR=0
fi

## Set FreeSurfer environment variables
export SUBJECTS_DIR=$(dirname ${RECONOUT})
SUBJECT=$(basename ${RECONOUT})

## Run hippocampal subfield and amygdalar nuclei segmentation
if [[ ${SEGMODE} == 1 ]]
then
    ## T1 only
    segmentHA_T1.sh ${SUBJECT} ${SUBJECTS_DIR}
else
    ## T1 + additional image (mode 2) or additional image only (mode 3)
    if [[ ${SEGMODE} == 2 ]]
    then
        USET1=1
    else
        USET1=0
    fi
    segmentHA_T2.sh ${SUBJECT} ${EXTRAIMAGE} ${ANALYSISID} ${USET1} ${SUBJECTS_DIR}
fi

## Set output file tag
if [[ ${SEGMODE} == 1 ]]
then
    OUTTAG=T1
elif [[ ${SEGMODE} == 2 ]]
then
    OUTTAG=T1-${ANALYSISID}
else
    OUTTAG=${ANALYSISID}
fi

## Check whether the output files exist
bash ${BrainFex}/code/ZOTHERS/check_inout.sh \
    -a ${RECONOUT}/mri/lh.hippoSfVolumes-${OUTTAG}.v22.txt \
    -a ${RECONOUT}/mri/rh.hippoSfVolumes-${OUTTAG}.v22.txt \
    -a ${RECONOUT}/mri/lh.amygNucVolumes-${OUTTAG}.v22.txt \
    -a ${RECONOUT}/mri/rh.amygNucVolumes-${OUTTAG}.v22.txt \
    -a ${RECONOUT}/mri/lh.hippoAmygLabels-${OUTTAG}.v22.FSvoxelSpace.mgz \
    -a ${RECONOUT}/mri/rh.hippoAmygLabels-${OUTTAG}.v22.FSvoxelSpace.mgz
if [[ $? -eq 1 ]]
then
    echo "BrainFex Error: Hippocampus/amygdala subregion segmentation failed. Please check !!!"
    exit 1
fi

## Check additional image alignment with T1 for mode 2/3
if [[ ${SEGMODE} == 2 ]] || [[ ${SEGMODE} == 3 ]]
then
    bash ${BrainFex}/code/ZOTHERS/check_inout.sh -a ${RECONOUT}/mri/${ANALYSISID}.FSspace.mgz
    if [[ $? -eq 1 ]]
    then
        echo "BrainFex Error: Additional image after alignment with T1 is missing. Please check !!!"
        exit 1
    fi
fi

## Merge left and right hemisphere masks if requested
if [[ ${MergeLR} -eq 1 ]]
then
    ## Make temporary folder
    ORIGDIR=$(pwd)
    TMPODIR=${RECONOUT}/tmpo_$$_$(date +%s)_${RANDOM}
    mkdir -p ${TMPODIR}
    cd ${TMPODIR}
    ## Loop each variant of hippocampal subregions
    RH_OFFSET=20000
    ALL_VARS=("" ".HBT" ".FS60" ".CA")
    for CURR_VAR in "${ALL_VARS[@]}"
    do
        LH_MASK=${RECONOUT}/mri/lh.hippoAmygLabels-${OUTTAG}.v22${CURR_VAR}.FSvoxelSpace.mgz
        RH_MASK=${RECONOUT}/mri/rh.hippoAmygLabels-${OUTTAG}.v22${CURR_VAR}.FSvoxelSpace.mgz
        OUT_MASK=${RECONOUT}/mri/HippoAmygSub${CURR_VAR#.}.mgz
        ## Add RH_OFFSET to right-hemisphere labels
        fscalc ${RH_MASK} add ${RH_OFFSET} masked ${RH_MASK} --o rh_shifted${CURR_VAR}.mgz --odt float
        ## Combine left mask and shifted right mask
        fscalc ${LH_MASK} add rh_shifted${CURR_VAR}.mgz --o ${OUT_MASK} --odt int
    done
    ## Remove temporary folder
    cd ${ORIGDIR}
    rm -r ${TMPODIR}
    ## Check whether the output files exist
    bash ${BrainFex}/code/ZOTHERS/check_inout.sh \
        -a ${RECONOUT}/mri/HippoAmygSub.mgz \
        -a ${RECONOUT}/mri/HippoAmygSubHBT.mgz \
        -a ${RECONOUT}/mri/HippoAmygSubFS60.mgz \
        -a ${RECONOUT}/mri/HippoAmygSubCA.mgz
    if [[ $? -eq 1 ]]
    then
        echo "BrainFex Error: Failed to merge left and right hemisphere masks. Please check !!!"
        exit 1
    fi
fi

