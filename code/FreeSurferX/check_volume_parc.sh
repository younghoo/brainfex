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
This script makes a figure of builtin volume parcellation for fast quality check
$segline
Usage example:
bash $0 
        -a /home/alex/reconout
        -b DK
        -c 1
        -d /home/alex/output
        -e DK.png
$segline
Required arguments:
        -a: recon-all output folder
        -b: parcellation atlas name
        -c: atlas type (1/2: cortical/subcortical)
        -d: output folder
        -e: output filename
$segline
Cortical parcellations available: 
        1. DK
        2. Destrieux
        3. DK308
        4. Schaefer100/Schaefer200/Schaefer300/Schaefer400
        5. BNcort
Subcortical parcellations available:
        1. AsegN14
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
            c) ## atlas type
                ATLASTYPE=$OPTARG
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

## Make temporary folder
ORIGDIR=$(pwd)
TMPODIR=${OUTDIR}/tmpo_$$_$(date +%s)_${RANDOM}
mkdir -p ${TMPODIR}
cd ${TMPODIR}

## Prepare parcellation data
## Deal with cortical parcellation
if [[ ${ATLASTYPE} -eq 1 ]]
then
    IN_PARC=${RECONOUT}/mri/${PARCNAME}+aseg.mgz
    FSLUT=${BrainFex}/data/atlases/${PARCNAME}/${PARCNAME}_FS_LUT.txt
    ## Deal with Schaefer Atlas
    if [[ ${PARCNAME} == Schaefer* ]]
    then
        FSLUT=${BrainFex}/data/atlases/Schaefer/${PARCNAME}_FS_LUT.txt
    fi
    ## Deal with the cortical part of BN Atlas
    if [[ ${PARCNAME} == BNcort ]]
    then
        FSLUT=${BrainFex}/data/atlases/BN/${PARCNAME}_FS_LUT.txt
    fi
fi
## Deal with subcortical parcellation
if [[ ${ATLASTYPE} -eq 2 ]]
then
    IN_PARC=${RECONOUT}/mri/${PARCNAME}.mgz
    FSLUT=${BrainFex}/data/atlases/${PARCNAME}/${PARCNAME}_FS_LUT.txt
    ## Deal with Aseg Atlas
    if [[ ${PARCNAME} == Aseg* ]]
    then
        FSLUT=${BrainFex}/data/atlases/Aseg/${PARCNAME}_FS_LUT.txt
    fi
fi
## Select regions of interest
mri_convert ${IN_PARC} tmpo_${PARCNAME}.nii.gz
Rscript ${BrainFex}/code/FreeSurferX/ZR/clean_parc_mask.R tmpo_${PARCNAME}.nii.gz ${FSLUT} tmpo_${PARCNAME}_clean.nii.gz 0
IN_PARC=${TMPODIR}/tmpo_${PARCNAME}_clean.nii.gz

## Make the figure
IN_BG=${RECONOUT}/mri/brain.mgz
if [[ ${ATLASTYPE} -eq 1 ]]
then
    bash ${BrainFex}/code/FreeSurferX/plot_volume_parc.sh -a ${IN_BG} -b ${IN_PARC} -c ${FSLUT} -d ${OUTDIR} -e ${OUTFILE}
fi
if [[ ${ATLASTYPE} -eq 2 ]]
then
    bash ${BrainFex}/code/FreeSurferX/plot_volume_parc.sh -a ${IN_BG} -b ${IN_PARC} -c ${FSLUT} -d ${OUTDIR} -e ${OUTFILE} -k 0.7
fi

## Remove temporary folder
cd ${ORIGDIR}
rm -r ${TMPODIR}

## Check the output file
if [[ ! -f ${OUTDIR}/${OUTFILE} ]]
then
    echo "BrainFex Error: Making a figure of volume parcellation failed. Please check !!!"
    exit 1
fi

