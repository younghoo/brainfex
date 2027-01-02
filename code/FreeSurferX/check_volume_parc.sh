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
Optional arguments:
        -f: transform data into MNI305 space (0/1/2: none/rigid/affine; default 0)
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
if [[ $# -lt 10 ]]
then
    Usage >&2
    exit 1
else
    while getopts "a:b:c:d:e:f:" OPT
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
            f) ## transform data into MNI305 space
                TransData=$OPTARG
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
    ## Deal with HCPMMP Atlas
    if [[ ${PARCNAME} == HCPMMP* ]]
    then
        FSLUT=${BrainFex}/data/atlases/HCPMMP/${PARCNAME}_FS_LUT.txt
    fi
    ## Deal with Yeo Atlas
    if [[ ${PARCNAME} == Yeo* ]]
    then
        FSLUT=${BrainFex}/data/atlases/Yeo/${PARCNAME}_FS_LUT.txt
    fi
    ## Deal with Gordon Atlas
    if [[ ${PARCNAME} == Gordon* ]]
    then
        FSLUT=${BrainFex}/data/atlases/Gordon/${PARCNAME}_FS_LUT.txt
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
        IN_PARC=${RECONOUT}/mri/aseg.mgz
        FSLUT=${BrainFex}/data/atlases/Aseg/${PARCNAME}_FS_LUT.txt
    fi
fi
## Select regions of interest
mri_convert ${IN_PARC} tmpo_${PARCNAME}.nii.gz
Rscript ${BrainFex}/code/FreeSurferX/ZR/clean_volume_parc.R tmpo_${PARCNAME}.nii.gz ${FSLUT} tmpo_${PARCNAME}_clean.nii.gz 0
IN_PARC=${TMPODIR}/tmpo_${PARCNAME}_clean.nii.gz
IN_BG=${RECONOUT}/mri/brain.mgz

## If transform data into MNI305 space
## Apply rigid transform
if [[ ${TransData} -eq 1 ]]
then
    RIGID_LTA=${RECONOUT}/mri/rigid2MNI305.lta
    TARG_IMAGE=${FREESURFER_HOME}/subjects/fsaverage/mri/brain.mgz
    if [[ ! -f ${RIGID_LTA} ]]
    then
        mri_robust_register --mov ${IN_BG} --dst ${TARG_IMAGE} --lta ${RIGID_LTA} --satit --iscale
    fi
    mri_vol2vol --mov ${IN_BG} --targ ${TARG_IMAGE} --lta ${RIGID_LTA} --o ${TMPODIR}/bg.mgz --trilin --keep-precision
    mri_vol2vol --mov ${IN_PARC} --targ ${TARG_IMAGE} --lta ${RIGID_LTA} --o ${TMPODIR}/parc.mgz --nearest --keep-precision
    IN_BG=${TMPODIR}/bg.mgz
    IN_PARC=${TMPODIR}/parc.mgz
fi

## Apply affine transform
if [[ ${TransData} -eq 2 ]]
then
    AFFINE_XFM=${RECONOUT}/mri/transforms/talairach.xfm
    TARG_IMAGE=${FREESURFER_HOME}/subjects/fsaverage/mri/brain.mgz
    mri_vol2vol --mov ${IN_BG} --targ ${TARG_IMAGE} --xfm ${AFFINE_XFM} --o ${TMPODIR}/bg.mgz --trilin --keep-precision
    mri_vol2vol --mov ${IN_PARC} --targ ${TARG_IMAGE} --xfm ${AFFINE_XFM} --o ${TMPODIR}/parc.mgz --nearest --keep-precision
    IN_BG=${TMPODIR}/bg.mgz
    IN_PARC=${TMPODIR}/parc.mgz
fi

## Make the figure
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

