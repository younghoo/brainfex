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
This script makes a figure of surface reconstruction for fast quality check
$segline
Usage example:
bash $0 
        -a /home/alex/reconout
        -b /home/alex/output
        -c surf_recon.png
$segline
Required arguments:
        -a: recon-all output folder
        -b: output folder
        -c: output filename
Optional arguments:
        -d: slice fractions of image dimension (start,step,end; default 0.3:0.1:0.7)
        -e: subplot width of a single slice (default 500 px)
        -f: transform data into MNI305 space (0/1/2: none/rigid/affine; default 0)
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
    while getopts "a:b:c:d:e:f:" OPT
    do
        case $OPT in
            a) ## recon-all output folder
                RECONOUT=$OPTARG
                ;;
            b) ## output folder
                OUTDIR=$OPTARG
                ;;
            c) ## output filename
                OUTFILE=$OPTARG
                ;;
            d) ## slice fractions
                FRACS=$OPTARG
                ;;
            e) ## subplot width
                WIDTH=$OPTARG
                ;;
            f) ## transform data space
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

## If set slice fractions
if [[ -z ${FRACS} ]]
then
    FRACS=0.3,0.1,0.7
fi

## If set subplot width
if [[ -z ${WIDTH} ]]
then
    WIDTH=500
fi

## Make temporary folder
ORIGDIR=$(pwd)
TMPODIR=${OUTDIR}/tmpo_$$_$(date +%s)_${RANDOM}
mkdir -p ${TMPODIR}
cd ${TMPODIR}

## Convert fractions to slice indices
frac_to_slices() {
    local frac_str=$1
    local dim_size=$2
    local all_slices=""
    IFS=',' read -r frac_start frac_step frac_end <<< "${frac_str}"
    all_fracs=($(seq ${frac_start} ${frac_step} ${frac_end}))
    for curr_frac in "${all_fracs[@]}"
    do
        curr_slice=$(echo "${curr_frac} * ${dim_size} / 1" | bc)
        all_slices="${all_slices} ${curr_slice}"
    done
    echo "${all_slices}"
}

## If transform data into MNI305
VOLFILE=${RECONOUT}/mri/nu.mgz
L_P_SURF=${RECONOUT}/surf/lh.pial
R_P_SURF=${RECONOUT}/surf/rh.pial
L_W_SURF=${RECONOUT}/surf/lh.white
R_W_SURF=${RECONOUT}/surf/rh.white
## Apply rigid transform
if [[ ${TransData} -eq 1 ]]
then
    TRANS_LTA=${RECONOUT}/mri/rigid2MNI305.lta
    SOUR_IMAGE=${RECONOUT}/mri/brain.mgz
    TARG_IMAGE=${FREESURFER_HOME}/subjects/fsaverage/mri/brain.mgz
    if [[ ! -f ${TRANS_LTA} ]]
    then
        mri_robust_register --mov ${SOUR_IMAGE} --dst ${TARG_IMAGE} --lta ${TRANS_LTA} --satit --iscale
    fi
    mri_vol2vol --mov ${VOLFILE} --targ ${TARG_IMAGE} --lta ${TRANS_LTA} --o ${TMPODIR}/nu.mgz --trilin --keep-precision
    mris_transform ${L_P_SURF} ${TRANS_LTA} ${TMPODIR}/lh.pial
    mris_transform ${R_P_SURF} ${TRANS_LTA} ${TMPODIR}/rh.pial
    mris_transform ${L_W_SURF} ${TRANS_LTA} ${TMPODIR}/lh.white
    mris_transform ${R_W_SURF} ${TRANS_LTA} ${TMPODIR}/rh.white
    VOLFILE=${TMPODIR}/nu.mgz
    L_P_SURF=${TMPODIR}/lh.pial
    R_P_SURF=${TMPODIR}/rh.pial
    L_W_SURF=${TMPODIR}/lh.white
    R_W_SURF=${TMPODIR}/rh.white
fi
## Apply affine transform
if [[ ${TransData} -eq 2 ]]
then
    TRANS_LTA=${RECONOUT}/mri/affine2MNI305.lta
    SOUR_IMAGE=${RECONOUT}/mri/brain.mgz
    TARG_IMAGE=${FREESURFER_HOME}/subjects/fsaverage/mri/brain.mgz
    if [[ ! -f ${TRANS_LTA} ]]
    then
        lta_convert --inmni ${RECONOUT}/mri/transforms/talairach.xfm --outlta ${TRANS_LTA} --src ${SOUR_IMAGE} --trg ${TARG_IMAGE}
    fi
    mri_vol2vol --mov ${VOLFILE} --targ ${TARG_IMAGE} --lta ${TRANS_LTA} --o ${TMPODIR}/nu.mgz --trilin --keep-precision
    mris_transform ${L_P_SURF} ${TRANS_LTA} ${TMPODIR}/lh.pial
    mris_transform ${R_P_SURF} ${TRANS_LTA} ${TMPODIR}/rh.pial
    mris_transform ${L_W_SURF} ${TRANS_LTA} ${TMPODIR}/lh.white
    mris_transform ${R_W_SURF} ${TRANS_LTA} ${TMPODIR}/rh.white
    VOLFILE=${TMPODIR}/nu.mgz
    L_P_SURF=${TMPODIR}/lh.pial
    R_P_SURF=${TMPODIR}/rh.pial
    L_W_SURF=${TMPODIR}/lh.white
    R_W_SURF=${TMPODIR}/rh.white
fi

## Plot the slices
DIM=($(mri_info ${VOLFILE} --dim))
SLICES=($(frac_to_slices ${FRACS} ${DIM[0]}))
L_P_SURF=${L_P_SURF}:edgecolor=yellow
R_P_SURF=${R_P_SURF}:edgecolor=yellow
L_W_SURF=${L_W_SURF}:edgecolor=blue
R_W_SURF=${R_W_SURF}:edgecolor=blue
echo "freeview -v ${VOLFILE} -f ${L_P_SURF} ${R_P_SURF} ${L_W_SURF} ${R_W_SURF} --layout 1 --viewsize ${WIDTH} ${WIDTH}" > fv_cmd.txt
## Add the slice options
curr_idx=1
for curr_slice in "${SLICES[@]}"
do
    full_idx=$(printf "%02d" ${curr_idx})
    echo "-viewport x -slice ${curr_slice} 1 1 -ss X${full_idx}.png" >> fv_cmd.txt
    echo "-viewport y -slice 1 1 ${curr_slice} -ss Y${full_idx}.png" >> fv_cmd.txt
    echo "-viewport z -slice 1 ${curr_slice} 1 -ss Z${full_idx}.png" >> fv_cmd.txt
    curr_idx=$((curr_idx + 1))
done
echo "-quit" >> fv_cmd.txt
## Make the screenshots
xvfb-run -a freeview -cmd fv_cmd.txt

## Merge all slices
for curr_dim in X Y Z
do
    convert ${curr_dim}*.png +append ${curr_dim}_view.png
done
convert *_view.png -append ${OUTDIR}/${OUTFILE}

## Remove temporary folder
cd ${ORIGDIR}
rm -r ${TMPODIR}

## Check the output file
if [[ ! -f ${OUTDIR}/${OUTFILE} ]]
then
    echo "BrainFex Error: Making a figure of surface reconstruction failed. Please check !!!"
    exit 1
fi

