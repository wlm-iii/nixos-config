set -euo pipefail
export PPD="$out/share/cups/model/brother_mfcj870dw_printer_en.ppd"
filter="$out/lib/cups/filter/brother_lpdwrapper_mfcj870dw"
# cupstestppd requires root-owned filters; Nix takes ownership after the build.
cupstestppd -I filters "$PPD"
grep -Fq 'application/vnd.cups-postscript 0 brother_lpdwrapper_mfcj870dw"' "$PPD"
test -x "$filter"

ln -s "$lpr/share/mfcj870dw" mfcj870dw
configure() {
    install -m600 mfcj870dw/inf/brmfcj870dwrc job.rc
    "$out/libexec/configure-job" "$PPD" "$1" "$lpr/libexec/brprintconf_mfcj870dw"
}
configure 'print-color-mode=monochrome print-quality=5 sides=two-sided-long-edge'
grep -Fx ColorOrMono=Mono job.rc
grep -Fx BResolution=Best job.rc
grep -Fx BRDuplex=DuplexNoTumble job.rc
grep -Fx Media=PlainDuplex job.rc

for mode in Duplex1 Duplex2; do
    configure "sides=two-sided-short-edge BRDuplexMode=$mode BRSlowDrying=ON"
    grep -Fx BRDuplex=DuplexTumble job.rc
    grep -Fx "BRDuplexMode=$mode" job.rc
    grep -Fx SlowDrying=ON job.rc
done

# A job without overrides must still receive the original PPD defaults.
configure ''
grep -Fx BRDuplex=None job.rc
grep -Fx BRDuplexMode=Normal job.rc
grep -Fx SlowDrying=OFF job.rc
grep -Fx Media=Plain job.rc

configure 'BRDuplex=DuplexTumble BRBrightness=-3 PageSize=A4'
grep -Fx BRDuplex=DuplexTumble job.rc
grep -Fx Brightness=-3 job.rc
grep -Fx PaperType=A4 job.rc

configure 'BRMediaType=Glossy print-quality=4 BRColorMatching=Natural sides=one-sided'
grep -Fx ColorMatch=Natural job.rc
grep -Fx BResolution=Photo job.rc
grep -Fx BRDuplex=None job.rc
if configure 'BRMediaType=Glossy BRResolution=Photo Duplex=DuplexTumble' 2>conflict.log; then
    echo 'Unexpectedly accepted duplex on glossy paper' >&2
    exit 1
fi

grep -Fq 'Conflicting MFC-J870DW' conflict.log

# Exercise both CUPS input modes and require different printer data, not
# merely different settings in the temporary file.
printf '%%!PS\n1 0 0 setrgbcolor 72 500 72 72 rectfill showpage\n' > sample.ps
"$filter" 1 user test 1 'BRMonoColor=Color' sample.ps > color.prn
"$filter" 2 user test 1 'BRMonoColor=Mono' < sample.ps > mono.prn
"$filter" 3 user test 1 'BRResolution=Best' < sample.ps > best.prn
"$filter" 4 user test 1 'print-quality=5' < sample.ps > high.prn
cmp best.prn high.prn
for file in color.prn mono.prn best.prn; do test -s "$file"; done
if cmp -s color.prn mono.prn || cmp -s color.prn best.prn; then
    echo 'Renderer ignored color or quality' >&2
    exit 1
fi

for edge in long short; do
    "$filter" 5 user test 1 "sides=two-sided-$edge-edge" "$(dirname "$0")/test-page.ps" > "$edge.prn"
    test -s "$edge.prn"
done
if cmp -s long.prn short.prn; then
    echo 'Renderer ignored duplex binding' >&2
    exit 1
fi
