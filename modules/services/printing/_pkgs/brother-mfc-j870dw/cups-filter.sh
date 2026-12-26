#!@bash@
set -euo pipefail
export PATH='@path@' LC_ALL=C
umask 077

# CUPS supplies PostScript on stdin or as its sixth argument. Open the
# optional file before changing directories. Only printer data goes to stdout.
if (( $# == 6 )); then
    exec < "$6"
elif (( $# != 5 )); then
    echo 'ERROR: Expected job-id user title copies options [file]' >&2
    exit 1
fi

job=$(mktemp -d)
trap 'rm -rf -- "$job"' EXIT
trap 'exit 1' HUP INT TERM
cd "$job"
ln -s @lpr@/share/mfcj870dw mfcj870dw
inf=mfcj870dw/inf
install -m600 "$inf/brmfcj870dwrc" job.rc
ppd=${PPD:-@out@/share/cups/model/brother_mfcj870dw_printer_en.ppd}
@out@/libexec/configure-job "$ppd" "$5" @lpr@/libexec/brprintconf_mfcj870dw </dev/null >&2

# Same geometry as Brother's psconvertij2: the raster sizes are given at
# 600 dpi, but the page and imaging boxes are in PostScript points.
paper=$(awk -F= '$1 == "PaperType" {print $2}' job.rc)
dpi=$(awk -F= '$1 == "BRResolution" {print $2}' job.rc)
geometry() {
    awk -v key="$paper:" '$1 == key {$1=""; print; exit}' "$inf/$1"
}
read -r width height < <(geometry paperinfij2)
read -r left top right bottom < <(geometry ImagingArea)
read -r _ page_height < <(geometry PaperDimension)
box="$left $((page_height-bottom)) $right $((page_height-top))"
offset="-$left $((page_height-bottom))"

gs -q -dNOPROMPT -dNOPAUSE -dBATCH -dSAFER -sDEVICE=ppmraw -sstdout=%stderr \
    -sOutputFile=- -r"$dpi" -g"$((width*dpi/600))x$((height*dpi/600))" \
    -c "<</ImagingBBox [$box] /PageOffset [$offset]>> setpagedevice" -f - |
    @lpr@/libexec/brmfcj870dwfilter -pi "$inf/paperinfij2" -rc job.rc
