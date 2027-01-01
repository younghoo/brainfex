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
This script makes a figure of a binary volume mask for fast quality check
$segline
Usage example:
bash $0 
        -a /home/alex/input/nu.mgz
        -b /home/alex/input/brain_mask.nii.gz
        -c /home/alex/output
        -d brain_mask.png
$segline
Required arguments:
        -a: input as the background image
        -b: input as the binary mask image
        -c: output folder to save the figure
        -d: output filename of the figure
Optional arguments:
        -e: slices fractions for X dimension (default 0.3,0.4,0.5,0.6,0.7)
        -f: slices fractions for Y dimension (default 0.3,0.4,0.5,0.6,0.7)
        -g: slices fractions for Z dimension (default 0.3,0.4,0.5,0.6,0.7)
        -h: opacity of the mask (0-1; default 0.5)
        -i: color of the mask (default red)
        -j: convert to conformed space
        -k: crop size in fraction
        -l: subplot width of a single slice (default 500 px)
$segline
Note: 
        If no -e/-f/-g are specified, all three dimensions will be used with default fractions;
        If at least one dimension is specified, only specified dimensions will be used.
        Input images are assumed to be in conformed space. Use -j to convert otherwise.
        The binary mask is assumed to contain 0 for background and non-zero for mask voxels.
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
    while getopts "a:b:c:d:e:f:g:h:i:j:k:l:" OPT
    do
        case $OPT in
            a) ## input as background
                IN_BG=$OPTARG
                ;;
            b) ## input as binary mask
                IN_MASK=$OPTARG
                ;;
            c) ## output directory
                OUTDIR=$OPTARG
                ;;
            d) ## output filename
                OUTFILE=$OPTARG
                ;;
            e) ## X slice fractions
                X_FRACS=$OPTARG
                ;;
            f) ## Y slice fractions
                Y_FRACS=$OPTARG
                ;;
            g) ## Z slice fractions
                Z_FRACS=$OPTARG
                ;;
            h) ## opacity
                OPACITY=$OPTARG
                ;;
            i) ## mask color
                COLOR=$OPTARG
                ;;
            j) ## convert to conformed space
                CONFORM=$OPTARG
                ;;
            k) ## crop size in fraction
                CROP_SIZE=$OPTARG
                ;;
            l) ## subplot width
                WIDTH=$OPTARG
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
bash ${BrainFex}/code/ZOTHERS/check_inout.sh -a ${IN_BG} -a ${IN_MASK} -b ${OUTDIR}
if [[ $? -eq 1 ]]
then
    exit 1
fi

## If no dimensions specified at all, use all three with defaults
if [[ -z ${X_FRACS} ]] && [[ -z ${Y_FRACS} ]] && [[ -z ${Z_FRACS} ]]
then
    X_FRACS=0.3,0.4,0.5,0.6,0.7
    Y_FRACS=0.3,0.4,0.5,0.6,0.7
    Z_FRACS=0.3,0.4,0.5,0.6,0.7
fi

## If set opacity
if [[ -z ${OPACITY} ]]
then
    OPACITY=0.5
fi

## If set mask color
if [[ -z ${COLOR} ]]
then
    COLOR=red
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

## If convert to conformed space
if [[ ! -z ${CONFORM} ]]
then
    mri_convert -c ${IN_BG} bg_conformed.mgz
    mri_convert -c -rt nearest ${IN_MASK} mask_conformed.mgz
    IN_BG=bg_conformed.mgz
    IN_MASK=mask_conformed.mgz
fi

## If crop image
if [[ ! -z ${CROP_SIZE} ]]
then
    DIM=($(mri_info ${IN_BG} --dim))
    dim_x=$(echo "${CROP_SIZE} * ${DIM[0]} / 1" | bc)
    dim_y=$(echo "${CROP_SIZE} * ${DIM[2]} / 1" | bc)
    dim_z=$(echo "${CROP_SIZE} * ${DIM[1]} / 1" | bc)
    center_x=$((DIM[0] / 2))
    center_y=$((DIM[2] / 2))
    center_z=$((DIM[1] / 2))
    mri_convert ${IN_BG} bg_cropped.mgz --crop ${center_x} ${center_y} ${center_z} --cropsize ${dim_x} ${dim_y} ${dim_z}
    mri_convert ${IN_MASK} mask_cropped.mgz --crop ${center_x} ${center_y} ${center_z} --cropsize ${dim_x} ${dim_y} ${dim_z}
    IN_BG=bg_cropped.mgz
    IN_MASK=mask_cropped.mgz
fi

## Convert fractions to slice indices
frac_to_slices() {
    local frac_str=$1
    local dim_size=$2
    local all_slices=""
    IFS=',' read -r -a all_fracs <<< "${frac_str}"
    for curr_frac in "${all_fracs[@]}"
    do
        curr_slice=$(echo "${curr_frac} * ${dim_size} / 1" | bc)
        all_slices="${all_slices} ${curr_slice}"
    done
    echo "${all_slices}"
}
DIM=($(mri_info ${IN_BG} --dim))
if [[ ! -z ${X_FRACS} ]]
then
    X_SLICES=($(frac_to_slices ${X_FRACS} ${DIM[0]}))
fi
if [[ ! -z ${Y_FRACS} ]]
then
    Y_SLICES=($(frac_to_slices ${Y_FRACS} ${DIM[2]}))
fi
if [[ ! -z ${Z_FRACS} ]]
then
    Z_SLICES=($(frac_to_slices ${Z_FRACS} ${DIM[1]}))
fi

## Plot the slices
MASK_OPT=colormap=binary:binary_color=${COLOR}:opacity=${OPACITY}
echo "freeview -v ${IN_BG} ${IN_MASK}:${MASK_OPT} --layout 1 --viewsize ${WIDTH} ${WIDTH}" > fv_cmd.txt
## Add the slice options for X dimension
if [[ ! -z ${X_FRACS} ]]
then
    curr_idx=1
    for curr_slice in "${X_SLICES[@]}"
    do
        full_idx=$(printf "%02d" ${curr_idx})
        echo "-viewport x -slice ${curr_slice} 1 1 -ss X${full_idx}.png" >> fv_cmd.txt
        curr_idx=$((curr_idx + 1))
    done
fi
## Add the slice options for Y dimension
if [[ ! -z ${Y_FRACS} ]]
then
    curr_idx=1
    for curr_slice in "${Y_SLICES[@]}"
    do
        full_idx=$(printf "%02d" ${curr_idx})
        echo "-viewport y -slice 1 1 ${curr_slice} -ss Y${full_idx}.png" >> fv_cmd.txt
        curr_idx=$((curr_idx + 1))
    done
fi
## Add the slice options for Z dimension
if [[ ! -z ${Z_FRACS} ]]
then
    curr_idx=1
    for curr_slice in "${Z_SLICES[@]}"
    do
        full_idx=$(printf "%02d" ${curr_idx})
        echo "-viewport z -slice 1 ${curr_slice} 1 -ss Z${full_idx}.png" >> fv_cmd.txt
        curr_idx=$((curr_idx + 1))
    done
fi
echo "-quit" >> fv_cmd.txt
## Make the screenshots
xvfb-run -a freeview -cmd fv_cmd.txt

## Merge all slices
for curr_dim in X Y Z
do
    if ls ${curr_dim}*.png 1> /dev/null 2>&1
    then
        convert ${curr_dim}*.png +append ${curr_dim}_view.png
    fi
done
convert *_view.png -append ${OUTDIR}/${OUTFILE}

## Remove temporary folder
cd ${ORIGDIR}
rm -r ${TMPODIR}

## Check the output file
if [[ ! -f ${OUTDIR}/${OUTFILE} ]]
then
    echo "BrainFex Error: Making a figure of binary volume mask failed. Please check !!!"
    exit 1
fi

