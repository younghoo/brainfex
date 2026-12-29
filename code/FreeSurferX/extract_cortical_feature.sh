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
This script extracts cortical features from recon-all output and a parcellation atlas
$segline
Usage example:
bash $0 
        -a /home/alex/reconout
        -b DK
        -c thickness
        -d /home/alex/output
        -e DK_thickness.txt
$segline
Required arguments:
        -a: recon-all output folder
        -b: parcellation atlas name
        -c: cortical feature name
        -d: output folder
        -e: output filename
$segline
Cortical arcellations available: 
        1. DK
        2. Destrieux
        3. DK308
        4. Schaefer100/Schaefer200/Schaefer300/Schaefer400
        5. BNcort
        6. HCPMMPN350
        7. Yeo7Net/Yeo17Net
        8. GordonN286
Cortical features available: 
        1. thickness, mean thickness
        2. area, surface area
        3. volume, gray matter volume
        4. meancurv, integrated rectified mean curvature
        5. gauscurv, integrated rectified gaussian curvature
        6. foldind, folding index
        7. curvind, intrinsic curvature index
        8. sulc, mean sulcal depth
        9. pial_lgi, mean LGI
$segline
USAGE
    exit 1
}

## Parse arguments
if [[ $# -lt 10 ]]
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
            b) ## parcellation atlas name
                PARCNAME=$OPTARG
                ;;
            c) ## cortical feature name
                FEATNAME=$OPTARG
                ;;
            d) ## output folder
                OUTDIR=$OPTARG
                ;;
            e) ## output filename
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

## Calculate LGI feature if required
if [[ ${FEATNAME} == 'pial_lgi' ]]
then
    if [[ ! -f ${RECONOUT}/surf/lh.pial_lgi ]] || [[ ! -f ${RECONOUT}/surf/rh.pial_lgi ]]
    then
        bash ${BrainFex}/code/FreeSurferX/calc_LGI.sh -a ${RECONOUT}
    fi
fi

## Set FreeSurfer environment variables
export SUBJECTS_DIR=$(dirname ${RECONOUT})
SUBJECT=$(basename ${RECONOUT})

## Extract data for each hemisphere
if [[ ${FEATNAME} != 'sulc' ]] && [[ ${FEATNAME} != 'pial_lgi' ]]
then
    for curr_hemi in lh rh
    do
        aparcstats2table --subjects ${SUBJECT} --hemi ${curr_hemi} --parc ${PARCNAME} --meas ${FEATNAME} \
            --tablefile ${OUTDIR}/${curr_hemi}_${PARCNAME}_${FEATNAME}.txt
    done
else
    for curr_hemi in lh rh
    do
        mris_anatomical_stats -mgz -cortex ${SUBJECTS_DIR}/${SUBJECT}/label/${curr_hemi}.cortex.label \
            -f ${SUBJECTS_DIR}/${SUBJECT}/stats/${curr_hemi}.${PARCNAME}.${FEATNAME}.stats -b \
            -a ${SUBJECTS_DIR}/${SUBJECT}/label/${curr_hemi}.${PARCNAME}.annot -t ${FEATNAME} ${SUBJECT} ${curr_hemi} white
        aparcstats2table --subjects ${SUBJECT} --hemi ${curr_hemi} --parc ${PARCNAME}.${FEATNAME} --meas thickness \
            --tablefile ${OUTDIR}/${curr_hemi}_${PARCNAME}_${FEATNAME}.txt
    done
fi

## Prepare node info
NODEINFO=${BrainFex}/data/atlases/${PARCNAME}/${PARCNAME}_node_info.csv
## Deal with Schaefer Atlas
if [[ ${PARCNAME} == Schaefer* ]]
then
    NODEINFO=${BrainFex}/data/atlases/Schaefer/${PARCNAME}_node_info.csv
fi
## Deal with the cortical part of BN Atlas
if [[ ${PARCNAME} == BNcort ]]
then
    NODEINFO=${BrainFex}/data/atlases/BN/BNcort_node_info.csv
fi
## Deal with HCPMMP Atlas
if [[ ${PARCNAME} == HCPMMP* ]]
then
    NODEINFO=${BrainFex}/data/atlases/HCPMMP/${PARCNAME}_node_info.csv
fi
## Deal with Yeo Atlas
if [[ ${PARCNAME} == Yeo* ]]
then
    NODEINFO=${BrainFex}/data/atlases/Yeo/${PARCNAME}_node_info.csv
fi
## Deal with Gordon Atlas
if [[ ${PARCNAME} == Gordon* ]]
then
    NODEINFO=${BrainFex}/data/atlases/Gordon/${PARCNAME}_node_info.csv
fi

## Combine lh and rh features, and remove uninteresting data
Rscript ${BrainFex}/code/FreeSurferX/ZR/clean_cortical_feature.R ${OUTDIR}/lh_${PARCNAME}_${FEATNAME}.txt \
    ${OUTDIR}/rh_${PARCNAME}_${FEATNAME}.txt ${OUTDIR}/${OUTFILE} ${NODEINFO}

## Remove intermediate files
rm ${OUTDIR}/?h_${PARCNAME}_${FEATNAME}.txt
if [[ ${FEATNAME} == 'sulc' ]] || [[ ${FEATNAME} == 'pial_lgi' ]]
then
    rm ${SUBJECTS_DIR}/${SUBJECT}/stats/?h.${PARCNAME}.${FEATNAME}.stats
fi

## Check the success of feature extraction
if [[ ! -f ${OUTDIR}/${OUTFILE} ]]
then
    echo "BrainFex Error: The extraction of cortical feature failed. Please check !!!"
    exit 1
fi

