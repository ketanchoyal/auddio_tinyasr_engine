/// A single timed word emitted by `tinyasr_file_next`.
class TinyAsrWord {
  const TinyAsrWord({
    required this.text,
    required this.startMs,
    required this.endMs,
    this.join = false,
  });

  final String text;
  final int startMs;
  final int endMs;

  /// When true, this token attaches to the previous word without a leading space
  /// (e.g., paragraph/newline markers or scripts without inter-word spaces).
  final bool join;

  factory TinyAsrWord.fromJson(Map<String, dynamic> json) {
    final startSec = (json['start'] as num?)?.toDouble() ?? 0.0;
    final endSec = (json['end'] as num?)?.toDouble() ?? startSec;
    final startMs = (startSec * 1000).round();
    final endMs = (endSec * 1000).round();
    return TinyAsrWord(
      text: json['text'] as String? ?? '',
      startMs: startMs,
      endMs: endMs < startMs ? startMs : endMs,
      join: json['join'] as bool? ?? false,
    );
  }
}

/// Exception thrown when loading or running TinyASR native calls fails.
class TinyAsrException implements Exception {
  const TinyAsrException(this.message);
  final String message;

  @override
  String toString() => 'TinyAsrException: $message';
}
