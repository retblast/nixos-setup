{ pkgs, lib, stdenv, fetchurl }:

let
  version = "2026.47.7";
  ffmpegPatchBase = "https://raw.githubusercontent.com/LadybirdBrowser/ladybird/${version}/Meta/CMake/vcpkg/overlay-ports/ffmpeg";
  ffmpegPatch = name: hash: fetchurl {
    url = "${ffmpegPatchBase}/${name}";
    inherit hash;
  };
  privateFFmpeg = stdenv.mkDerivation {
    pname = "ladybird-ffmpeg";
    version = "9.0.2";
    src = fetchurl {
      url = "https://ffmpeg.org/releases/ffmpeg-9.0.2.tar.xz";
      hash = "sha512-d1b4Q0NxubwdAc9Xi/SQFOBYsIacPB3wUDD19ANfHe9ksufbo880DaTcjdkjndX4lFMMnkV5OsJ4doBweapUag==";
    };

    patches = [
      (ffmpegPatch "0100-ladybird-symbol-version-nodes.patch"
        "sha512-P1nuVvO1aiI5tB8ycHLaWpgPdzDf9gU+yU7l/Ezu30m1OfXBYZxYKLE6qE8dINXfPRWwuNYQwcf+tOYW7RS5Kw==")
      (ffmpegPatch "0101-vulkan-decode-dpb-distinct-no-drm-modifiers.patch"
        "sha512-RiU0KpWMgyfWIAjtNebut85r3z7O5AJobM0mb6KN3BNlQoQLTFMWZHWor8QGuBUdApiHeP1XD8vu4B2rauFkeg==")
      (ffmpegPatch "0102-vulkan-av1-clear-unused-ref-frame-mvs.patch"
        "sha512-FW3gyLfpmunQZJjTFo+gxFsI3c4b3qE72Y4icVcR3GQk+34Lxg68e/r+AvWGpE56/vUTMpuDojfeQyQAWT8ktA==")
      ../patches/ladybird-ffmpeg-av1-vulkan-film-grain.patch
    ];

    nativeBuildInputs = with pkgs; [ nasm pkg-config ];
    buildInputs = with pkgs; [ dav1d libdrm opus vulkan-headers zlib ];
    enableParallelBuilding = true;
    configureFlags = [
      "--enable-shared"
      "--disable-static"
      "--build-suffix=-ladybird"
      "--disable-autodetect"
      "--disable-everything"
      "--disable-programs"
      "--disable-doc"
      "--disable-avdevice"
      "--disable-avfilter"
      "--disable-avformat"
      "--disable-network"
      "--disable-swscale"
      "--enable-libdav1d"
      "--enable-libdrm"
      "--enable-libopus"
      "--enable-vulkan"
      "--enable-zlib"
      "--enable-decoder=av1,vp8,vp9,libdav1d,theora,vorbis,opus,flac,mp3float,pcm_u8,pcm_s16le,pcm_s24le,pcm_s32le,pcm_f32le,pcm_alaw,pcm_mulaw,h264,hevc,aac"
      "--enable-parser=vp8,vp9,av1,mpegaudio"
      "--enable-encoder=libopus"
      "--enable-hwaccel=h264_vulkan,hevc_vulkan,av1_vulkan,vp9_vulkan"
    ];
    postInstall = ''
      mkdir -p "$out/lib/ffmpeg-9"
      ln -s ../libavcodec-ladybird.so.63 "$out/lib/ffmpeg-9/libavcodec.so.63"
    '';
  };
in
stdenv.mkDerivation {
  pname = "ladybird-bin";
  inherit version;

  src = fetchurl {
    url = "https://apt.ladybird.org/pool/main/l/ladybird/ladybird_${version}-1~ubuntu24.04_amd64.deb";
    hash = "sha512-e+4auQFCJ5zV/CN+wVhGDnfvJhcOvHPFrZdESdx5v+I5Y7QfzRkRnmP73RXcKSwg/l17yOn+H6a2mvAKWOHw8w==";
  };
  nativeBuildInputs = with pkgs; [ autoPatchelfHook dpkg makeWrapper patchelf ];
  buildInputs = with pkgs; [
    glib libdrm libglvnd libpulseaudio libx11 libxcb
    libxcb-cursor libxcb-image libxcb-keysyms libxcb-render-util
    libxcb-util libxcb-wm libxkbcommon stdenv.cc.cc.lib
    vulkan-loader wayland privateFFmpeg
  ];
  dontStrip = true;

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/opt" "$out/bin"
    cp -a opt/ladybird "$out/opt/"
    cp -a usr/share "$out/"
    bundle="$out/opt/ladybird"
    chmod -R u+w "$bundle"

    # Give bundled ICU unique sonames so it can coexist with system ICU.
    for name in libicudata libicui18n libicuuc; do
      patchelf --set-soname "$name-ladybird.so.78" "$bundle/lib/$name.so.78"
      mv "$bundle/lib/$name.so.78" "$bundle/lib/$name-ladybird.so.78"
    done
    while IFS= read -r -d "" elf; do
      needed=$(patchelf --print-needed "$elf" 2>/dev/null) || continue
      for name in libicudata libicui18n libicuuc; do
        if grep -Fxq "$name.so.78" <<< "$needed"; then
          patchelf --replace-needed "$name.so.78" "$name-ladybird.so.78" "$elf"
        fi
      done
    done < <(find "$bundle"/{bin,lib,libexec,Qt6/plugins} -type f -print0)

    # Resolve the browser's FFmpeg dependencies to the private build.
    rm "$bundle"/lib/lib{avcodec,avutil,swresample}-ladybird.so.*
    makeWrapper "$bundle/bin/Ladybird" "$out/bin/ladybird" \
      --unset LD_LIBRARY_PATH \
      --unset VK_DRIVER_FILES \
      --set QT_PLUGIN_PATH "$bundle/Qt6/plugins" \
      --set-default LADYBIRD_SYSTEM_FFMPEG_LIBAVCODEC \
        "${privateFFmpeg}/lib/ffmpeg-9/libavcodec.so.63"

    # The browser filters ANV_DEBUG out of the helper environment.
    for helper in SystemProbe VideoDecoderServer; do
      wrapProgram "$bundle/libexec/$helper" --set ANV_DEBUG video-decode
    done

    substituteInPlace \
      "$out/share/applications/org.ladybird.Ladybird.desktop" \
      "$out/share/dbus-1/services/org.ladybird.Ladybird.service" \
      --replace-fail /opt/ladybird/bin/Ladybird "$out/bin/ladybird"

    addAutoPatchelfSearchPath "$bundle/lib"
    runHook postInstall
  '';

  meta = {
    description = "Ladybird browser with Vulkan video decoding";
    homepage = "https://ladybird.org/";
    license = lib.licenses.bsd2;
    mainProgram = "ladybird";
    platforms = [ "x86_64-linux" ];
  };
}
