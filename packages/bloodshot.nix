{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  cairo,
  ffmpeg,
  fontconfig,
  freetype,
  fribidi,
  harfbuzz,
  icu,
  libexif,
  libGL,
  libGLU,
  libpng,
  libxcb,
  libxkbcommon,
  vulkan-loader,
  wayland,
  zlib,
}:

stdenv.mkDerivation rec {
  pname = "bloodshot";
  version = "0.1.1";

  src = fetchurl {
    url = "https://github.com/anomalyco/bloodshot/releases/download/v${version}/bloodshot-${version}-linux-x64.tar.gz";
    hash = "sha256-geMYtfzYGxUOEy1KmCgBl5kzyrsnyysX1Tf+UEXeyx8=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    cairo
    # Must provide libavcodec.so.62, i.e. FFmpeg 8
    ffmpeg
    fontconfig
    freetype
    fribidi
    harfbuzz
    libexif
    libGLU
    libpng
    libxcb
    libxkbcommon
    stdenv.cc.cc.lib
    wayland
    zlib
  ];

  # Loaded with dlopen
  runtimeDependencies = [
    icu
    libGL
    vulkan-loader
    wayland
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 bloodshot $out/bin/bloodshot
    install -Dm644 LICENSE THIRD-PARTY-NOTICES.md -t $out/share/licenses/bloodshot
    runHook postInstall
  '';

  # Runs ffmpeg and ffprobe to read and encode media.
  # Path tracing 3D scenes on the Renoir iGPU hangs it until the kernel resets
  # the GPU, so trace on the CPU. Set BLOODSHOT_TRACE=auto to try the GPU again.
  postFixup = ''
    wrapProgram $out/bin/bloodshot \
      --prefix PATH : ${lib.makeBinPath [ ffmpeg ]} \
      --set-default BLOODSHOT_TRACE cpu
  '';

  meta = {
    description = "Code-first film studio written in Blood";
    homepage = "https://github.com/anomalyco/bloodshot";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "bloodshot";
  };
}
