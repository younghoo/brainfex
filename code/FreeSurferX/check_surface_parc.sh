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
This script makes a figure of builtin surface parcellation for fast quality check
$segline
Usage example:
bash $0 
        -a /home/alex/reconout
        -b DK
        -c /home/alex/output
        -d DK.png
$segline
Required arguments:
        -a: recon-all output folder
        -b: parcellation atlas name
        -c: output folder
        -d: output filename
Optional arguments:
        -e: surface type (pial/white/inflated; default pial)
        -f: visual mode (basic/full; default basic)
        -g: transform data into MNI305 space (0/1/2: none/rigid/affine; default 0)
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
    while getopts "a:b:c:d:e:f:g:" OPT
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
            e) ## surface type
                SURFTYPE=$OPTARG
                ;;
            f) ## visual mode
                VISMODE=$OPTARG
                ;;
            g) ## transform data into MNI305 space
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

## If set surface type
if [[ -z ${SURFTYPE} ]]
then
    SURFTYPE=pial
fi

## If set the visual mode
if [[ -z ${VISMODE} ]]
then
    VISMODE=basic
fi

## Make temporary folder
ORIGDIR=$(pwd)
TMPODIR=${OUTDIR}/tmpo_$$_$(date +%s)_${RANDOM}
mkdir -p ${TMPODIR}
cd ${TMPODIR}

## Prepare data for freeview
## Find the surface file
LH_SURF=${RECONOUT}/surf/lh.${SURFTYPE}
RH_SURF=${RECONOUT}/surf/rh.${SURFTYPE}
## Find the parcellation file
LH_PARC=${RECONOUT}/label/lh.${PARCNAME}.annot
RH_PARC=${RECONOUT}/label/rh.${PARCNAME}.annot

## If transform data into MNI305 space
## Apply rigid transform
if [[ ${TransData} -eq 1 ]]
then
    RIGID_LTA=${RECONOUT}/mri/rigid2MNI305.lta
    SOUR_IMAGE=${RECONOUT}/mri/brain.mgz
    TARG_IMAGE=${FREESURFER_HOME}/subjects/fsaverage/mri/brain.mgz
    if [[ ! -f ${RIGID_LTA} ]]
    then
        mri_robust_register --mov ${SOUR_IMAGE} --dst ${TARG_IMAGE} --lta ${RIGID_LTA} --satit --iscale
    fi
    mris_apply_reg --lta ${LH_SURF} ${RIGID_LTA} ${TMPODIR}/lh.${SURFTYPE}
    mris_apply_reg --lta ${RH_SURF} ${RIGID_LTA} ${TMPODIR}/rh.${SURFTYPE}
    LH_SURF=${TMPODIR}/lh.${SURFTYPE}
    RH_SURF=${TMPODIR}/rh.${SURFTYPE}
fi

## Apply affine transform
if [[ ${TransData} -eq 2 ]]
then
    export SUBJECTS_DIR=$(dirname ${RECONOUT})
    SUBJECT=$(basename ${RECONOUT})
    mris_convert -t ${SUBJECT} ${LH_SURF} ${TMPODIR}/lh.${SURFTYPE}
    mris_convert -t ${SUBJECT} ${RH_SURF} ${TMPODIR}/rh.${SURFTYPE}
    LH_SURF=${TMPODIR}/lh.${SURFTYPE}
    RH_SURF=${TMPODIR}/rh.${SURFTYPE}
fi

## For basic mode, plot lateral and medial views only
if [[ ${VISMODE} == basic ]]
then
    ## Plot the left surface in different views
    echo "freeview -f ${LH_SURF}:annot=${LH_PARC}:curvature_method=off --layout 1 -viewport 3d --viewsize 600 600" > fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 0 -ss L1_lateral.png" >> fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 180 -ss L2_medial.png" >> fv_cmd.txt
    echo "-quit" >> fv_cmd.txt
    xvfb-run -a freeview -cmd fv_cmd.txt
    ## Plot the right surface in different views
    echo "freeview -f ${RH_SURF}:annot=${RH_PARC}:curvature_method=off --layout 1 -viewport 3d --viewsize 600 600" > fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 180 -ss R1_lateral.png" >> fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 0 -ss R2_medial.png" >> fv_cmd.txt
    echo "-quit" >> fv_cmd.txt
    xvfb-run -a freeview -cmd fv_cmd.txt
    ## Merge all views
    convert L1_lateral.png R1_lateral.png +append row1.png
    convert L2_medial.png R2_medial.png +append row2.png
    convert row1.png row2.png -append ${OUTDIR}/${OUTFILE}
fi

## For full mode, plot lateral/medial/superior/inferior views
if [[ ${VISMODE} == full ]]
then
    ## Plot the left surface in different views
    echo "freeview -f ${LH_SURF}:annot=${LH_PARC}:curvature_method=off --layout 1 -viewport 3d --viewsize 600 600" > fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 0 -ss L1_lateral.png" >> fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 180 -ss L2_medial.png" >> fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 90 Elevation 90 -ss L3_superior.png" >> fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth -90 Elevation -90 Roll 180 -ss L4_inferior.png" >> fv_cmd.txt
    echo "-quit" >> fv_cmd.txt
    xvfb-run -a freeview -cmd fv_cmd.txt
    ## Plot the right surface in different views
    echo "freeview -f ${RH_SURF}:annot=${RH_PARC}:curvature_method=off --layout 1 -viewport 3d --viewsize 600 600" > fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 180 -ss R1_lateral.png" >> fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 0 -ss R2_medial.png" >> fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth 90 Elevation 90 -ss R3_superior.png" >> fv_cmd.txt
    echo "-view left" >> fv_cmd.txt
    echo "-cam Azimuth -90 Elevation -90 Roll 180 -ss R4_inferior.png" >> fv_cmd.txt
    echo "-quit" >> fv_cmd.txt
    xvfb-run -a freeview -cmd fv_cmd.txt
    ## Merge all views
    convert L1_lateral.png R1_lateral.png L3_superior.png R3_superior.png +append row1.png
    convert L2_medial.png R2_medial.png L4_inferior.png R4_inferior.png +append row2.png
    convert row1.png row2.png -append ${OUTDIR}/${OUTFILE}
fi

## Remove temporary folder
cd ${ORIGDIR}
rm -r ${TMPODIR}

## Check the output file
if [[ ! -f ${OUTDIR}/${OUTFILE} ]]
then
    echo "BrainFex Error: Making a figure of surface parcellation failed. Please check !!!"
    exit 1
fi

