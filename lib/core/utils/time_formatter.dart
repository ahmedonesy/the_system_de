class TimeFormatter {
  TimeFormatter._();

  static String formatMs(int ms) {
    final safeMs = ms < 0 ? 0 : ms;
    final totalSeconds = safeMs ~/ 1000;
    final minutes = (totalSeconds ~/ 60) % 60;
    final hours = totalSeconds ~/ 3600;
    final seconds = totalSeconds % 60;
    final millis = safeMs % 1000;

    String two(int v) => v.toString().padLeft(2, '0');
    String three(int v) => v.toString().padLeft(3, '0');

    if (hours > 0) {
      return '${two(hours)}:${two(minutes)}:${two(seconds)}.${three(millis)}';
    }
    return '${two(minutes)}:${two(seconds)}.${three(millis)}';
  }

  static String formatCompactMs(int ms) {
    final safeMs = ms < 0 ? 0 : ms;
    final totalSeconds = safeMs ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds ~/ 60) % 60;
    final seconds = totalSeconds % 60;

    String two(int v) => v.toString().padLeft(2, '0');
    if (hours > 0) {
      return '${two(hours)}:${two(minutes)}:${two(seconds)}';
    }
    return '${two(minutes)}:${two(seconds)}';
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Parses SRT/VTT timestamp such as:
  /// `00:01:23,456` or `00:01:23.456` or `01:23.456`
  static int? parseTimestampMs(String raw) {
    final cleaned = raw.trim().replaceAll(',', '.');
    final parts = cleaned.split(':');
    if (parts.length < 2 || parts.length > 3) return null;

    int hours = 0;
    int minutes = 0;
    String secPart;

    if (parts.length == 3) {
      hours = int.tryParse(parts[0]) ?? 0;
      minutes = int.tryParse(parts[1]) ?? 0;
      secPart = parts[2];
    } else {
      minutes = int.tryParse(parts[0]) ?? 0;
      secPart = parts[1];
    }

    final secSplit = secPart.split('.');
    final seconds = int.tryParse(secSplit[0]) ?? 0;
    int millis = 0;
    if (secSplit.length > 1) {
      final frac = secSplit[1].padRight(3, '0').substring(0, 3);
      millis = int.tryParse(frac) ?? 0;
    }

    return ((hours * 3600) + (minutes * 60) + seconds) * 1000 + millis;
  }
}
