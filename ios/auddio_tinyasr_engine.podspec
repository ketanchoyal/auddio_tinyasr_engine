_props = {}
File.foreach(File.join(__dir__, '..', 'release.properties')) do |line|
  text = line.strip
  next if text.empty? || text.start_with?('#')
  key, value = text.split('=', 2)
  _props[key] = value
end
_tag = _props.fetch('RELEASE_TAG')
_repo = _props.fetch('RELEASE_REPO')
_sha = _props.fetch('SHA_IOS')
_version = _tag.sub(/^tinyasr-v/, '')

Pod::Spec.new do |s|
  s.name             = 'auddio_tinyasr_engine'
  s.version          = _version
  s.summary          = 'Prebuilt TinyASR engine (INT4 Zipformer) for Auddio.'
  s.description      = 'On-device chapter transcription with word-level timestamps via dart:ffi.'
  s.homepage         = 'https://github.com/ketanchoyal/auddio_tinyasr_engine'
  s.license          = { :type => 'Apache-2.0' }
  s.author           = { 'Auddio' => 'audiio.app' }
  s.source           = { :path => '.' }
  s.platform         = :ios, '16.4'
  s.dependency 'Flutter'
  s.frameworks = 'Foundation'

  s.prepare_command = <<-CMD
    RELEASE_TAG="#{_tag}"
    REPO="#{_repo}"
    ASSET="libauddio_tinyasr_ios.xcframework.zip"
    EXPECTED_SHA256="#{_sha}"

    mkdir -p Frameworks
    ZIP_FILE="Frameworks/libauddio_tinyasr_xcframework.zip"
    MARKER="Frameworks/.installed_sha"

    if [ -f "Frameworks/auddio_tinyasr.xcframework/Info.plist" ] && [ "$EXPECTED_SHA256" = "PENDING_RELEASE" ]; then
      echo "Using locally built Frameworks/auddio_tinyasr.xcframework"
      exit 0
    fi

    if [ "$EXPECTED_SHA256" = "PENDING_RELEASE" ]; then
      echo "ERROR: auddio_tinyasr_engine SHA_IOS is PENDING_RELEASE. Run native/scripts/build_ios.sh and copy auddio_tinyasr.xcframework to ios/Frameworks/ or run native/scripts/release.sh." >&2
      exit 1
    fi

    if [ -f "Frameworks/auddio_tinyasr.xcframework/Info.plist" ] && \
       [ -f "$MARKER" ] && \
       [ "$(cat "$MARKER" 2>/dev/null)" = "$EXPECTED_SHA256" ]; then
      exit 0
    fi

    rm -rf "Frameworks/auddio_tinyasr.xcframework" "$ZIP_FILE" "$MARKER"
    URL="https://github.com/${REPO}/releases/download/${RELEASE_TAG}/${ASSET}"
    echo "Downloading $ASSET from $URL..."
    curl -L -s -f -o "$ZIP_FILE" "$URL" || {
      gh release download "$RELEASE_TAG" --repo "$REPO" --pattern "$ASSET" --output "$ZIP_FILE" --clobber
    }
    ACTUAL_SHA256=$(shasum -a 256 "$ZIP_FILE" | awk '{ print $1 }')
    if [ "$ACTUAL_SHA256" != "$EXPECTED_SHA256" ]; then
      echo "ERROR: SHA-256 verification failed for $ZIP_FILE" >&2
      rm -f "$ZIP_FILE"
      exit 1
    fi
    unzip -o "$ZIP_FILE" -d Frameworks/
    rm -f "$ZIP_FILE"
    echo "$EXPECTED_SHA256" > "$MARKER"
  CMD

  s.vendored_frameworks = 'Frameworks/auddio_tinyasr.xcframework'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
