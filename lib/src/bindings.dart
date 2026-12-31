import 'dart:ffi';
import 'dart:io';

typedef TinyAsrVersionC = Uint32 Function();
typedef TinyAsrVersionDart = int Function();

typedef TinyAsrLoadFileC = Pointer<Void> Function(
  Pointer<Char> asrPath,
  Pointer<Char> vadPath,
  Pointer<Char> err,
  Size errLen,
);
typedef TinyAsrLoadFileDart = Pointer<Void> Function(
  Pointer<Char> asrPath,
  Pointer<Char> vadPath,
  Pointer<Char> err,
  int errLen,
);

typedef TinyAsrSetParaFileC = Int32 Function(
  Pointer<Void> models,
  Pointer<Char> paraPath,
  Pointer<Char> err,
  Size errLen,
);
typedef TinyAsrSetParaFileDart = int Function(
  Pointer<Void> models,
  Pointer<Char> paraPath,
  Pointer<Char> err,
  int errLen,
);

typedef TinyAsrFreeC = Void Function(Pointer<Void> models);
typedef TinyAsrFreeDart = void Function(Pointer<Void> models);

typedef TinyAsrLangCountC = Uint32 Function(Pointer<Void> models);
typedef TinyAsrLangCountDart = int Function(Pointer<Void> models);

typedef TinyAsrLangC = Pointer<Char> Function(
  Pointer<Void> models,
  Uint32 index,
);
typedef TinyAsrLangDart = Pointer<Char> Function(
  Pointer<Void> models,
  int index,
);

typedef TinyAsrSetThreadsC = Void Function(
  Pointer<Void> models,
  Uint32 threads,
);
typedef TinyAsrSetThreadsDart = void Function(
  Pointer<Void> models,
  int threads,
);

typedef TinyAsrFileNewC = Pointer<Void> Function(
  Pointer<Void> models,
  Pointer<Char> lang,
  Uint32 beam,
  Pointer<Char> err,
  Size errLen,
);
typedef TinyAsrFileNewDart = Pointer<Void> Function(
  Pointer<Void> models,
  Pointer<Char> lang,
  int beam,
  Pointer<Char> err,
  int errLen,
);

typedef TinyAsrFileSetContextC = Void Function(
  Pointer<Void> file,
  Pointer<Char> title,
  Pointer<Char> description,
  Pointer<Char> caption,
  Float score,
);
typedef TinyAsrFileSetContextDart = void Function(
  Pointer<Void> file,
  Pointer<Char> title,
  Pointer<Char> description,
  Pointer<Char> caption,
  double score,
);

typedef TinyAsrFilePushC = Void Function(
  Pointer<Void> file,
  Pointer<Float> pcm,
  Size n,
);
typedef TinyAsrFilePushDart = void Function(
  Pointer<Void> file,
  Pointer<Float> pcm,
  int n,
);

typedef TinyAsrFileFinishC = Void Function(Pointer<Void> file);
typedef TinyAsrFileFinishDart = void Function(Pointer<Void> file);

typedef TinyAsrFileNextC = Pointer<Char> Function(Pointer<Void> file);
typedef TinyAsrFileNextDart = Pointer<Char> Function(Pointer<Void> file);

typedef TinyAsrFileFloatC = Float Function(Pointer<Void> file);
typedef TinyAsrFileFloatDart = double Function(Pointer<Void> file);

typedef TinyAsrFileFreeC = Void Function(Pointer<Void> file);
typedef TinyAsrFileFreeDart = void Function(Pointer<Void> file);

typedef AtaConfigurePlatformThreadsC = Uint32 Function(
  Pointer<Void> models,
  Int32 maxThreads,
);
typedef AtaConfigurePlatformThreadsDart = int Function(
  Pointer<Void> models,
  int maxThreads,
);

typedef AtaPerfCoreCountC = Uint32 Function();
typedef AtaPerfCoreCountDart = int Function();

/// Raw `dart:ffi` bindings to `libauddio_tinyasr` (re-exporting `tinyasr_*`
/// plus platform threading helpers `ata_*`).
class TinyAsrBindings {
  TinyAsrBindings(DynamicLibrary lib)
      : version = lib.lookupFunction<TinyAsrVersionC, TinyAsrVersionDart>(
          'tinyasr_version',
        ),
        loadFile = lib.lookupFunction<TinyAsrLoadFileC, TinyAsrLoadFileDart>(
          'tinyasr_load_file',
        ),
        setParaFile =
            lib.lookupFunction<TinyAsrSetParaFileC, TinyAsrSetParaFileDart>(
          'tinyasr_set_para_file',
        ),
        freePtr = lib.lookup<NativeFunction<TinyAsrFreeC>>('tinyasr_free'),
        free = lib.lookupFunction<TinyAsrFreeC, TinyAsrFreeDart>(
          'tinyasr_free',
        ),
        langCount = lib.lookupFunction<TinyAsrLangCountC, TinyAsrLangCountDart>(
          'tinyasr_lang_count',
        ),
        lang = lib.lookupFunction<TinyAsrLangC, TinyAsrLangDart>(
          'tinyasr_lang',
        ),
        setThreads =
            lib.lookupFunction<TinyAsrSetThreadsC, TinyAsrSetThreadsDart>(
          'tinyasr_set_threads',
        ),
        fileNew = lib.lookupFunction<TinyAsrFileNewC, TinyAsrFileNewDart>(
          'tinyasr_file_new',
        ),
        fileSetContext = lib
            .lookupFunction<TinyAsrFileSetContextC, TinyAsrFileSetContextDart>(
          'tinyasr_file_set_context',
        ),
        filePush = lib.lookupFunction<TinyAsrFilePushC, TinyAsrFilePushDart>(
          'tinyasr_file_push',
        ),
        fileFinish =
            lib.lookupFunction<TinyAsrFileFinishC, TinyAsrFileFinishDart>(
          'tinyasr_file_finish',
        ),
        fileNext = lib.lookupFunction<TinyAsrFileNextC, TinyAsrFileNextDart>(
          'tinyasr_file_next',
        ),
        fileProgress =
            lib.lookupFunction<TinyAsrFileFloatC, TinyAsrFileFloatDart>(
          'tinyasr_file_progress',
        ),
        filePosition =
            lib.lookupFunction<TinyAsrFileFloatC, TinyAsrFileFloatDart>(
          'tinyasr_file_position',
        ),
        fileFreePtr =
            lib.lookup<NativeFunction<TinyAsrFileFreeC>>('tinyasr_file_free'),
        fileFree = lib.lookupFunction<TinyAsrFileFreeC, TinyAsrFileFreeDart>(
          'tinyasr_file_free',
        ),
        configurePlatformThreads =
            lib.providesSymbol('ata_configure_platform_threads')
                ? lib.lookupFunction<AtaConfigurePlatformThreadsC,
                    AtaConfigurePlatformThreadsDart>(
                    'ata_configure_platform_threads',
                  )
                : null,
        perfCoreCount = lib.providesSymbol('ata_perf_core_count')
            ? lib.lookupFunction<AtaPerfCoreCountC, AtaPerfCoreCountDart>(
                'ata_perf_core_count',
              )
            : null;

  final TinyAsrVersionDart version;
  final TinyAsrLoadFileDart loadFile;
  final TinyAsrSetParaFileDart setParaFile;
  final Pointer<NativeFunction<TinyAsrFreeC>> freePtr;
  final TinyAsrFreeDart free;
  final TinyAsrLangCountDart langCount;
  final TinyAsrLangDart lang;
  final TinyAsrSetThreadsDart setThreads;
  final TinyAsrFileNewDart fileNew;
  final TinyAsrFileSetContextDart fileSetContext;
  final TinyAsrFilePushDart filePush;
  final TinyAsrFileFinishDart fileFinish;
  final TinyAsrFileNextDart fileNext;
  final TinyAsrFileFloatDart fileProgress;
  final TinyAsrFileFloatDart filePosition;
  final Pointer<NativeFunction<TinyAsrFileFreeC>> fileFreePtr;
  final TinyAsrFileFreeDart fileFree;
  final AtaConfigurePlatformThreadsDart? configurePlatformThreads;
  final AtaPerfCoreCountDart? perfCoreCount;
}

DynamicLibrary openTinyAsrLibrary() {
  if (Platform.isIOS || Platform.isMacOS) {
    return DynamicLibrary.open('auddio_tinyasr.framework/auddio_tinyasr');
  }
  if (Platform.isAndroid) {
    return DynamicLibrary.open('libauddio_tinyasr.so');
  }
  if (Platform.isLinux) {
    return DynamicLibrary.open('libauddio_tinyasr.so');
  }
  throw UnsupportedError(
    'auddio_tinyasr_engine: unsupported platform ${Platform.operatingSystem}',
  );
}
