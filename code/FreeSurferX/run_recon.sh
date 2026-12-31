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
This script runs the default pipeline of recon-all
$segline
Usage example:
bash $0 
        -a /home/alex/input/t1.nii.gz
        -b /home/alex/output
        -c reconout
$segline
Required arguments:
        -a: raw T1 image as input
        -b: output directory
        -c: folder to save recon-all output
Optional arguments:
        -d: raw T2 image as input to refine surface
        -e: raw FLAIR image as input to refine surface
        -f: number of CPU cores for parallel computation (default 1)
        -g: use SynthStrip for skull stripping (0/1; default 0)
        -h: keep fsaverage link (0/1; default 0)
        -i: high resolution mode (0/1/2; default 0)
$segline
Note:
        If both T2 and FLAIR are provided, FLAIR takes precedence.
        -i 1: high-resolution volumes, no surface decimation.
        -i 2: high-resolution volumes with surface decimation.   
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
    while getopts "a:b:c:d:e:f:g:h:i:" OPT
    do
        case $OPT in
            a) ## T1 input file
                INPUT=$OPTARG
                ;;
            b) ## output directory
                OUTDIR=$OPTARG
                ;;
            c) ## folder to save recon-all results
                RECONOUT=$OPTARG
                ;;
            d) ## T2 file
                T2IN=$OPTARG
                ;;
            e) ## FLAIR file
                FLAIRIN=$OPTARG
                ;;
            f) ## number of CPU cores for OpenMP
                NCPUS=$OPTARG
                ;;
            g) ## use SynthStrip for skull stripping
                SynthStrip=$OPTARG
                ;;
            h) ## keep fsaverage link
                KeepFSAVG=$OPTARG
                ;;
            i) ## high resolution mode
                HighRes=$OPTARG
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

## If INPUT file/OUTPUT folder exist?
bash ${BrainFex}/code/ZOTHERS/check_inout.sh -a ${INPUT} -b ${OUTDIR}
if [[ $? -eq 1 ]]
then
    exit 1
fi

## If T2 provided?
if [[ ! -z ${T2IN} ]]
then
    bash ${BrainFex}/code/ZOTHERS/check_inout.sh -a ${T2IN}
    if [[ $? -eq 1 ]]
    then
        exit 1
    fi
    MOREPARAS="-T2 ${T2IN} -T2pial"
fi

## If FLAIR provided?
if [[ ! -z ${FLAIRIN} ]]
then
    bash ${BrainFex}/code/ZOTHERS/check_inout.sh -a ${FLAIRIN}
    if [[ $? -eq 1 ]]
    then
        exit 1
    fi
    MOREPARAS="-FLAIR ${FLAIRIN} -FLAIRpial"
fi

## If CPU cores specified?
if [[ ! -z ${NCPUS} ]]
then
    MOREPARAS="${MOREPARAS} -openmp ${NCPUS}"
fi

## If use SynthStrip?
if [[ ${SynthStrip} -eq 1 ]]
then
    export FS_ALLOW_DEEP=1
    MOREPARAS="${MOREPARAS} -synthstrip"
fi

## High resolution mode
HighRes=0
if [[ ${HighRes} -eq 1 ]]
then
    MOREPARAS="${MOREPARAS} -cm"
fi
if [[ ${HighRes} -eq 2 ]]
then
    MOREPARAS="${MOREPARAS} -cm -decimate"
fi

## Run the default pipeline of recon-all
export SUBJECTS_DIR=${OUTDIR}
SUBJECT=${RECONOUT}
recon-all -i ${INPUT} -s ${SUBJECT} -all ${MOREPARAS}

## Remove redundent link
if [[ ${KeepFSAVG} -ne 1 ]]
then
    rm ${SUBJECTS_DIR}/fsaverage
fi

## Check whether recon-all finished successfully
STATUS=$(tail -n 1 ${SUBJECTS_DIR}/${SUBJECT}/scripts/recon-all.log | grep "finished without error" | wc -l)
if [[ ${STATUS} -ne 1 ]]
then
    echo "BrainFex Error: The default pipeline of recon-all failed. Please check !!!"
    exit 1
fi

