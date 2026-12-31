import 'dart:convert';
import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'bindings.dart';
import 'tinyasr_result.dart';

const int _errBufSize = 512;

/// High-level Dart wrapper around `tinyasr_models`.
///
/// Always construct and use on a single worker isolate; `tinyasr` handles are
/// not thread-safe per object.
class AuddioTinyAsrEngine implements Finalizable {
  AuddioTinyAsrEngine._(
    this._bindings,
    this._models, {
    required this.configuredThreads,
  }) {
    _finalizer = NativeFinalizer(_bindings.freePtr.cast());
    _finalizer.attach(this, _models, detach: this);
  }

  final TinyAsrBindings _bindings;
  late final NativeFinalizer _finalizer;
  Pointer<Void> _models;
  bool _disposed = false;

  /// Number of threads configured on the underlying `tinyasr_models` handle.
  final int configuredThreads;

  /// Opens `tinyasr` models directly from uncompressed disk files:
  /// - [tzfPath]: uncompressed `.tzf` model file
  /// - [vadPath]: uncompressed `silero_vad.onnx` (v5 or v6)
  /// - [paraPath]: optional uncompressed `tinypar.tpar` paragraphing model
  /// - [maxThreads]: upper bound on worker threads (0 = all detected big/P-cores)
  static AuddioTinyAsrEngine load({
    required String tzfPath,
    required String vadPath,
    String? paraPath,
    int maxThreads = 0,
    DynamicLibrary? library,
  }) {
    final bindings = TinyAsrBindings(library ?? openTinyAsrLibrary());
    return using((arena) {
      final errBuf = arena<Char>(_errBufSize);
      final asrPtr = tzfPath.toNativeUtf8(allocator: arena).cast<Char>();
      final vadPtr = vadPath.toNativeUtf8(allocator: arena).cast<Char>();

      final models = bindings.loadFile(asrPtr, vadPtr, errBuf, _errBufSize);
      if (models == nullptr) {
        final reason = _readErr(errBuf);
        throw TinyAsrException(
          reason.isEmpty ? 'tinyasr_load_file failed' : reason,
        );
      }

      if (paraPath != null && paraPath.isNotEmpty) {
        final paraPtr = paraPath.toNativeUtf8(allocator: arena).cast<Char>();
        final ok = bindings.setParaFile(models, paraPtr, errBuf, _errBufSize);
        if (ok == 0) {
          // Non-fatal: paragraph formatting is optional; keep recognizer usable.
          // Callers can inspect via logs if desired.
        }
      }

      int threads = 1;
      final configureFn = bindings.configurePlatformThreads;
      if (configureFn != null) {
        threads = configureFn(models, maxThreads);
      } else if (maxThreads > 1) {
        bindings.setThreads(models, maxThreads);
        threads = maxThreads;
      }

      return AuddioTinyAsrEngine._(
        bindings,
        models,
        configuredThreads: threads,
      );
    });
  }

  /// Returns the underlying `tinyasr` library ABI version.
  int get version => _bindings.version();

  /// Lists language codes supported by the loaded `.tzf` model.
  List<String> get supportedLanguages {
    _ensureOpen();
    final count = _bindings.langCount(_models);
    final result = <String>[];
    for (var i = 0; i < count; i++) {
      final ptr = _bindings.lang(_models, i);
      if (ptr != nullptr) {
        result.add(ptr.cast<Utf8>().toDartString());
      }
    }
    return result;
  }

  /// Creates a chunked full-context file transcription handle.
  ///
  /// [language] must be a single language code supported by the loaded model
  /// (e.g. `"en"`). [beam] defaults to `0` (library default `4`); pass `1` for
  /// fastest greedy decoding.
  TinyAsrFile openFile({
    required String language,
    int beam = 0,
  }) {
    _ensureOpen();
    return using((arena) {
      final errBuf = arena<Char>(_errBufSize);
      final langPtr = language.toNativeUtf8(allocator: arena).cast<Char>();
      final handle = _bindings.fileNew(
        _models,
        langPtr,
        beam,
        errBuf,
        _errBufSize,
      );
      if (handle == nullptr) {
        final reason = _readErr(errBuf);
        throw TinyAsrException(
          reason.isEmpty ? 'tinyasr_file_new failed for "$language"' : reason,
        );
      }
      return TinyAsrFile._(_bindings, handle);
    });
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _finalizer.detach(this);
    if (_models != nullptr) {
      _bindings.free(_models);
      _models = nullptr;
    }
  }

  void _ensureOpen() {
    if (_disposed || _models == nullptr) {
      throw const TinyAsrException('Engine has been disposed');
    }
  }
}

/// Chunked full-context file transcription stream (`tinyasr_file`).
class TinyAsrFile implements Finalizable {
  TinyAsrFile._(this._bindings, this._handle) {
    _finalizer = NativeFinalizer(_bindings.fileFreePtr.cast());
    _finalizer.attach(this, _handle, detach: this);
  }

  final TinyAsrBindings _bindings;
  late final NativeFinalizer _finalizer;
  Pointer<Void> _handle;
  bool _disposed = false;

  /// Applies optional context biasing (e.g., book title, author, chapter name).
  void setContext({
    String? title,
    String? description,
    String? caption,
    double score = 0.0,
  }) {
    _ensureOpen();
    using((arena) {
      final titlePtr = (title != null && title.isNotEmpty)
          ? title.toNativeUtf8(allocator: arena).cast<Char>()
          : nullptr;
      final descPtr = (description != null && description.isNotEmpty)
          ? description.toNativeUtf8(allocator: arena).cast<Char>()
          : nullptr;
      final captionPtr = (caption != null && caption.isNotEmpty)
          ? caption.toNativeUtf8(allocator: arena).cast<Char>()
          : nullptr;
      _bindings.fileSetContext(_handle, titlePtr, descPtr, captionPtr, score);
    });
  }

  /// Pushes 16 kHz mono float32 PCM samples (`[-1.0, 1.0]`).
  void push(Float32List samples) {
    _ensureOpen();
    if (samples.isEmpty) return;
    final ptr = malloc<Float>(samples.length);
    try {
      ptr.asTypedList(samples.length).setAll(0, samples);
      _bindings.filePush(_handle, ptr, samples.length);
    } finally {
      malloc.free(ptr);
    }
  }

  /// Signals end-of-audio so remaining buffered pieces flush from [drain].
  void finish() {
    _ensureOpen();
    _bindings.fileFinish(_handle);
  }

  /// Drains all currently ready words from `tinyasr_file_next()`.
  ///
  /// Each call immediately copies and parses the returned JSON string before
  /// calling `tinyasr_file_next()` again (native pointers are invalidated by
  /// the next call).
  List<TinyAsrWord> drain() {
    _ensureOpen();
    final words = <TinyAsrWord>[];
    while (true) {
      final jsonPtr = _bindings.fileNext(_handle);
      if (jsonPtr == nullptr) break;
      final raw = jsonPtr.cast<Utf8>().toDartString();
      if (raw.isEmpty) continue;
      final parsed = parseTinyAsrWordsJson(raw);
      if (parsed.isNotEmpty) {
        words.addAll(parsed);
      }
    }
    return words;
  }

  /// Progress in `[0.0, 1.0]` of audio pushed so far.
  double get progress {
    _ensureOpen();
    final p = _bindings.fileProgress(_handle);
    return p < 0 ? 0.0 : p.clamp(0.0, 1.0);
  }

  /// Decoded position in seconds.
  double get positionSeconds {
    _ensureOpen();
    final pos = _bindings.filePosition(_handle);
    return pos < 0 ? 0.0 : pos;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _finalizer.detach(this);
    if (_handle != nullptr) {
      _bindings.fileFree(_handle);
      _handle = nullptr;
    }
  }

  void _ensureOpen() {
    if (_disposed || _handle == nullptr) {
      throw const TinyAsrException('TinyAsrFile has been disposed');
    }
  }
}

/// Parses a JSON array emitted by `tinyasr_file_next()`.
List<TinyAsrWord> parseTinyAsrWordsJson(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! List) return const [];
  final result = <TinyAsrWord>[];
  for (final item in decoded) {
    if (item is Map<String, dynamic>) {
      result.add(TinyAsrWord.fromJson(item));
    } else if (item is Map) {
      result.add(TinyAsrWord.fromJson(Map<String, dynamic>.from(item)));
    }
  }
  return result;
}

String _readErr(Pointer<Char> buf) {
  if (buf == nullptr) return '';
  final bytes = <int>[];
  for (var i = 0; i < _errBufSize; i++) {
    final b = buf[i];
    if (b == 0) break;
    bytes.add(b & 0xFF);
  }
  return utf8.decode(bytes, allowMalformed: true).trim();
}
