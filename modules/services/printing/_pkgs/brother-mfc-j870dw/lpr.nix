{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  patchelf,
  pkgsi686Linux,
  python3,
}:
stdenvNoCC.mkDerivation rec {
  pname = "mfcj870dwlpr";
  version = "3.0.0-1";
  src = fetchurl {
    url = "https://download.brother.com/welcome/dlf006855/mfcj870dwlpr-${version}.i386.deb";
    hash = "sha256-9VeCEJbb/GxeZe+8InraSaoqFMBJQSCNC0hrj+NNBM4=";
  };

  nativeBuildInputs = [
    dpkg
    patchelf
    python3
  ];
  dontUnpack = true;
  installPhase = ''
    runHook preInstall
    dpkg-deb -x "$src" deb
    model=deb/opt/brother/Printers/mfcj870dw
    # Only the model data is needed, not Brother's printcap installer.
    inf="$out/share/mfcj870dw/inf"
    mkdir -p "$out/libexec" "$inf/lut"
    install -m644 "$model/inf"/{ImagingArea,PaperDimension,paperinfij2,brmfcj870dw{func,rc}} "$inf/"
    install -m644 "$model/inf/lut/"*.BCM "$inf/lut/"
    install -m755 "$model/lpd/brmfcj870dwfilter" deb/usr/bin/brprintconf_mfcj870dw "$out/libexec/"

    # As in mfcj880dwlpr, shorter NUL-padded strings preserve ELF offsets.
    # Both binaries run from a private job directory with a link to the model data.
    python3 - <<'PY'
    import os
    from pathlib import Path

    def relocate(binary, replacements):
        path = Path(os.environ['out'], 'libexec', binary)
        data = path.read_bytes()
        for old, new in replacements.items():
            if data.count(old + b'\0') != 1 or len(new) > len(old):
                raise ValueError(f'Unexpected {binary} layout for {old!r}')
            data = data.replace(old + b'\0', new.ljust(len(old) + 1, b'\0'))
        path.write_bytes(data)

    relocate('brprintconf_mfcj870dw', {
        b'/opt/brother/Printers/%s/inf/br%sfunc': b'mfcj870dw/inf/brmfcj870dwfunc',
        b'/opt/brother/Printers/%s/inf/br%src': b'job.rc',
        b'/var/tmp/lprng_%s_rcname': b'lprng_%s_rcname',
    })
    relocate('brmfcj870dwfilter', {
        b'/opt/brother/Printers/%s/inf/ImagingArea': b'mfcj870dw/inf/ImagingArea',
        b'/opt/brother/Printers/': b'./',
        # 3.0.0-1 looks up the numeric raster DPI key in its quality-mode
        # table. Only the renderer needs fixing: brprintconf writes both.
        b'BRResolution': b'BResolution',
    })
    PY
    for bin in brprintconf_mfcj870dw brmfcj870dwfilter; do
      patchelf --set-interpreter ${pkgsi686Linux.glibc}/lib/ld-linux.so.2 "$out/libexec/$bin"
    done
    runHook postInstall
  '';

  meta = {
    description = "Brother MFC-J870DW 32-bit configuration and raster tools";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [
      "x86_64-linux"
      "i686-linux"
    ];
  };
}
