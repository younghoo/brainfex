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
This script makes a figure of a few orthogonal slices for fast quality check
$segline
Usage example:
bash $0 
        -a /home/alex/input/t1.nii.gz
        -b /home/alex/input/t1_brainmask.nii.gz
        -c /home/alex/output
        -d t1_brainmask.png
$segline
Required arguments:
        -a: input as the background image
        -b: input as the foreground image (set to none if no input)
        -c: output folder to save the figure
        -d: output filename of the figure
Optional arguments:
        -e: reorient to standard orientation (0/1; default 1)
        -f: spatial layout (1/2: row-/column-wise; default 1)
        -g: visual mode for the foreground image (1/2/3/4/5: full/border/edge/mask/reg; default 1)
        -h: scale factor (default 1)
        -i: slices fractions for X dimension (default 0.35,0.45,0.55,0.65)
        -j: slices fractions for Y dimension (default 0.35,0.45,0.55,0.65)
        -k: slices fractions for Z dimension (default 0.35,0.45,0.55,0.65)
$segline
Note: 
        If no -i/-j/-k are specified, all three dimensions will be used with default fractions;
        If at least one dimension is specified, only specified dimensions will be used.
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
    while getopts "a:b:c:d:e:f:g:h:i:j:k:" OPT
    do
        case $OPT in
            a) ## input as background
                INPUT_BG=$OPTARG
                ;;
            b) ## input as foreground
                INPUT_FG=$OPTARG
                ;;
            c) ## output directory
                OUTDIR=$OPTARG
                ;;
            d) ## output filename
                OUTFILE=$OPTARG
                ;;
            e) ## reorient to standard orientation
                REORIENT=$OPTARG
                ;;
            f) ## spatial layout
                LAYOUT=$OPTARG
                ;;
            g) ## visual mode
                VISMODE=$OPTARG
                ;;
            h) ## scale factor
                SCALE=$OPTARG
                ;;
            i) ## X slice fractions
                X_FRACS=$OPTARG
                ;;
            j) ## Y slice fractions
                Y_FRACS=$OPTARG
                ;;
            k) ## Z slice fractions
                Z_FRACS=$OPTARG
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
if [[ ${INPUT_FG} == "none" ]]
then
    PARAMS="-a ${INPUT_BG} -b ${OUTDIR}"
else
    PARAMS="-a ${INPUT_BG} -a ${INPUT_FG} -b ${OUTDIR}"
fi
bash ${BrainFex}/code/ZOTHERS/check_inout.sh ${PARAMS}
if [[ $? -eq 1 ]]
then
    exit 1
fi

## If reorient to standard space
if [[ -z ${REORIENT} ]]
then
    REORIENT=1
fi

## If set the spatial layout
if [[ -z ${LAYOUT} ]]
then
    LAYOUT=1
fi

## If set the visual mode
if [[ -z ${VISMODE} ]]
then
    VISMODE=1
fi

## If set scale factor
if [[ -z ${SCALE} ]]
then
    SCALE=1
fi

## If no dimensions specified at all, use all three with defaults
if [[ -z ${X_FRACS} ]] && [[ -z ${Y_FRACS} ]] && [[ -z ${Z_FRACS} ]]
then
    X_FRACS=0.35,0.45,0.55,0.65
    Y_FRACS=0.35,0.45,0.55,0.65
    Z_FRACS=0.35,0.45,0.55,0.65
fi

## Make temporary folder
ORIGDIR=$(pwd)
TMPODIR=${OUTDIR}/tmpo_$$_$(date +%s)_${RANDOM}
mkdir -p ${TMPODIR}
cd ${TMPODIR}

## Reorient to standard orientation
if [[ ${REORIENT} -eq 1 ]]
then
    fslreorient2std ${INPUT_BG} data_bg.nii.gz; INPUT_BG=data_bg.nii.gz
    if [[ ${INPUT_FG} != "none" ]]
    then
        fslreorient2std ${INPUT_FG} data_fg.nii.gz; INPUT_FG=data_fg.nii.gz
    fi
fi

## Prepare data for plot
if [[ ${INPUT_FG} == "none" ]]
then
    MinMax=($(fslstats ${INPUT_BG} -r))
    fslmaths ${INPUT_BG} -max ${MinMax[0]} -min ${MinMax[1]} data_vis.nii.gz
else
    ## Show the full data
    if [[ ${VISMODE} -eq 1 ]]
    then
        MinMax=($(fslstats ${INPUT_FG} -r))
        overlay 1 0 ${INPUT_BG} -a ${INPUT_FG} ${MinMax[0]} ${MinMax[1]} data_vis.nii.gz
    fi
    ## Show image border only
    if [[ ${VISMODE} -eq 2  ]]
    then
        fslmaths ${INPUT_FG} -ero fg_ero.nii.gz
        fslmaths ${INPUT_FG} -sub fg_ero.nii.gz -abs -bin fg_border.nii.gz
        overlay 0 0 ${INPUT_BG} -a fg_border.nii.gz 1 1 data_vis.nii.gz
    fi
    ## Show image edge only
    if [[ ${VISMODE} -eq 3 ]]
    then
        fslmaths ${INPUT_FG} -dog_edge 1 1.6 fg_edge.nii.gz
        overlay 0 0 ${INPUT_BG} -a fg_edge.nii.gz 1 1 data_vis.nii.gz
    fi
    ## Show image mask
    if [[ ${VISMODE} -eq 4 ]]
    then
        fslmaths ${INPUT_FG} -abs -bin fg_mask.nii.gz
        overlay 1 0 ${INPUT_BG} -a fg_mask.nii.gz 1 1 data_vis.nii.gz
    fi
fi

## Plot the slices
PARAMS=""
## Add X dimension slices
if [[ ! -z ${X_FRACS} ]]
then
    IFS=',' read -r -a x_fracs <<< "${X_FRACS}"
    curr_idx=1
    for curr_frac in "${x_fracs[@]}"
    do
        PARAMS+="-x ${curr_frac} X${curr_idx}.png "
        curr_idx=$((curr_idx + 1))
    done
fi
## Add Y dimension slices
if [[ ! -z ${Y_FRACS} ]]
then
    IFS=',' read -r -a y_fracs <<< "${Y_FRACS}"
    curr_idx=1
    for curr_frac in "${y_fracs[@]}"
    do
        PARAMS+="-y ${curr_frac} Y${curr_idx}.png "
        curr_idx=$((curr_idx + 1))
    done
fi
## Add Z dimension slices
if [[ ! -z ${Z_FRACS} ]]
then
    IFS=',' read -r -a z_fracs <<< "${Z_FRACS}"
    curr_idx=1
    for curr_frac in "${z_fracs[@]}"
    do
        PARAMS+="-z ${curr_frac} Z${curr_idx}.png "
        curr_idx=$((curr_idx + 1))
    done
fi
## The reg mode is dedicated to check registration accuracy 
if [[ ${VISMODE} -eq 5 ]]
then
    slicer ${INPUT_BG} ${INPUT_FG} -s ${SCALE} -u ${PARAMS}
else
    slicer data_vis.nii.gz -s ${SCALE} -u ${PARAMS}
fi

## Merge all slices
## Stack views vertically (X, Y, Z each as a row)
if [[ ${LAYOUT} -eq 1 ]]
then
    for curr_dim in X Y Z
    do
        if ls ${curr_dim}*.png 1> /dev/null 2>&1
        then
            convert ${curr_dim}*.png +append ${curr_dim}_view.png
        fi
    done
    convert *_view.png -append ${OUTDIR}/${OUTFILE}
fi
## Stack views horizontally (X, Y, Z each as a column)
if [[ ${LAYOUT} -eq 2 ]]
then
    for curr_dim in X Y Z
    do
        if ls ${curr_dim}*.png 1> /dev/null 2>&1
        then
            convert ${curr_dim}*.png -append ${curr_dim}_view.png
        fi
    done
    convert *_view.png +append ${OUTDIR}/${OUTFILE}
fi

## Remove temporary folder
cd ${ORIGDIR}
rm -r ${TMPODIR}

## Check the output file
if [[ ! -f ${OUTDIR}/${OUTFILE} ]]
then
    echo "BrainFex Error: Making a figure of orthogonal slices failed. Please check !!!"
    exit 1
fi

