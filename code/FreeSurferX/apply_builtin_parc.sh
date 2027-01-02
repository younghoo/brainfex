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
This script applies a built-in surface parcellation atlas to the subject's cortex.
$segline
Usage example:
bash $0 
        -a /home/alex/reconout
        -b DK
        -c 1
$segline
Required arguments:
        -a: recon-all output folder
        -b: parcellation atlas name
        -c: atlas type (1/2: cortical/subcortical)
$segline
Cortical parcellations available: 
        1. DK
        2. Destrieux
        3. DK308
        4. Schaefer100/Schaefer200/Schaefer300/Schaefer400
        5. BNcort
        6. HCPMMPN350
        7. Yeo7Net/Yeo17Net
        8. GordonN286
Subcortical parcellations available:
        1. AsegN14
        2. HippoAmygSub
$segline
USAGE
    exit 1
}

## Parse arguments
if [[ $# -lt 6 ]]
then
    Usage >&2
    exit 1
else
    while getopts "a:b:c:" OPT
    do
        case $OPT in
            a) ## recon-all output folder
                RECONOUT=$OPTARG
                ;;
            b) ## parcellation atlas name
                PARCNAME=$OPTARG
                ;;
            c) ## atlas type
                ATLASTYPE=$OPTARG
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

## Deal with cortical parcellation
if [[ ${ATLASTYPE} -eq 1 ]]
then
    case ${PARCNAME} in
        Schaefer*) ## Deal with Schaefer Atlas
            LHFILE=${BrainFex}/data/atlases/Schaefer/lh.${PARCNAME}.annot
            RHFILE=${BrainFex}/data/atlases/Schaefer/rh.${PARCNAME}.annot
            bash ${BrainFex}/code/FreeSurferX/run_surface_parc.sh -a ${RECONOUT} -b 1 -c ${LHFILE} -d ${RHFILE} -e ${PARCNAME}
            ;;
        BNcort) ## Deal with the cortical part of BN Atlas
            LHFILE=${BrainFex}/data/atlases/BN/lh.${PARCNAME}.annot
            RHFILE=${BrainFex}/data/atlases/BN/rh.${PARCNAME}.annot
            bash ${BrainFex}/code/FreeSurferX/run_surface_parc.sh -a ${RECONOUT} -b 1 -c ${LHFILE} -d ${RHFILE} -e ${PARCNAME}
            ;;
        HCPMMP*) ## Deal with HCPMMP Atlas
            LHFILE=${BrainFex}/data/atlases/HCPMMP/lh.${PARCNAME}.annot
            RHFILE=${BrainFex}/data/atlases/HCPMMP/rh.${PARCNAME}.annot
            bash ${BrainFex}/code/FreeSurferX/run_surface_parc.sh -a ${RECONOUT} -b 1 -c ${LHFILE} -d ${RHFILE} -e ${PARCNAME}
            ;;
        Yeo*) ## Deal with Yeo Atlas
            LHFILE=${BrainFex}/data/atlases/Yeo/lh.${PARCNAME}.annot
            RHFILE=${BrainFex}/data/atlases/Yeo/rh.${PARCNAME}.annot
            bash ${BrainFex}/code/FreeSurferX/run_surface_parc.sh -a ${RECONOUT} -b 1 -c ${LHFILE} -d ${RHFILE} -e ${PARCNAME}
            ;;
        Gordon*) ## Deal with Gordon Atlas
            LHFILE=${BrainFex}/data/atlases/Gordon/lh.${PARCNAME}.annot
            RHFILE=${BrainFex}/data/atlases/Gordon/rh.${PARCNAME}.annot
            bash ${BrainFex}/code/FreeSurferX/run_surface_parc.sh -a ${RECONOUT} -b 1 -c ${LHFILE} -d ${RHFILE} -e ${PARCNAME}
            ;;
        *) ## Deal with other atlases
            LHFILE=${BrainFex}/data/atlases/${PARCNAME}/lh.${PARCNAME}.annot
            RHFILE=${BrainFex}/data/atlases/${PARCNAME}/rh.${PARCNAME}.annot
            bash ${BrainFex}/code/FreeSurferX/run_surface_parc.sh -a ${RECONOUT} -b 1 -c ${LHFILE} -d ${RHFILE} -e ${PARCNAME}
            ;;
    esac
fi

## Deal with subcortical parcellation
if [[ ${ATLASTYPE} -eq 2 ]]
then
    ## Deal with Aseg Atlas
    if [[ ${PARCNAME} == Aseg* ]]
    then
        MGZ_FILE=${RECONOUT}/mri/aseg.mgz
        STATS_FILE=${RECONOUT}/stats/aseg.stats
    fi
    ## Deal with HippoAmygSub Atlas
    if [[ ${PARCNAME} == HippoAmygSub ]]
    then
        ## Perform HippoAmygSub segmentation
        if [[ ! -f ${RECONOUT}/mri/HippoAmygSub.mgz ]]
        then
            bash ${BrainFex}/code/FreeSurferX/run_hippoamygsub_seg.sh -a ${RECONOUT} -b 1 -e 1
        fi
        MGZ_FILE=${RECONOUT}/mri/HippoAmygSub.mgz
        STATS_FILE=${RECONOUT}/mri/lh.hippoSfVolumes-T1.v22.txt
    fi
fi

## Check whether the output files exist
if [[ ${ATLASTYPE} -eq 1 ]]
then
    bash ${BrainFex}/code/ZOTHERS/check_inout.sh -a ${RECONOUT}/label/lh.${PARCNAME}.annot -a ${RECONOUT}/label/rh.${PARCNAME}.annot \
        -a ${RECONOUT}/mri/${PARCNAME}+aseg.mgz -a ${RECONOUT}/stats/lh.${PARCNAME}.stats -a ${RECONOUT}/stats/rh.${PARCNAME}.stats
else
    bash ${BrainFex}/code/ZOTHERS/check_inout.sh -a ${MGZ_FILE} -a ${STATS_FILE} 
fi
if [[ $? -eq 1 ]]
then
    echo "BrainFex Error: The parcellation of built-in atlases failed. Please check !!!"
    exit 1
fi

