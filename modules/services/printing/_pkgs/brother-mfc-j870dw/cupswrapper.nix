{
  lib,
  stdenv,
  fetchurl,
  cups,
  ghostscript,
  coreutils,
  gawk,
  bash,
  lpr,
}:
stdenv.mkDerivation rec {
  pname = "mfcj870dw-cupswrapper";
  version = "3.0.0-1";
  src = fetchurl {
    url = "https://download.brother.com/welcome/dlf006869/mfcj870dw_cupswrapper_GPL_source_${version}.tar.gz";
    hash = "sha256-6L92Y6WOvi/QsypOxqGe1u2CwSCGyrQB3B1Gr/kDvXU=";
  };

  buildInputs = [ cups ];
  # Advertise standard CUPS duplex controls. The filter maps plain paper to
  # PlainDuplex automatically. Retain all other media and page constraints.
  postPatch = ''
    sed -i -E '
      /^\*UIConstraints:.*\*BRDuplex Duplex(No)?Tumble \*BRMediaType Plain"/d
      s/BRDuplex\b/Duplex/g
    ' PPD/brother_mfcj870dw_printer_en.ppd
  '';

  buildPhase = ''
    runHook preBuild
    $CC -Wall -Wextra -Wno-deprecated-declarations -Ibrcupsconfpt1 \
      ${./configure-job.c} -lcups -o configure-job
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm644 PPD/brother_mfcj870dw_printer_en.ppd -t "$out/share/cups/model"
    install -Dm755 configure-job -t "$out/libexec"
    filter="$out/lib/cups/filter/brother_lpdwrapper_mfcj870dw"
    mkdir -p "$(dirname "$filter")"
    substitute ${./cups-filter.sh} "$filter" \
      --replace-fail '@bash@' '${bash}/bin/bash' \
      --replace-fail '@path@' '${
        lib.makeBinPath [
          coreutils
          gawk
          ghostscript
        ]
      }' \
      --replace-fail '@lpr@' '${lpr}' \
      --replace-fail '@out@' "$out"
    chmod 755 "$filter"
    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ cups ];
  installCheckPhase = ''
    runHook preInstallCheck
    export lpr=${lpr}
    ${bash}/bin/bash ${./tests}/check.sh
    runHook postInstallCheck
  '';

  passthru = { inherit lpr; };
  meta = {
    description = "Brother MFC-J870DW CUPS driver";
    license = lib.licenses.gpl2Plus;
    inherit (lpr.meta) platforms;
  };
}
