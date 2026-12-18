import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

typedef VocabList = List<VocabItem>;
typedef MediaList = List<MediaSourceItem>;
typedef ShadowList = List<ShadowSentenceItem>;
typedef JsonMap = Map<String, dynamic>;

// Duolingo Dark + Solo Leveling Palette
const Color kBg = Color(0xFF131F24);
const Color kCard = Color(0xFF1B2B34);
const Color kBorder = Color(0xFF2B3E47);
const Color kGreen = Color(0xFF58CC02);
const Color kGreenDark = Color(0xFF46A302);
const Color kBlue = Color(0xFF1CB0F6);
const Color kBlueDark = Color(0xFF1899D6);
const Color kGold = Color(0xFFFFC800);
const Color kGoldDark = Color(0xFFE5A900);
const Color kPurple = Color(0xFFCE82FF);
const Color kPurpleDark = Color(0xFFA855F7);
const Color kRed = Color(0xFFFF4B4B);
const Color kRedDark = Color(0xFFD93838);
const Color kPink = Color(0xFFFF6B8B);

const List<String> kWordTypes = [
  'Nomen',
  'Trennbares Verb',
  'Verb',
  'Adjektiv',
  'Adverb',
  'Redewendung',
  'Ausdruck',
];

void main() {
  runApp(const TheSystemApp());
}

class TheSystemApp extends StatelessWidget {
  const TheSystemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'THE SYSTEM DE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(
          primary: kBlue,
          secondary: kGreen,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: kCard,
          selectedColor: kBlue,
          showCheckmark: false,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: kBorder, width: 1.5),
          ),
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: Colors.white,
          ),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: MainShell(),
      ),
    );
  }
}

class DuoButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final Color shadowColor;
  final Color textColor;
  final VoidCallback? onPressed;
  final double verticalPadding;
  final double fontSize;

  const DuoButton({
    super.key,
    required this.label,
    this.icon,
    required this.color,
    required this.shadowColor,
    this.textColor = Colors.white,
    this.onPressed,
    this.verticalPadding = 12,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final bg = disabled ? const Color(0xFF263842) : color;
    final sh = disabled ? const Color(0xFF1A2830) : shadowColor;
    final fg = disabled ? Colors.white38 : textColor;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: verticalPadding,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            bottom: BorderSide(color: sh, width: 4),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: fontSize + 4, color: fg),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.bold,
                  fontSize: fontSize,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HunterAvatarWidget extends StatefulWidget {
  final int xp;
  const HunterAvatarWidget({super.key, required this.xp});

  @override
  State<HunterAvatarWidget> createState() => _HunterAvatarWidgetState();
}

class _HunterAvatarWidgetState extends State<HunterAvatarWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  int _tierForXp(int xp) {
    if (xp >= 2000) return 5;
    if (xp >= 1200) return 4;
    if (xp >= 700) return 3;
    if (xp >= 350) return 2;
    if (xp >= 120) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final tier = _tierForXp(widget.xp);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => CustomPaint(
        size: const Size(68, 68),
        painter: _HunterPainter(tier: tier, pulse: _ctrl.value),
      ),
    );
  }
}

class _HunterPainter extends CustomPainter {
  final int tier;
  final double pulse;

  _HunterPainter({required this.tier, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    if (tier >= 1) {
      final auraColor = tier >= 4
          ? kPurple
          : (tier >= 3 ? kBlue : const Color(0xFF38BDF8));
      final auraRadius = 24 + (tier * 1.8) + (pulse * 4);
      final auraPaint = Paint()
        ..color = auraColor.withAlpha((55 + (pulse * 55)).round())
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(cx, cy), auraRadius, auraPaint);
    }

    if (tier >= 4) {
      final cloakPath = Path()
        ..moveTo(cx - 20, cy + 28)
        ..quadraticBezierTo(cx - 26, cy + 4, cx - 12, cy - 6)
        ..lineTo(cx + 12, cy - 6)
        ..quadraticBezierTo(cx + 26, cy + 4, cx + 20, cy + 28)
        ..close();
      canvas.drawPath(cloakPath, Paint()..color = const Color(0xFF2E1065));
      canvas.drawPath(
        cloakPath,
        Paint()
          ..color = tier == 5 ? kGold : kPurple
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    final bodyColor = tier >= 4
        ? const Color(0xFF1E1B4B)
        : (tier >= 2 ? const Color(0xFF1E3A5F) : const Color(0xFF334155));
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy + 16), width: 28, height: 22),
      const Radius.circular(8),
    );
    canvas.drawRRect(bodyRect, Paint()..color = bodyColor);

    if (tier >= 2) {
      final plateColor = tier >= 5 ? kGold : (tier >= 3 ? kBlue : Colors.white70);
      canvas.drawCircle(Offset(cx - 14, cy + 8), 5.5, Paint()..color = plateColor);
      canvas.drawCircle(Offset(cx + 14, cy + 8), 5.5, Paint()..color = plateColor);
    }

    canvas.drawCircle(
      Offset(cx, cy - 6),
      13,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawCircle(
      Offset(cx, cy - 6),
      13,
      Paint()
        ..color = tier >= 4 ? kPurple : (tier >= 2 ? kBlue : Colors.white38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final eyeColor = tier >= 4 ? kPurple : (tier >= 2 ? kBlue : Colors.white70);
    final eyePaint = Paint()..color = eyeColor;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - 4.5, cy - 6), width: 4.5, height: 2.8),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + 4.5, cy - 6), width: 4.5, height: 2.8),
      eyePaint,
    );

    if (tier == 5) {
      final crown = Path()
        ..moveTo(cx - 9, cy - 18)
        ..lineTo(cx - 5, cy - 26)
        ..lineTo(cx, cy - 20)
        ..lineTo(cx + 5, cy - 26)
        ..lineTo(cx + 9, cy - 18)
        ..close();
      canvas.drawPath(crown, Paint()..color = kGold);
    }
  }

  @override
  bool shouldRepaint(covariant _HunterPainter old) =>
      old.tier != tier || old.pulse != pulse;
}

class SystemBotWidget extends StatefulWidget {
  final String mood;
  final double size;

  const SystemBotWidget({
    super.key,
    this.mood = 'idle',
    this.size = 48,
  });

  @override
  State<SystemBotWidget> createState() => _SystemBotWidgetState();
}

class _SystemBotWidgetState extends State<SystemBotWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final dy = (widget.mood == 'happy' ? -6.0 : -3.5) * _ctrl.value;
        return Transform.translate(
          offset: Offset(0, dy),
          child: CustomPaint(
            size: Size(widget.size, widget.size),
            painter: _BotPainter(mood: widget.mood, step: _ctrl.value),
          ),
        );
      },
    );
  }
}

class _BotPainter extends CustomPainter {
  final String mood;
  final double step;

  _BotPainter({required this.mood, required this.step});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final accent = mood == 'happy'
        ? kGreen
        : (mood == 'oops' ? kGold : kBlue);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 3),
        width: size.width * (0.48 - step * 0.08),
        height: 5,
      ),
      Paint()..color = Colors.black45,
    );

    canvas.drawLine(
      Offset(cx, cy - 14),
      Offset(cx, cy - 21),
      Paint()
        ..color = accent
        ..strokeWidth = 2,
    );
    canvas.drawCircle(Offset(cx, cy - 22), 3, Paint()..color = accent);

    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy - 2), width: 32, height: 24),
      const Radius.circular(9),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF223642));
    canvas.drawRRect(
      body,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final visor = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy - 2), width: 24, height: 13),
      const Radius.circular(5),
    );
    canvas.drawRRect(visor, Paint()..color = const Color(0xFF0B1318));

    final eyePaint = Paint()..color = accent;
    if (mood == 'happy') {
      final p = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx - 5, cy - 1), width: 6, height: 5),
        pi,
        pi,
        false,
        p,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx + 5, cy - 1), width: 6, height: 5),
        pi,
        pi,
        false,
        p,
      );
    } else {
      canvas.drawCircle(Offset(cx - 5, cy - 2), 2.6, eyePaint);
      canvas.drawCircle(Offset(cx + 5, cy - 2), 2.6, eyePaint);
    }

    final legOffset = (step - 0.5) * 4.5;
    final legPaint = Paint()
      ..color = accent
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - 6, cy + 10),
      Offset(cx - 6 - legOffset, cy + 17),
      legPaint,
    );
    canvas.drawLine(
      Offset(cx + 6, cy + 10),
      Offset(cx + 6 + legOffset, cy + 17),
      legPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BotPainter old) =>
      old.mood != mood || old.step != step;
}

class TimedCue {
  final int index;
  int startMs;
  int endMs;
  final String text;

  TimedCue({
    required this.index,
    required this.startMs,
    required this.endMs,
    required this.text,
  });

  bool get hasTiming => endMs > startMs;
}

class VocabItem {
  String id;
  String lemma;
  String displayForm;
  String type;
  String domain; // general | medical
  String medicalLay;
  String level;
  String translationAr;
  String exampleDe;
  String exampleAr;
  String mediaId;
  String audioPath;
  int audioStartMs;
  int audioEndMs;
  int occurrences;
  int reps;
  int intervalDays;
  int nextReviewMs;

  VocabItem({
    required this.id,
    required this.lemma,
    required this.displayForm,
    required this.type,
    this.domain = 'general',
    this.medicalLay = '',
    this.level = 'B1',
    this.translationAr = '',
    this.exampleDe = '',
    this.exampleAr = '',
    this.mediaId = '',
    this.audioPath = '',
    this.audioStartMs = 0,
    this.audioEndMs = 0,
    this.occurrences = 1,
    this.reps = 0,
    this.intervalDays = 0,
    this.nextReviewMs = 0,
  });

  bool get isDue =>
      nextReviewMs == 0 ||
      nextReviewMs <= DateTime.now().millisecondsSinceEpoch;

  bool get isMastered => reps >= 3 && intervalDays >= 6;

  bool get hasAudio => audioPath.isNotEmpty && audioEndMs > audioStartMs;

  String? get article {
    final trimmed = displayForm.trim();
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('der ')) return 'der';
    if (lower.startsWith('die ')) return 'die';
    if (lower.startsWith('das ')) return 'das';
    return null;
  }

  String get nounWithoutArticle {
    final a = article;
    if (a == null) return displayForm.trim();
    return displayForm.trim().substring(a.length + 1).trim();
  }

  JsonMap toJson() => {
        'id': id,
        'lemma': lemma,
        'display_form': displayForm,
        'type': type,
        'domain': domain,
        'medical_lay': medicalLay,
        'level': level,
        'translation_ar': translationAr,
        'example_de': exampleDe,
        'example_ar': exampleAr,
        'media_id': mediaId,
        'audio_path': audioPath,
        'audio_start_ms': audioStartMs,
        'audio_end_ms': audioEndMs,
        'occurrences': occurrences,
        'reps': reps,
        'interval_days': intervalDays,
        'next_review_ms': nextReviewMs,
      };

  factory VocabItem.fromJson(JsonMap j) => VocabItem(
        id: j['id']?.toString() ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        lemma: (j['lemma'] ?? j['display_form'] ?? '')
            .toString()
            .toLowerCase()
            .trim(),
        displayForm: (j['display_form'] ?? j['lemma'] ?? '').toString().trim(),
        type: (j['type'] ?? 'Nomen').toString(),
        domain: (j['domain'] ?? 'general').toString(),
        medicalLay: (j['medical_lay'] ?? '').toString(),
        level: (j['level'] ?? 'B1').toString().toUpperCase(),
        translationAr: (j['translation_ar'] ?? '').toString(),
        exampleDe: (j['example_de'] ?? '').toString(),
        exampleAr: (j['example_ar'] ?? '').toString(),
        mediaId: (j['media_id'] ?? '').toString(),
        audioPath: (j['audio_path'] ?? '').toString(),
        audioStartMs: int.tryParse('${j['audio_start_ms'] ?? 0}') ?? 0,
        audioEndMs: int.tryParse('${j['audio_end_ms'] ?? 0}') ?? 0,
        occurrences: int.tryParse('${j['occurrences'] ?? 1}') ?? 1,
        reps: int.tryParse('${j['reps'] ?? 0}') ?? 0,
        intervalDays: int.tryParse('${j['interval_days'] ?? 0}') ?? 0,
        nextReviewMs: int.tryParse('${j['next_review_ms'] ?? 0}') ?? 0,
      );
}

class MediaSourceItem {
  String id;
  String title;
  String url;
  String srtText;
  String audioPath;
  int createdAtMs;

  MediaSourceItem({
    required this.id,
    required this.title,
    required this.url,
    required this.srtText,
    this.audioPath = '',
    required this.createdAtMs,
  });

  bool get hasAudioFile =>
      audioPath.isNotEmpty && File(audioPath).existsSync();

  JsonMap toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'srt_text': srtText,
        'audio_path': audioPath,
        'created_at_ms': createdAtMs,
      };

  factory MediaSourceItem.fromJson(JsonMap j) => MediaSourceItem(
        id: j['id']?.toString() ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: (j['title'] ?? 'مقطع ألماني').toString(),
        url: (j['url'] ?? '').toString(),
        srtText: (j['srt_text'] ?? '').toString(),
        audioPath: (j['audio_path'] ?? '').toString(),
        createdAtMs: int.tryParse('${j['created_at_ms'] ?? 0}') ?? 0,
      );
}

class ShadowSentenceItem {
  String id;
  String textDe;
  String textAr;
  String mediaId;
  String mediaTitle;
  String audioPath;
  int startMs;
  int endMs;
  int reps;
  int nextReviewMs;
  int createdAtMs;

  ShadowSentenceItem({
    required this.id,
    required this.textDe,
    this.textAr = '',
    this.mediaId = '',
    this.mediaTitle = '',
    this.audioPath = '',
    this.startMs = 0,
    this.endMs = 0,
    this.reps = 0,
    this.nextReviewMs = 0,
    required this.createdAtMs,
  });

  bool get hasAudio => audioPath.isNotEmpty && endMs > startMs;

  bool get isDue =>
      nextReviewMs == 0 ||
      nextReviewMs <= DateTime.now().millisecondsSinceEpoch;

  JsonMap toJson() => {
        'id': id,
        'text_de': textDe,
        'text_ar': textAr,
        'media_id': mediaId,
        'media_title': mediaTitle,
        'audio_path': audioPath,
        'start_ms': startMs,
        'end_ms': endMs,
        'reps': reps,
        'next_review_ms': nextReviewMs,
        'created_at_ms': createdAtMs,
      };

  factory ShadowSentenceItem.fromJson(JsonMap j) => ShadowSentenceItem(
        id: j['id']?.toString() ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        textDe: (j['text_de'] ?? j['sentence_de'] ?? '').toString().trim(),
        textAr: (j['text_ar'] ?? j['sentence_ar'] ?? '').toString().trim(),
        mediaId: (j['media_id'] ?? '').toString(),
        mediaTitle: (j['media_title'] ?? '').toString(),
        audioPath: (j['audio_path'] ?? '').toString(),
        startMs:
            int.tryParse('${j['start_ms'] ?? j['audio_start_ms'] ?? 0}') ?? 0,
        endMs: int.tryParse('${j['end_ms'] ?? j['audio_end_ms'] ?? 0}') ?? 0,
        reps: int.tryParse('${j['reps'] ?? 0}') ?? 0,
        nextReviewMs: int.tryParse('${j['next_review_ms'] ?? 0}') ?? 0,
        createdAtMs: int.tryParse('${j['created_at_ms'] ?? 0}') ??
            DateTime.now().millisecondsSinceEpoch,
      );
}

class LocalStore {
  static File? _cachedFile;
  static File? _cachedMetaFile;
  static File? _cachedMediaFile;
  static File? _cachedShadowFile;
  static const String _fileName = 'the_system_vocab_v1.json';
  static const String _metaFileName = 'the_system_meta_v1.json';
  static const String _mediaFileName = 'the_system_media_v1.json';
  static const String _shadowFileName = 'the_system_shadow_v1.json';

  static Future<String?> getWritableDir() async {
    final existing = _cachedFile;
    if (existing != null) return existing.parent.path;

    final List<String> candidates = [];

    if (Platform.isAndroid) {
      String pkg = '';
      try {
        final bytes = await File('/proc/self/cmdline').readAsBytes();
        final candidatePkg =
            String.fromCharCodes(bytes.takeWhile((b) => b != 0)).trim();
        if (RegExp(r'^[a-zA-Z0-9._]+$').hasMatch(candidatePkg)) {
          pkg = candidatePkg;
        }
      } catch (_) {}

      if (pkg.isNotEmpty) {
        candidates.add('/data/user/0/$pkg/files');
        candidates.add('/data/data/$pkg/files');
        candidates.add('/data/user/0/$pkg/app_flutter');
      }
      candidates.add('/data/user/0/com.ahmedonesy.the_system_v9/files');
      candidates.add('/data/data/com.ahmedonesy.the_system_v9/files');
    }

    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      candidates.add('$home/app_flutter');
      candidates.add(home);
    }

    try {
      final parent = Directory.systemTemp.parent.path;
      candidates.add('$parent/app_flutter');
      candidates.add(Directory.systemTemp.path);
    } catch (_) {}

    for (final dirPath in candidates) {
      try {
        final dir = Directory(dirPath);
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        final probe = File('$dirPath/.probe');
        await probe.writeAsString('ok', flush: true);
        await probe.delete();
        _cachedFile = File('$dirPath/$_fileName');
        _cachedMetaFile = File('$dirPath/$_metaFileName');
        _cachedMediaFile = File('$dirPath/$_mediaFileName');
        _cachedShadowFile = File('$dirPath/$_shadowFileName');
        return dirPath;
      } catch (_) {}
    }
    return null;
  }

  static Future<Directory?> getAudioDir() async {
    final base = await getWritableDir();
    if (base == null) return null;
    final dir = Directory('$base/audio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<VocabList> load() async {
    try {
      await getWritableDir();
      final file = _cachedFile;
      if (file == null || !await file.exists()) return [];
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType()
          .map((e) => VocabItem.fromJson(JsonMap.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> save(VocabList items) async {
    try {
      await getWritableDir();
      final file = _cachedFile;
      if (file == null) return false;
      final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
      await file.writeAsString(encoded, flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<JsonMap> loadMeta() async {
    try {
      await getWritableDir();
      final f = _cachedMetaFile;
      if (f == null || !await f.exists()) return {};
      final raw = jsonDecode(await f.readAsString());
      if (raw is Map) return JsonMap.from(raw);
      return {};
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveMeta(JsonMap meta) async {
    try {
      await getWritableDir();
      final f = _cachedMetaFile;
      if (f == null) return;
      await f.writeAsString(jsonEncode(meta), flush: true);
    } catch (_) {}
  }

  static Future<MediaList> loadMedia() async {
    try {
      await getWritableDir();
      final f = _cachedMediaFile;
      if (f == null || !await f.exists()) return [];
      final decoded = jsonDecode(await f.readAsString());
      if (decoded is! List) return [];
      return decoded
          .whereType()
          .map((e) => MediaSourceItem.fromJson(JsonMap.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveMedia(MediaList list) async {
    try {
      await getWritableDir();
      final f = _cachedMediaFile;
      if (f == null) return;
      await f.writeAsString(
        jsonEncode(list.map((e) => e.toJson()).toList()),
        flush: true,
      );
    } catch (_) {}
  }

  static Future<ShadowList> loadShadows() async {
    try {
      await getWritableDir();
      final f = _cachedShadowFile;
      if (f == null || !await f.exists()) return [];
      final decoded = jsonDecode(await f.readAsString());
      if (decoded is! List) return [];
      return decoded
          .whereType()
          .map((e) => ShadowSentenceItem.fromJson(JsonMap.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveShadows(ShadowList list) async {
    try {
      await getWritableDir();
      final f = _cachedShadowFile;
      if (f == null) return;
      await f.writeAsString(
        jsonEncode(list.map((e) => e.toJson()).toList()),
        flush: true,
      );
    } catch (_) {}
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  static const MethodChannel _ytdlpChannel = MethodChannel(
    'com.ahmedonesy.the_system/ytdlp',
  );

  int _tabIndex = 0;
  VocabList _vocab = [];
  MediaList _mediaList = [];
  ShadowList _shadows = [];
  String _searchQuery = '';
  String _medSearch = '';
  String _levelFilter = 'ALL';
  String _typeFilter = 'ALL';
  bool _dueOnlyFilter = false;
  bool _storageOk = true;
  int _xp = 0;

  // API, Cookies & Chunked Analyzer state
  String _apiKey = '';
  String _apiModel = 'gemini-2.5-flash';
  String _cookiesPath = '';
  MediaSourceItem? _activeBridgeMedia;
  String? _detectedClipJson;
  String _lastDismissedClip = '';
  bool _apiBusy = false;
  String _chunkProgressText = '';
  bool _backupBusy = false;

  // Audio playback with exact position stop
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<Duration>? _posSub;
  Timer? _audioSafetyTimer;
  String? _playingKey;
  int _activeEndMs = 0;
  double _playbackRate = 1.0;
  String? _downloadingMediaId;
  VoidCallback? _onSegmentComplete;

  // Shadowing trainer state
  bool _shadowTrainMode = true;
  int _shadowIdx = 0;
  bool _shadowHideDe = false;
  bool _shadowHideAr = false;
  bool _shadowAutoLoop = false;
  int _shadowCountdownSec = 0;
  Timer? _shadowCountdownTimer;

  // Training & Bot reaction state
  int _trainingMode = 0; // 0: SRS, 1: Quiz, 2: Article, 3: Match
  bool _filterMedicalOnly = false;
  bool _dueOnlyTraining = false;
  String _trainingLevelFilter = 'ALL';
  int _cardIndex = 0;
  bool _showAnswer = false;
  String? _selectedAnswer;
  List<String> _quizOptions = [];
  String _botMood = 'idle';
  String _botMessage = 'جاهز للتدريب! كل بطاقة ترفع مستواك.';

  // Matching game state
  VocabList _matchPool = [];
  String? _pickedDeId;
  String? _pickedArId;
  Set<String> _matchedIds = {};
  String? _wrongPairNote;

  // YouTube WebView + Live Dual Subtitles state
  int _mediaSubTab = 0; // 0: YouTube, 1: Saved Clips, 2: Shadowing
  WebViewController? _webCtrl;
  bool _webExtracting = false;
  String? _webError;
  bool _dualSubEnabled = false;
  bool _dualHideAr = false;
  String _liveSubDe = '';
  String _liveSubAr = '';

  final Random _rng = Random();

  final RegExp _medRx = RegExp(
    r'(itis|ose|skopie|ektomie|therapie|diagnose|symptom|infarkt|hyperton|diabet|anamnes|patient|klinik|schmerz|blutdruck|fieber|infektion|verschreib|untersuch)',
    caseSensitive: false,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _posSub = _audioPlayer.onPositionChanged.listen((pos) {
      if (_playingKey != null &&
          _activeEndMs > 0 &&
          pos.inMilliseconds >= _activeEndMs) {
        final cb = _onSegmentComplete;
        _onSegmentComplete = null;
        _stopAudio();
        if (cb != null) cb();
      }
    });
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _posSub?.cancel();
    _audioSafetyTimer?.cancel();
    _shadowCountdownTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboardForBridgeJson();
    }
  }

  void _setBotReaction(String mood, String msg) {
    setState(() {
      _botMood = mood;
      _botMessage = msg;
    });
  }

  Future<void> _checkClipboardForBridgeJson() async {
    try {
      final data = await Clipboard.getData('text/plain');
      final raw = data?.text?.trim() ?? '';
      if (raw.isEmpty || raw == _lastDismissedClip) return;
      final cleaned = _extractJsonPayload(raw);
      if (!cleaned.startsWith('{') && !cleaned.startsWith('[')) return;
      final decoded = jsonDecode(cleaned);
      bool looksValid = false;
      if (decoded is Map &&
          (decoded['vocabulary'] is List ||
              decoded['shadowing_sentences'] is List)) {
        looksValid = true;
      } else if (decoded is List &&
          decoded.isNotEmpty &&
          decoded.first is Map &&
          (decoded.first['display_form'] != null ||
              decoded.first['lemma'] != null)) {
        looksValid = true;
      }
      if (looksValid && mounted) {
        setState(() {
          _detectedClipJson = cleaned;
        });
      }
    } catch (_) {}
  }

  // Full ZIP Backup & Restore
  Future<void> _createFullZipBackup() async {
    setState(() => _backupBusy = true);
    try {
      final archive = Archive();
      final bundle = jsonEncode({
        'version': 9,
        'exported_at_ms': DateTime.now().millisecondsSinceEpoch,
        'meta': {
          'xp': _xp,
          'api_key': _apiKey,
          'api_model': _apiModel,
          'cookies_path': _cookiesPath,
        },
        'vocabulary': _vocab.map((e) => e.toJson()).toList(),
        'media': _mediaList.map((e) => e.toJson()).toList(),
        'shadows': _shadows.map((e) => e.toJson()).toList(),
      });
      final bundleBytes = utf8.encode(bundle);
      archive.addFile(ArchiveFile('data.json', bundleBytes.length, bundleBytes));

      final audioDir = await LocalStore.getAudioDir();
      int audioCount = 0;
      if (audioDir != null && await audioDir.exists()) {
        await for (final ent in audioDir.list()) {
          if (ent is File) {
            final name = ent.uri.pathSegments.last;
            final bytes = await ent.readAsBytes();
            archive.addFile(ArchiveFile('audio/$name', bytes.length, bytes));
            audioCount++;
          }
        }
      }

      final zipBytes = ZipEncoder().encode(archive);
      final stamp = DateTime.now().toIso8601String().substring(0, 10);
      await FilePicker.saveFile(
        dialogTitle: 'حفظ النسخة الاحتياطية الشاملة',
        fileName: 'the_system_backup_$stamp.zip',
        bytes: Uint8List.fromList(zipBytes),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ تم حفظ النسخة الاحتياطية الشاملة (${_vocab.length} كلمة + $audioCount ملف صوتي)!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('⚠️ تعذّر إنشاء النسخة الاحتياطية: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _restoreFullZipBackup() async {
    setState(() => _backupBusy = true);
    try {
      final picked = await FilePicker.pickFile(type: FileType.any);
      if (picked == null) {
        setState(() => _backupBusy = false);
        return;
      }
      final Uint8List bytes;
      final path = picked.path;
      if (path != null && path.isNotEmpty) {
        bytes = await File(path).readAsBytes();
      } else {
        bytes = await picked.readAsBytes();
      }

      final archive = ZipDecoder().decodeBytes(bytes);
      final audioDir = await LocalStore.getAudioDir();
      final Map<String, String> restoredAudioMap = {};
      String? dataJsonStr;

      for (final file in archive) {
        if (!file.isFile) continue;
        final content = file.content as List<int>;
        if (file.name == 'data.json') {
          dataJsonStr = utf8.decode(content);
        } else if (file.name.startsWith('audio/') && audioDir != null) {
          final fname = file.name.substring('audio/'.length);
          if (fname.isEmpty) continue;
          final out = File('${audioDir.path}/$fname');
          await out.writeAsBytes(content, flush: true);
          restoredAudioMap[fname] = out.path;
        }
      }

      if (dataJsonStr == null || dataJsonStr.isEmpty) {
        throw Exception('ملف النسخة الاحتياطية غير صالح');
      }

      final decoded = jsonDecode(dataJsonStr);
      if (decoded is! Map) throw Exception('صيغة بيانات غير صالحة');

      String remapAudio(String oldPath) {
        if (oldPath.isEmpty) return '';
        final fname = oldPath.split('/').last;
        return restoredAudioMap[fname] ?? oldPath;
      }

      final meta = decoded['meta'] is Map
          ? JsonMap.from(decoded['meta'] as Map)
          : JsonMap();
      final vList = (decoded['vocabulary'] is List
              ? decoded['vocabulary'] as List
              : [])
          .whereType()
          .map((e) {
            final item = VocabItem.fromJson(JsonMap.from(e));
            item.audioPath = remapAudio(item.audioPath);
            return item;
          })
          .toList();
      final mList = (decoded['media'] is List ? decoded['media'] as List : [])
          .whereType()
          .map((e) {
            final item = MediaSourceItem.fromJson(JsonMap.from(e));
            item.audioPath = remapAudio(item.audioPath);
            return item;
          })
          .toList();
      final sList = (decoded['shadows'] is List
              ? decoded['shadows'] as List
              : [])
          .whereType()
          .map((e) {
            final item = ShadowSentenceItem.fromJson(JsonMap.from(e));
            item.audioPath = remapAudio(item.audioPath);
            return item;
          })
          .toList();

      setState(() {
        _vocab = vList;
        _mediaList = mList;
        _shadows = sList;
        _xp = int.tryParse('${meta['xp'] ?? _xp}') ?? _xp;
        final k = (meta['api_key'] ?? '').toString();
        if (k.isNotEmpty) _apiKey = k;
        final mod = (meta['api_model'] ?? '').toString();
        if (mod.isNotEmpty) _apiModel = mod;
      });
      await _saveData();
      await LocalStore.saveMedia(_mediaList);
      _prepareTrainingRound();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ تمت الاستعادة الكاملة: ${_vocab.length} كلمة، ${_shadows.length} جملة، و ${restoredAudioMap.length} ملف صوتي!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('⚠️ تعذّرت الاستعادة: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  void _openBackupSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '💾 النسخ الاحتياطي الشامل والاستعادة',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: kBlue,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'يحفظ ملف ZIP كل شيء: كلماتك، تقدمك، نقاط XP، الدروس، الجمل، وكل ملفات الصوت الأوفلاين.',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                const SizedBox(height: 14),
                DuoButton(
                  label: _backupBusy
                      ? 'جارٍ التجهيز...'
                      : 'تصدير نسخة احتياطية كاملة (.zip)',
                  icon: Icons.archive,
                  color: kGreen,
                  shadowColor: kGreenDark,
                  onPressed: _backupBusy
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          _createFullZipBackup();
                        },
                ),
                const SizedBox(height: 10),
                DuoButton(
                  label: _backupBusy
                      ? 'جارٍ الاستعادة...'
                      : 'استعادة نسخة احتياطية من ملف (.zip)',
                  icon: Icons.unarchive,
                  color: kBlue,
                  shadowColor: kBlueDark,
                  onPressed: _backupBusy
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          _restoreFullZipBackup();
                        },
                ),
                const SizedBox(height: 10),
                DuoButton(
                  label: 'نسخ JSON نصي سريع للحافظة',
                  icon: Icons.copy_all,
                  color: kBg,
                  shadowColor: kBorder,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _exportJson();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<int> _retroLinkAudioToMedia(MediaSourceItem media) async {
    if (media.audioPath.isEmpty) return 0;
    int linked = 0;
    for (final v in _vocab) {
      final sameMedia = v.mediaId == media.id;
      final unlinkedWithTiming = v.audioPath.isEmpty && v.audioEndMs > 0;
      if (sameMedia || unlinkedWithTiming) {
        v.mediaId = media.id;
        v.audioPath = media.audioPath;
        linked++;
      }
    }
    for (final s in _shadows) {
      final sameMedia = s.mediaId == media.id || s.mediaTitle == media.title;
      final unlinkedWithTiming = s.audioPath.isEmpty && s.endMs > 0;
      if (sameMedia || unlinkedWithTiming) {
        s.mediaId = media.id;
        s.audioPath = media.audioPath;
        linked++;
      }
    }
    if (linked > 0) {
      await _saveData();
    }
    return linked;
  }

  Future<void> _playAudioSegment({
    required String keyId,
    required String path,
    required int startMs,
    required int endMs,
    VoidCallback? onComplete,
  }) async {
    if (_playingKey == keyId) {
      _shadowAutoLoop = false;
      await _stopAudio();
      return;
    }
    if (path.isEmpty || !File(path).existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('⚠️ ملف الصوت غير موجود. حمّله أو أرفقه من الدرس أولاً.'),
          ),
        );
      }
      return;
    }
    try {
      _audioSafetyTimer?.cancel();
      _shadowCountdownTimer?.cancel();
      await _audioPlayer.stop();
      setState(() {
        _playingKey = keyId;
        _activeEndMs = endMs;
        _onSegmentComplete = onComplete;
        _shadowCountdownSec = 0;
      });
      await _audioPlayer.setSource(DeviceFileSource(path));
      await _audioPlayer.setPlaybackRate(_playbackRate);
      if (startMs > 0) {
        await _audioPlayer.seek(Duration(milliseconds: startMs));
      }
      await _audioPlayer.resume();
      final spanMs = max(500, endMs - startMs);
      final safetyMs = (spanMs / _playbackRate).round() + 1200;
      _audioSafetyTimer = Timer(Duration(milliseconds: safetyMs), () {
        if (_playingKey == keyId) {
          final cb = _onSegmentComplete;
          _onSegmentComplete = null;
          _stopAudio();
          if (cb != null) cb();
        }
      });
    } catch (_) {
      await _stopAudio();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ تعذّر تشغيل المقطع الصوتي.')),
        );
      }
    }
  }

  Future<void> _stopAudio() async {
    _audioSafetyTimer?.cancel();
    _onSegmentComplete = null;
    _activeEndMs = 0;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    if (mounted) {
      setState(() => _playingKey = null);
    }
  }

  // Embedded yt-dlp engine via MethodChannel (android_vr + optional cookies.txt)
  Future<void> _downloadYoutubeAudio(MediaSourceItem media) async {
    if (media.url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ لا يوجد رابط يوتيوب محفوظ لهذا الدرس.')),
      );
      return;
    }
    setState(() => _downloadingMediaId = media.id);
    try {
      final dir = await LocalStore.getAudioDir();
      if (dir == null) throw Exception('مجلد التخزين غير متاح');
      final targetPath = '${dir.path}/audio_${media.id}.m4a';

      final res = await _ytdlpChannel.invokeMethod<String>('downloadAudio', {
        'url': media.url.trim(),
        'outPath': targetPath,
        'cookiesPath': _cookiesPath,
      });

      if (res == null || !File(res).existsSync()) {
        throw Exception('لم يتم إنشاء ملف الصوت');
      }

      setState(() {
        media.audioPath = res;
        _downloadingMediaId = null;
      });
      await LocalStore.saveMedia(_mediaList);
      final linkedCount = await _retroLinkAudioToMedia(media);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ تم تحميل الصوت الأصلي عبر yt-dlp وربطه بـ $linkedCount مفردة/جملة!',
            ),
          ),
        );
      }
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() => _downloadingMediaId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 7),
            content: Text(
              '⚠️ خطأ yt-dlp: ${e.message ?? e.code}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _downloadingMediaId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 7),
            content: Text(
              '⚠️ تعذّر التحميل: ${e.toString().split('\n').first}',
            ),
          ),
        );
      }
    }
  }

  Future<void> _attachLocalAudio(MediaSourceItem media) async {
    try {
      final picked = await FilePicker.pickFile(type: FileType.audio);
      if (picked == null) return;
      final dir = await LocalStore.getAudioDir();
      if (dir == null) return;
      final parts = picked.name.split('.');
      final ext = parts.length > 1 ? parts.last.toLowerCase() : 'mp3';
      final dest = File('${dir.path}/audio_${media.id}.$ext');
      final path = picked.path;
      if (path != null && path.isNotEmpty) {
        await File(path).copy(dest.path);
      } else {
        final bytes = await picked.readAsBytes();
        await dest.writeAsBytes(bytes, flush: true);
      }
      setState(() {
        media.audioPath = dest.path;
      });
      await LocalStore.saveMedia(_mediaList);
      final linkedCount = await _retroLinkAudioToMedia(media);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ تم ربط الصوت أوفلاين وتفعيله لـ $linkedCount مفردة/جملة!',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ تعذّر اختيار ملف الصوت.')),
        );
      }
    }
  }

  void _saveVocabExampleAsShadow(VocabItem v) {
    final ex = v.exampleDe.trim();
    if (ex.isEmpty) return;
    final exists = _shadows.any(
      (s) => s.textDe.toLowerCase() == ex.toLowerCase(),
    );
    if (exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ℹ️ هذا المثال محفوظ مسبقاً في الشادوينغ.')),
      );
      return;
    }
    final item = ShadowSentenceItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      textDe: ex,
      textAr: v.exampleAr,
      mediaId: v.mediaId,
      mediaTitle: v.displayForm,
      audioPath: v.audioPath,
      startMs: v.audioStartMs,
      endMs: v.audioEndMs,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    setState(() {
      _shadows.insert(0, item);
    });
    LocalStore.saveShadows(_shadows);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('⭐ تم حفظ المثال في شاشة تدريب الشادوينغ!')),
    );
  }

  static const String _jsInterceptor = r'''
    (function() {
      if (window.__sysHookInstalled) return;
      window.__sysHookInstalled = true;
      window.__sysCapCache = { url: '', title: '', raw: '' };

      const origFetch = window.fetch;
      window.fetch = async function(...args) {
        const resp = await origFetch.apply(this, args);
        try {
          const reqUrl = typeof args[0] === 'string' ? args[0] : (args[0] && args[0].url ? args[0].url : '');
          if (reqUrl.includes('api/timedtext')) {
            const clone = resp.clone();
            const txt = await clone.text();
            if (txt && txt.length > 20) {
              window.__sysCapCache = {
                url: window.location.href,
                title: (document.title || 'YouTube').replace(' - YouTube', '').trim(),
                raw: txt
              };
            }
          }
        } catch (_) {}
        return resp;
      };

      const origOpen = XMLHttpRequest.prototype.open;
      const origSend = XMLHttpRequest.prototype.send;
      XMLHttpRequest.prototype.open = function(method, url) {
        this.__sysUrl = url || '';
        return origOpen.apply(this, arguments);
      };
      XMLHttpRequest.prototype.send = function() {
        this.addEventListener('load', function() {
          try {
            if (this.__sysUrl && this.__sysUrl.includes('api/timedtext') && this.responseText && this.responseText.length > 20) {
              window.__sysCapCache = {
                url: window.location.href,
                title: (document.title || 'YouTube').replace(' - YouTube', '').trim(),
                raw: this.responseText
              };
            }
          } catch (_) {}
        });
        return origSend.apply(this, arguments);
      };
    })();
  ''';

  Future<void> _toggleLiveDualSubtitles() async {
    final ctrl = _webCtrl;
    if (ctrl == null) return;
    if (_dualSubEnabled) {
      setState(() {
        _dualSubEnabled = false;
        _liveSubDe = '';
        _liveSubAr = '';
      });
      await ctrl.runJavaScript(
        'if (window.__sysDualTimer) { clearInterval(window.__sysDualTimer); window.__sysDualTimer = null; }',
      );
      return;
    }

    setState(() {
      _dualSubEnabled = true;
      _liveSubDe = 'جاري تحميل الترجمة الثنائية...';
      _liveSubAr = '';
    });

    const dualJs = r'''
      (async function() {
        if (window.__sysDualTimer) clearInterval(window.__sysDualTimer);
        function parseJson3(raw) {
          const list = [];
          try {
            const j = JSON.parse(raw);
            for (const ev of (j.events || [])) {
              if (!ev.segs) continue;
              const txt = ev.segs.map(s => s.utf8 || '').join('').replace(/\s+/g, ' ').trim();
              if (!txt) continue;
              const st = ev.tStartMs || 0;
              const dur = ev.dDurationMs || 2500;
              list.push({ st: st, en: st + dur, txt: txt });
            }
            for (let i = 0; i < list.length - 1; i++) {
              if (list[i + 1].st > list[i].st && list[i].en > list[i + 1].st) {
                list[i].en = list[i + 1].st;
              }
            }
          } catch (_) {}
          return list;
        }

        let tracks = null;
        if (window.ytInitialPlayerResponse &&
            window.ytInitialPlayerResponse.captions &&
            window.ytInitialPlayerResponse.captions.playerCaptionsTracklistRenderer) {
          tracks = window.ytInitialPlayerResponse.captions.playerCaptionsTracklistRenderer.captionTracks;
        }
        if (!tracks || !tracks.length) {
          SystemChannel.postMessage(JSON.stringify({ type: 'dual_sub', de: 'شغّل الفيديو وفعّل الترجمة (CC) أولاً', ar: '' }));
          return;
        }
        const chosen = tracks.find(t => (t.languageCode || '').toLowerCase().startsWith('de')) || tracks[0];
        const baseUrl = (chosen.baseUrl || '').replace(/\\u0026/g, '&');
        if (!baseUrl) return;

        let deCues = [];
        let arCues = [];
        try {
          const rDe = await fetch(baseUrl + '&fmt=json3');
          deCues = parseJson3(await rDe.text());
        } catch (_) {}
        try {
          const rAr = await fetch(baseUrl + '&tlang=ar&fmt=json3');
          arCues = parseJson3(await rAr.text());
        } catch (_) {}

        let lastKey = '';
        window.__sysDualTimer = setInterval(function() {
          const vid = document.querySelector('video');
          if (!vid) return;
          const tMs = Math.floor(vid.currentTime * 1000);
          const d = deCues.find(c => tMs >= c.st && tMs <= c.en);
          const a = arCues.find(c => tMs >= c.st && tMs <= c.en);
          const deTxt = d ? d.txt : '';
          const arTxt = a ? a.txt : '';
          const key = deTxt + '|' + arTxt;
          if (key !== lastKey) {
            lastKey = key;
            SystemChannel.postMessage(JSON.stringify({ type: 'dual_sub', de: deTxt, ar: arTxt }));
          }
        }, 250);
      })();
    ''';
    try {
      await ctrl.runJavaScript(dualJs);
    } catch (_) {}
  }

  void _ensureWebViewInit() {
    if (_webCtrl != null) return;
    try {
      final ctrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(kBg)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              _webCtrl?.runJavaScript(_jsInterceptor);
            },
          ),
        )
        ..addJavaScriptChannel(
          'SystemChannel',
          onMessageReceived: (JavaScriptMessage msg) {
            _handleWebChannelMessage(msg.message);
          },
        );
      _webCtrl = ctrl;
      _webError = null;
      ctrl.loadRequest(Uri.https('m.youtube.com', '/'));
    } catch (_) {
      _webCtrl = null;
      _webError = 'تعذّر تشغيل المتصفح الداخلي على هذا الجهاز.';
    }
  }

  Future<void> _handleWebChannelMessage(String raw) async {
    if (!mounted) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        setState(() => _webExtracting = false);
        return;
      }
      if (decoded['type'] == 'dual_sub') {
        setState(() {
          _liveSubDe = (decoded['de'] ?? '').toString();
          _liveSubAr = (decoded['ar'] ?? '').toString();
        });
        return;
      }

      final url = (decoded['url'] ?? '').toString().trim();
      final title = (decoded['title'] ?? 'مقطع يوتيوب').toString().trim();
      String text = (decoded['text'] ?? '').toString().trim();
      final err = decoded['error']?.toString();

      if ((text.isEmpty && url.contains('youtube.com')) ||
          (text.isEmpty && url.contains('youtu.be'))) {
        final fallback = await _fetchTimedSrtViaExplode(url);
        if (fallback != null && fallback.isNotEmpty) {
          text = fallback;
        }
      }

      setState(() => _webExtracting = false);

      if (text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ ${err ?? 'شغّل الفيديو وفعّل الترجمة (CC) لثانية ثم اضغط السحب، أو الصق SRT يدوياً.'}',
            ),
          ),
        );
        return;
      }

      final item = MediaSourceItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.isEmpty ? 'مقطع يوتيوب' : title,
        url: url,
        srtText: text,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      setState(() {
        _mediaList.insert(0, item);
        _mediaSubTab = 1;
        _activeBridgeMedia = item;
      });
      await LocalStore.saveMedia(_mediaList);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '✅ تم سحب السكربت بتوقيت مضبوط! يمكنك الآن تحميل الصوت أو التحليل الشامل 100%.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _webExtracting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ تعذّر قراءة البيانات من الصفحة.')),
        );
      }
    }
  }

  Future<String?> _fetchTimedSrtViaExplode(String url) async {
    YoutubeExplode? yt;
    try {
      yt = YoutubeExplode();
      final manifest = await yt.videos.closedCaptions.getManifest(url);
      if (manifest.tracks.isEmpty) return null;
      final deTracks = manifest.getByLanguage('de');
      final trackInfo =
          deTracks.isNotEmpty ? deTracks.first : manifest.tracks.first;
      final track = await yt.videos.closedCaptions.get(trackInfo);
      final caps = track.captions
          .where((c) => c.text.replaceAll(RegExp(r'\s+'), ' ').trim().isNotEmpty)
          .toList();
      final buf = StringBuffer();
      for (int i = 0; i < caps.length; i++) {
        final cap = caps[i];
        final t = cap.text.replaceAll(RegExp(r'\s+'), ' ').trim();
        final stMs = cap.offset.inMilliseconds;
        int enMs = (cap.offset + cap.duration).inMilliseconds;
        if (i + 1 < caps.length) {
          final nextSt = caps[i + 1].offset.inMilliseconds;
          if (nextSt > stMs && enMs > nextSt) {
            enMs = nextSt;
          }
        }
        buf.writeln(i + 1);
        buf.writeln('${_formatSrtTime(stMs)} --> ${_formatSrtTime(enMs)}');
        buf.writeln(t);
        buf.writeln();
      }
      return buf.toString().trim();
    } catch (_) {
      return null;
    } finally {
      yt?.close();
    }
  }

  String _formatSrtTime(int ms) {
    final safe = max(0, ms);
    final h = safe ~/ 3600000;
    final m = (safe % 3600000) ~/ 60000;
    final s = (safe % 60000) ~/ 1000;
    final rem = safe % 1000;
    String two(int n) => n.toString().padLeft(2, '0');
    String three(int n) => n.toString().padLeft(3, '0');
    return '${two(h)}:${two(m)}:${two(s)},${three(rem)}';
  }

  Future<void> _extractCaptionsFromWebView() async {
    final ctrl = _webCtrl;
    if (ctrl == null) return;
    setState(() => _webExtracting = true);
    const js = r'''
      (async function() {
        function fmtTime(ms) {
          ms = Math.max(0, Math.floor(ms));
          const h = Math.floor(ms / 3600000);
          const m = Math.floor((ms % 3600000) / 60000);
          const s = Math.floor((ms % 60000) / 1000);
          const r = ms % 1000;
          const p2 = n => String(n).padStart(2, '0');
          const p3 = n => String(n).padStart(3, '0');
          return p2(h) + ':' + p2(m) + ':' + p2(s) + ',' + p3(r);
        }

        function cuesToSrt(list) {
          for (let i = 0; i < list.length - 1; i++) {
            if (list[i + 1].st > list[i].st && list[i].en > list[i + 1].st) {
              list[i].en = list[i + 1].st;
            }
          }
          return list.map((c, idx) =>
            (idx + 1) + '\n' + fmtTime(c.st) + ' --> ' + fmtTime(c.en) + '\n' + c.txt
          ).join('\n\n');
        }

        function parseRawToSrt(raw) {
          if (!raw) return '';
          raw = raw.trim();
          const list = [];
          if (raw.startsWith('{')) {
            try {
              const j = JSON.parse(raw);
              const events = j.events || [];
              for (const ev of events) {
                if (!ev.segs) continue;
                const txt = ev.segs.map(s => s.utf8 || '').join('').replace(/\s+/g, ' ').trim();
                if (!txt) continue;
                const st = ev.tStartMs || 0;
                const dur = ev.dDurationMs || 2500;
                list.push({ st: st, en: st + dur, txt: txt });
              }
              return cuesToSrt(list);
            } catch (_) {}
          }
          try {
            const parser = new DOMParser();
            const doc = parser.parseFromString(raw, 'text/xml');
            const nodes = doc.getElementsByTagName('text');
            for (let i = 0; i < nodes.length; i++) {
              const t = (nodes[i].textContent || '').replace(/\s+/g, ' ').trim();
              if (!t) continue;
              const st = Math.round(parseFloat(nodes[i].getAttribute('start') || '0') * 1000);
              const dur = Math.round(parseFloat(nodes[i].getAttribute('dur') || '2.5') * 1000);
              list.push({ st: st, en: st + dur, txt: t });
            }
            return cuesToSrt(list);
          } catch (_) {}
          return '';
        }

        try {
          const url = window.location.href;
          const title = (document.title || 'YouTube').replace(' - YouTube', '').trim();
          if (window.__sysCapCache && window.__sysCapCache.raw) {
            const srt = parseRawToSrt(window.__sysCapCache.raw);
            if (srt) {
              SystemChannel.postMessage(JSON.stringify({ title: title, url: url, text: srt }));
              return;
            }
          }
          let tracks = null;
          if (window.ytInitialPlayerResponse &&
              window.ytInitialPlayerResponse.captions &&
              window.ytInitialPlayerResponse.captions.playerCaptionsTracklistRenderer) {
            tracks = window.ytInitialPlayerResponse.captions.playerCaptionsTracklistRenderer.captionTracks;
          }
          if (tracks && tracks.length) {
            const chosen = tracks.find(t => (t.languageCode || '').toLowerCase().startsWith('de')) || tracks[0];
            let capUrl = (chosen.baseUrl || '').replace(/\\u0026/g, '&');
            if (capUrl) {
              const resp = await fetch(capUrl + '&fmt=json3');
              const rawTxt = await resp.text();
              const srt = parseRawToSrt(rawTxt);
              if (srt) {
                SystemChannel.postMessage(JSON.stringify({ title: title, url: url, text: srt }));
                return;
              }
            }
          }
          SystemChannel.postMessage(JSON.stringify({
            title: title,
            url: url,
            text: '',
            error: 'شغّل الترجمة (CC) في الفيديو لثانية ثم أعد الضغط على السحب.'
          }));
        } catch (e) {
          SystemChannel.postMessage(JSON.stringify({
            title: (document.title || 'YouTube').replace(' - YouTube', '').trim(),
            url: window.location.href,
            text: '',
            error: 'جارٍ تجربة السحب البديل...'
          }));
        }
      })();
    ''';
    try {
      await ctrl.runJavaScript(_jsInterceptor);
      await ctrl.runJavaScript(js);
    } catch (_) {
      if (mounted) {
        setState(() => _webExtracting = false);
      }
    }
  }

  Future<void> _loadData() async {
    final loaded = await LocalStore.load();
    final meta = await LocalStore.loadMeta();
    final media = await LocalStore.loadMedia();
    final shadows = await LocalStore.loadShadows();
    if (!mounted) return;
    setState(() {
      _vocab = loaded;
      _xp = int.tryParse('${meta['xp'] ?? 0}') ?? 0;
      _apiKey = (meta['api_key'] ?? '').toString();
      final savedModel = (meta['api_model'] ?? '').toString().trim();
      if (savedModel.isNotEmpty) _apiModel = savedModel;
      _cookiesPath = (meta['cookies_path'] ?? '').toString();
      _mediaList = media;
      _shadows = shadows;
    });
    _prepareTrainingRound();
  }

  Future<void> _saveMeta() async {
    await LocalStore.saveMeta({
      'xp': _xp,
      'api_key': _apiKey,
      'api_model': _apiModel,
      'cookies_path': _cookiesPath,
    });
  }

  Future<void> _saveData() async {
    final ok = await LocalStore.save(_vocab);
    await _saveMeta();
    await LocalStore.saveShadows(_shadows);
    if (!mounted) return;
    setState(() {
      _storageOk = ok;
    });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '⚠️ تعذّر الحفظ الدائم، استخدم زر النسخ الاحتياطي للاحتفاظ ببياناتك',
          ),
        ),
      );
    }
  }

  void _addXp(int delta) {
    setState(() => _xp += delta);
    _saveMeta();
  }

  String _detectDomain(JsonMap item) {
    final d = (item['domain'] ?? '').toString().toLowerCase();
    if (d == 'medical') return 'medical';
    if (d == 'general') return 'general';
    final form = '${item['display_form'] ?? ''} ${item['lemma'] ?? ''}';
    return _medRx.hasMatch(form) ? 'medical' : 'general';
  }

  String _extractJsonPayload(String raw) {
    var cleaned = raw
        .trim()
        .replaceAll(RegExp(r'^`{3}(?:json)?\s*'), '')
        .replaceAll(RegExp(r'\s*`{3}$'), '')
        .trim();
    if (cleaned.startsWith('{') || cleaned.startsWith('[')) return cleaned;
    final firstObj = cleaned.indexOf('{');
    final lastObj = cleaned.lastIndexOf('}');
    if (firstObj != -1 && lastObj > firstObj) {
      return cleaned.substring(firstObj, lastObj + 1);
    }
    final firstArr = cleaned.indexOf('[');
    final lastArr = cleaned.lastIndexOf(']');
    if (firstArr != -1 && lastArr > firstArr) {
      return cleaned.substring(firstArr, lastArr + 1);
    }
    return cleaned;
  }

  String _buildChunkPrompt(String title, String chunkSrt) {
    final existingLemmas =
        _vocab.map((v) => v.lemma).where((e) => e.isNotEmpty).toSet().join(', ');
    return '''أنت محلل لغوي ألماني شامل ودقيق لتطبيق THE SYSTEM DE (تحضير Goethe B2 و Fachsprachenprüfung).
المهمة: حلّل المقطع الموقّت التالي بالكامل واستخرج **كل كلمة ألمانية فريدة حرفياً بنسبة 100% دون أي اختصار أو تجاهل**، وأرجع النتيجة بصيغة JSON فقط.

قواعد التصنيف الصارمة (إلزامية):
1. استخرج كل كلمة ألمانية فريدة وأرجعها لأصلها (lemma). استبعد فقط أسماء الأعلام وأصوات التردد.
2. حدّد النوع بدقة في الحقل "type" من هذه القائمة فقط:
   - "Nomen" (مع أداة التعريف der/die/das والجمع في display_form مثال: "die Erfahrung, -en")
   - "Trennbares Verb" (للأفعال المنفصلة: افصل البادئة بعلامة | واذكر حرف الجر والحالة الإعرابية إن وجدت مثال: "sich vor|bereiten auf + A")
   - "Verb" (للأفعال العادية والمنعكسة)
   - "Adjektiv" (للصفات)
   - "Adverb" (للظروف)
   - "Redewendung" (للتعابير الاصطلاحية والعبارات المجازية كوحدة كاملة)
   - "Ausdruck" (للتراكيب الثابتة)
3. الترجمة العربية (translation_ar) يجب أن تكون **سياقية دقيقة** حسب معنى الكلمة داخل جملة المقطع وليست حرفية جافة.
4. فرّق بين المجال العام ("general") والطبي ("medical")، وللمصطلح الطبي أضف المقابل العامي للمريض في medical_lay.
5. حدّد المستوى اللغوي الدقيق (A1/A2/B1/B2/C1) وعدد التكرار (occurrences).
6. لكل مفردة: ضع جملة المثال الحقيقية من النص نفسه في example_de وترجمتها في example_ar، وضع التوقيت الدقيق لتلك الجملة بالملّي ثانية في audio_start_ms و audio_end_ms.
7. استخرج أهم 2 إلى 4 جمل نموذجية من هذا المقطع للتدريب الصوتي في shadowing_sentences مع text_de و text_ar و start_ms و end_ms.
8. احذف أي كلمة موجودة مسبقاً في بنكي: [$existingLemmas]

الصيغة المطلوبة تماماً:
{
  "vocabulary": [
    {
      "lemma": "losfahren",
      "display_form": "los|fahren",
      "type": "Trennbares Verb",
      "domain": "general",
      "medical_lay": "",
      "level": "B1",
      "translation_ar": "ينطلق بالسيارة أو وسيلة نقل",
      "example_de": "...",
      "example_ar": "...",
      "audio_start_ms": 12000,
      "audio_end_ms": 15500,
      "occurrences": 1
    }
  ],
  "shadowing_sentences": [
    {
      "text_de": "...",
      "text_ar": "...",
      "start_ms": 12000,
      "end_ms": 15500
    }
  ]
}

عنوان الفيديو: $title
المقطع الموقّت:
$chunkSrt''';
  }

  Future<void> _sendToGeminiBridge(MediaSourceItem media) async {
    final prompt = _buildChunkPrompt(media.title, media.srtText);
    await Clipboard.setData(ClipboardData(text: prompt));
    setState(() {
      _activeBridgeMedia = media;
    });
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: kBorder, width: 1.5),
          ),
          title: const Text(
            '✨ تم نسخ برومبت التحليل الشامل 100%!',
            style: TextStyle(color: kBlue, fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            '1. افتح محادثتنا في جيميناي والصق النص المنسوخ.\n'
            '2. بعد أن يرد جيميناي بملف JSON، اضغط نسخ على رده.\n'
            '3. ارجع للتطبيق واضغط «استيراد الكل» من الشريط العلوي!',
            style: TextStyle(color: Colors.white70, height: 1.6, fontSize: 13),
          ),
          actions: [
            DuoButton(
              label: 'حسناً، فهمت',
              color: kBlue,
              shadowColor: kBlueDark,
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  // Chunked Self-Analyzer: splits SRT into 35-cue batches for 100% word coverage
  Future<void> _analyzeViaGeminiApi(MediaSourceItem media) async {
    if (_apiKey.trim().isEmpty) {
      _openApiSettingsDialog();
      return;
    }
    final cues = _parseTimedCues(media.srtText);
    if (cues.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ لا يوجد سكربت صالح للتحليل.')),
      );
      return;
    }

    const int chunkSize = 35;
    final List<String> chunks = [];
    for (int i = 0; i < cues.length; i += chunkSize) {
      final slice = cues.sublist(i, min(i + chunkSize, cues.length));
      final buf = StringBuffer();
      for (final c in slice) {
        buf.writeln(c.index);
        buf.writeln(
          '${_formatSrtTime(c.startMs)} --> ${_formatSrtTime(c.endMs)}',
        );
        buf.writeln(c.text);
        buf.writeln();
      }
      chunks.add(buf.toString().trim());
    }

    setState(() {
      _apiBusy = true;
      _activeBridgeMedia = media;
      _chunkProgressText = '🤖 جاري التحليل الشامل: دفعة 1 من ${chunks.length}...';
    });

    int successChunks = 0;
    for (int i = 0; i < chunks.length; i++) {
      if (!mounted) break;
      setState(() {
        _chunkProgressText =
            '🤖 جاري التحليل الشامل 100%: دفعة ${i + 1} من ${chunks.length}...';
      });
      HttpClient? client;
      try {
        client = HttpClient();
        client.connectionTimeout = const Duration(seconds: 25);
        final uri = Uri.https(
          'generativelanguage.googleapis.com',
          '/v1beta/models/${_apiModel.trim()}:generateContent',
          {'key': _apiKey.trim()},
        );
        final req = await client.postUrl(uri);
        req.headers.contentType = ContentType.json;
        final body = jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': _buildChunkPrompt(media.title, chunks[i])},
              ],
            },
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
          },
        });
        req.add(utf8.encode(body));
        final resp = await req.close().timeout(const Duration(seconds: 90));
        final respBody = await resp.transform(utf8.decoder).join();
        if (resp.statusCode == 200) {
          final parsed = jsonDecode(respBody);
          final candidates = parsed['candidates'];
          if (candidates is List && candidates.isNotEmpty) {
            final parts = candidates[0]['content']['parts'];
            final textOut = (parts is List && parts.isNotEmpty)
                ? (parts[0]['text'] ?? '').toString()
                : '';
            if (textOut.trim().isNotEmpty) {
              _analyzeOrImport(
                textOut,
                commit: true,
                linkedMediaId: media.id,
                linkedAudioPath: media.audioPath,
                linkedMediaTitle: media.title,
              );
              successChunks++;
            }
          }
        }
      } catch (_) {
        // Continue to next chunk even if one fails
      } finally {
        client?.close(force: true);
      }
      if (i + 1 < chunks.length) {
        await Future.delayed(const Duration(milliseconds: 1200));
      }
    }

    if (mounted) {
      setState(() {
        _apiBusy = false;
        _chunkProgressText = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            successChunks > 0
                ? '✅ اكتمل التحليل الشامل ($successChunks / ${chunks.length} دفعة) وتم دمج كل المفردات بدون تكرار!'
                : '⚠️ تعذّر الاتصال بـ Gemini API. تأكد من المفتاح أو استخدم الجسر السريع.',
          ),
        ),
      );
    }
  }

  Future<void> _pickCookiesFile(StateSetter setModalState) async {
    try {
      final picked = await FilePicker.pickFile(type: FileType.any);
      if (picked == null) return;
      final base = await LocalStore.getWritableDir();
      if (base == null) return;
      final dest = File('$base/yt_cookies.txt');
      final path = picked.path;
      if (path != null && path.isNotEmpty) {
        await File(path).copy(dest.path);
      } else {
        final bytes = await picked.readAsBytes();
        await dest.writeAsBytes(bytes, flush: true);
      }
      setState(() => _cookiesPath = dest.path);
      await _saveMeta();
      setModalState(() {});
    } catch (_) {}
  }

  void _openApiSettingsDialog() {
    final keyCtrl = TextEditingController(text: _apiKey);
    final modelCtrl = TextEditingController(text: _apiModel);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final hasCookies =
              _cookiesPath.isNotEmpty && File(_cookiesPath).existsSync();
          return SafeArea(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.of(ctx).viewInsets.bottom + 16,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '⚙️ إعدادات المحلّل الذاتي و yt-dlp',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: kBlue,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'يُحفظ المفتاح وملف الكوكيز محلياً على جهازك فقط.',
                        style: TextStyle(fontSize: 12, color: Colors.white60),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: keyCtrl,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'Gemini API Key (من Google AI Studio)',
                          filled: true,
                          fillColor: kBg,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: modelCtrl,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'اسم النموذج (مثال: gemini-2.5-flash)',
                          filled: true,
                          fillColor: kBg,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: kBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: hasCookies ? kGreen : kBorder,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              hasCookies
                                  ? '🍪 ملف cookies.txt مفعّل (لتجاوز Please sign in)'
                                  : '🍪 ملف cookies.txt (اختياري إذا طلب يوتيوب تسجيل الدخول)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: hasCookies ? kGreen : Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: DuoButton(
                                    label: hasCookies
                                        ? 'تغيير cookies.txt'
                                        : 'إرفاق cookies.txt',
                                    icon: Icons.cookie,
                                    color: kBlue,
                                    shadowColor: kBlueDark,
                                    verticalPadding: 8,
                                    fontSize: 12,
                                    onPressed: () =>
                                        _pickCookiesFile(setModalState),
                                  ),
                                ),
                                if (hasCookies) ...[
                                  const SizedBox(width: 8),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: kRed),
                                    onPressed: () {
                                      setState(() => _cookiesPath = '');
                                      _saveMeta();
                                      setModalState(() {});
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      DuoButton(
                        label: 'حفظ الإعدادات',
                        icon: Icons.save,
                        color: kGreen,
                        shadowColor: kGreenDark,
                        onPressed: () {
                          setState(() {
                            _apiKey = keyCtrl.text.trim();
                            _apiModel = modelCtrl.text.trim().isEmpty
                                ? 'gemini-2.5-flash'
                                : modelCtrl.text.trim();
                          });
                          _saveMeta();
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('✅ تم حفظ الإعدادات بنجاح'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _exportJson() async {
    final payload = jsonEncode({
      'vocabulary': _vocab.map((e) => e.toJson()).toList(),
      'shadowing_sentences': _shadows.map((e) => e.toJson()).toList(),
    });
    await Clipboard.setData(ClipboardData(text: payload));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✅ تم نسخ ${_vocab.length} كلمة و ${_shadows.length} جملة بصيغة JSON',
        ),
      ),
    );
  }

  void _openImportDialog({
    bool defaultMedical = false,
    VocabItem? editTarget,
    String? prefillWord,
    String? prefillExample,
    String? prefillMediaId,
    String? prefillAudioPath,
    int prefillStartMs = 0,
    int prefillEndMs = 0,
  }) {
    final isEdit = editTarget != null;
    final isPrefill = prefillWord != null && prefillWord.isNotEmpty;
    final ctrl = TextEditingController();
    final deCtrl = TextEditingController(
      text: editTarget?.displayForm ?? prefillWord ?? '',
    );
    final arCtrl = TextEditingController(text: editTarget?.translationAr ?? '');
    final exDeCtrl = TextEditingController(
      text: editTarget?.exampleDe ?? prefillExample ?? '',
    );
    final exArCtrl = TextEditingController(text: editTarget?.exampleAr ?? '');
    final layCtrl = TextEditingController(text: editTarget?.medicalLay ?? '');
    String selectedType = editTarget?.type ?? 'Nomen';
    if (!kWordTypes.contains(selectedType)) {
      selectedType = 'Nomen';
    }
    String selectedLevel = editTarget?.level ?? 'B1';
    if (!['A1', 'A2', 'B1', 'B2', 'C1'].contains(selectedLevel)) {
      selectedLevel = 'B1';
    }
    bool isMed = editTarget != null
        ? editTarget.domain == 'medical'
        : (defaultMedical ||
            (prefillWord != null && _medRx.hasMatch(prefillWord)));
    bool replaceAll = false;
    String xrayReport = '';
    int modalTab = (isEdit || isPrefill) ? 1 : 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isEdit && !isPrefill) ...[
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: const Center(child: Text('استيراد JSON')),
                              selected: modalTab == 0,
                              onSelected: (_) =>
                                  setModalState(() => modalTab = 0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: const Center(child: Text('إضافة يدوية')),
                              selected: modalTab == 1,
                              onSelected: (_) =>
                                  setModalState(() => modalTab = 1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      Text(
                        isEdit ? '✏️ تعديل الكلمة' : '⚡ إضافة سريعة من الترجمة',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: kBlue,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (modalTab == 0) ...[
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              '🔍 فحص X-Ray واستيراد JSON',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: kBlue,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final data =
                                  await Clipboard.getData('text/plain');
                              final pasted = data?.text;
                              if (pasted != null) {
                                ctrl.text = pasted;
                                setModalState(() {});
                              }
                            },
                            icon: const Icon(Icons.paste, size: 16),
                            label: const Text('لصق'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: ctrl,
                        maxLines: 5,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                        decoration: InputDecoration(
                          hintText:
                              '{ "vocabulary": [ ... ], "shadowing_sentences": [ ... ] }',
                          filled: true,
                          fillColor: kBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('استبدال البنك الحالي (نسخة احتياطية)'),
                        value: replaceAll,
                        onChanged: (v) => setModalState(() => replaceAll = v),
                      ),
                      if (xrayReport.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: kBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: kBlue),
                          ),
                          child: Text(
                            xrayReport,
                            style: const TextStyle(fontSize: 12, color: kGold),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DuoButton(
                              label: 'فحص X-Ray',
                              color: kCard,
                              shadowColor: kBorder,
                              onPressed: () {
                                final res = _analyzeOrImport(
                                  ctrl.text,
                                  commit: false,
                                  replaceExisting: replaceAll,
                                );
                                setModalState(() => xrayReport = res);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DuoButton(
                              label: 'استيراد وفرز',
                              icon: Icons.bolt,
                              color: kGreen,
                              shadowColor: kGreenDark,
                              onPressed: () {
                                final res = _analyzeOrImport(
                                  ctrl.text,
                                  commit: true,
                                  replaceExisting: replaceAll,
                                  linkedMediaId: _activeBridgeMedia?.id ?? '',
                                  linkedAudioPath:
                                      _activeBridgeMedia?.audioPath ?? '',
                                  linkedMediaTitle:
                                      _activeBridgeMedia?.title ?? '',
                                );
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(res)),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      TextField(
                        controller: deCtrl,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'الكلمة الألمانية (مثال: die Erfahrung)',
                          filled: true,
                          fillColor: kBg,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: arCtrl,
                        decoration: const InputDecoration(
                          labelText: 'المعنى السياقي بالعربية',
                          filled: true,
                          fillColor: kBg,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: selectedLevel,
                              decoration: const InputDecoration(
                                labelText: 'المستوى',
                                filled: true,
                                fillColor: kBg,
                              ),
                              items: ['A1', 'A2', 'B1', 'B2', 'C1']
                                  .map((l) => DropdownMenuItem(
                                        value: l,
                                        child: Text(l),
                                      ))
                                  .toList(),
                              onChanged: (v) => setModalState(
                                () => selectedLevel = v ?? 'B1',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: selectedType,
                              decoration: const InputDecoration(
                                labelText: 'التصنيف',
                                filled: true,
                                fillColor: kBg,
                              ),
                              items: kWordTypes
                                  .map((t) => DropdownMenuItem(
                                        value: t,
                                        child: Text(t, style: const TextStyle(fontSize: 12)),
                                      ))
                                  .toList(),
                              onChanged: (v) => setModalState(
                                () => selectedType = v ?? 'Nomen',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('مصطلح طبي؟'),
                        value: isMed,
                        onChanged: (v) => setModalState(() => isMed = v),
                      ),
                      if (isMed) ...[
                        TextField(
                          controller: layCtrl,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'المقابل العامي الألماني (اختياري)',
                            filled: true,
                            fillColor: kBg,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      TextField(
                        controller: exDeCtrl,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'مثال ألماني (اختياري)',
                          filled: true,
                          fillColor: kBg,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: exArCtrl,
                        decoration: const InputDecoration(
                          labelText: 'ترجمة المثال (اختياري)',
                          filled: true,
                          fillColor: kBg,
                        ),
                      ),
                      if ((prefillAudioPath ?? '').isNotEmpty &&
                          prefillEndMs > prefillStartMs) ...[
                        const SizedBox(height: 8),
                        const Text(
                          '🔊 سيتم ربط الصوت الأصلي لهذه الجملة تلقائياً مع الكلمة.',
                          style: TextStyle(fontSize: 12, color: kGreen),
                        ),
                      ],
                      const SizedBox(height: 12),
                      DuoButton(
                        label: isEdit ? 'حفظ التعديلات' : 'حفظ الكلمة',
                        icon: Icons.check,
                        color: kGreen,
                        shadowColor: kGreenDark,
                        onPressed: () {
                          final de = deCtrl.text.trim();
                          if (de.isEmpty) return;
                          if (editTarget != null) {
                            setState(() {
                              editTarget.displayForm = de;
                              editTarget.lemma = de.toLowerCase();
                              editTarget.translationAr = arCtrl.text.trim();
                              editTarget.type = selectedType;
                              editTarget.level = selectedLevel;
                              editTarget.domain =
                                  isMed ? 'medical' : 'general';
                              editTarget.medicalLay = layCtrl.text.trim();
                              editTarget.exampleDe = exDeCtrl.text.trim();
                              editTarget.exampleAr = exArCtrl.text.trim();
                            });
                          } else {
                            final item = VocabItem(
                              id: DateTime.now()
                                  .microsecondsSinceEpoch
                                  .toString(),
                              lemma: de.toLowerCase(),
                              displayForm: de,
                              type: selectedType,
                              domain: isMed ? 'medical' : 'general',
                              medicalLay: layCtrl.text.trim(),
                              level: selectedLevel,
                              translationAr: arCtrl.text.trim(),
                              exampleDe: exDeCtrl.text.trim(),
                              exampleAr: exArCtrl.text.trim(),
                              mediaId: prefillMediaId ?? '',
                              audioPath: prefillAudioPath ?? '',
                              audioStartMs: prefillStartMs,
                              audioEndMs: prefillEndMs,
                            );
                            setState(() {
                              _vocab.insert(0, item);
                            });
                          }
                          _saveData();
                          _prepareTrainingRound();
                          Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _analyzeOrImport(
    String raw, {
    required bool commit,
    bool replaceExisting = false,
    String linkedMediaId = '',
    String linkedAudioPath = '',
    String linkedMediaTitle = '',
  }) {
    try {
      final cleaned = _extractJsonPayload(raw);
      if (cleaned.isEmpty) return '❌ الحقل فارغ، الصق JSON أولاً';
      final decoded = jsonDecode(cleaned);
      final List items;
      final List shadowItems;
      if (decoded is List) {
        items = decoded;
        shadowItems = [];
      } else if (decoded is Map) {
        items = decoded['vocabulary'] is List
            ? decoded['vocabulary'] as List
            : [];
        shadowItems = decoded['shadowing_sentences'] is List
            ? decoded['shadowing_sentences'] as List
            : [];
      } else {
        items = [];
        shadowItems = [];
      }

      final VocabList baseList = replaceExisting ? [] : _vocab;
      final existingMap = {for (var v in baseList) v.lemma: v};

      int newGen = 0, newMed = 0, exist = 0, newShadows = 0;
      final VocabList toAdd = [];
      final ShadowList shadowsToAdd = [];

      for (final it in items) {
        if (it is! Map) continue;
        final mapIt = JsonMap.from(it);
        final lm = (mapIt['lemma'] ?? mapIt['display_form'] ?? '')
            .toString()
            .toLowerCase()
            .trim();
        if (lm.isEmpty) continue;
        final existingItem = existingMap[lm];
        if (existingItem != null) {
          exist++;
          if (commit) {
            existingItem.occurrences++;
            if (!existingItem.hasAudio &&
                (int.tryParse('${mapIt['audio_end_ms'] ?? 0}') ?? 0) > 0) {
              if (linkedMediaId.isNotEmpty) {
                existingItem.mediaId = linkedMediaId;
              }
              if (linkedAudioPath.isNotEmpty) {
                existingItem.audioPath = linkedAudioPath;
              }
              existingItem.audioStartMs =
                  int.tryParse('${mapIt['audio_start_ms'] ?? 0}') ?? 0;
              existingItem.audioEndMs =
                  int.tryParse('${mapIt['audio_end_ms'] ?? 0}') ?? 0;
            }
          }
        } else {
          final dom = _detectDomain(mapIt);
          if (dom == 'medical') {
            newMed++;
          } else {
            newGen++;
          }
          if (commit) {
            if ((mapIt['media_id'] ?? '').toString().isEmpty &&
                linkedMediaId.isNotEmpty) {
              mapIt['media_id'] = linkedMediaId;
            }
            if ((mapIt['audio_path'] ?? '').toString().isEmpty &&
                linkedAudioPath.isNotEmpty) {
              mapIt['audio_path'] = linkedAudioPath;
            }
            final entry = VocabItem.fromJson(mapIt..['domain'] = dom);
            toAdd.add(entry);
            existingMap[lm] = entry;
          }
        }
      }

      final existingShadowTexts =
          _shadows.map((s) => s.textDe.toLowerCase()).toSet();
      for (final sh in shadowItems) {
        if (sh is! Map) continue;
        final mapSh = JsonMap.from(sh);
        final txt = (mapSh['text_de'] ?? mapSh['sentence_de'] ?? '')
            .toString()
            .trim();
        if (txt.isEmpty || existingShadowTexts.contains(txt.toLowerCase())) {
          continue;
        }
        newShadows++;
        if (commit) {
          if ((mapSh['media_id'] ?? '').toString().isEmpty &&
              linkedMediaId.isNotEmpty) {
            mapSh['media_id'] = linkedMediaId;
          }
          if ((mapSh['audio_path'] ?? '').toString().isEmpty &&
              linkedAudioPath.isNotEmpty) {
            mapSh['audio_path'] = linkedAudioPath;
          }
          if ((mapSh['media_title'] ?? '').toString().isEmpty &&
              linkedMediaTitle.isNotEmpty) {
            mapSh['media_title'] = linkedMediaTitle;
          }
          shadowsToAdd.add(ShadowSentenceItem.fromJson(mapSh));
          existingShadowTexts.add(txt.toLowerCase());
        }
      }

      if (commit) {
        setState(() {
          if (replaceExisting) {
            _vocab = toAdd;
          } else {
            _vocab.insertAll(0, toAdd);
          }
          _shadows.insertAll(0, shadowsToAdd);
          _detectedClipJson = null;
          _lastDismissedClip = cleaned;
        });
        _saveData();
        _prepareTrainingRound();
      }
      return 'عام: +$newGen | طبي: +$newMed | جمل صوتية: +$newShadows | مكرر: $exist';
    } catch (_) {
      return '❌ خطأ في صيغة JSON — تأكد من الأقواس { }';
    }
  }

  void _toggleDomain(VocabItem item) {
    setState(() {
      item.domain = item.domain == 'medical' ? 'general' : 'medical';
    });
    _saveData();
  }

  void _deleteItem(VocabItem item) {
    setState(() {
      _vocab.remove(item);
    });
    _saveData();
    _prepareTrainingRound();
  }

  VocabList get _trainingPool {
    var list = _vocab
        .where((v) => _filterMedicalOnly ? v.domain == 'medical' : true)
        .toList();
    if (_trainingLevelFilter != 'ALL') {
      list = list.where((v) => v.level == _trainingLevelFilter).toList();
    }
    if (_dueOnlyTraining) {
      list = list.where((v) => v.isDue).toList();
    }
    if (_trainingMode == 2) {
      list = list.where((v) => v.article != null).toList();
    } else if (_trainingMode == 3) {
      list = list.where((v) => v.translationAr.trim().isNotEmpty).toList();
    }
    return list;
  }

  void _prepareTrainingRound() {
    final pool = _trainingPool;
    if (pool.isEmpty) {
      _quizOptions = [];
      _matchPool = [];
      _pickedDeId = null;
      _pickedArId = null;
      _matchedIds = {};
      _wrongPairNote = null;
      return;
    }

    if (_trainingMode == 1) {
      final idx = _cardIndex % pool.length;
      final current = pool[idx];
      final correct =
          current.translationAr.isEmpty ? '—' : current.translationAr;
      final distractors = _vocab
          .where((v) =>
              v.id != current.id &&
              v.translationAr.trim().isNotEmpty &&
              v.translationAr != correct)
          .map((v) => v.translationAr)
          .toSet()
          .toList();
      distractors.shuffle(_rng);
      final List<String> opts = [correct, ...distractors.take(3)];
      opts.shuffle(_rng);
      _quizOptions = opts;
    } else if (_trainingMode == 3) {
      final copy = VocabList.from(pool);
      copy.shuffle(_rng);
      _matchPool = copy.take(min(4, copy.length)).toList();
      _pickedDeId = null;
      _pickedArId = null;
      _matchedIds = {};
      _wrongPairNote = null;
    }
  }

  void _rateCard(VocabItem item, int rating) {
    int nextDays;
    int xpGain;
    if (rating == 0) {
      item.reps = max(0, item.reps - 1);
      nextDays = 1;
      xpGain = 2;
      _setBotReaction('oops', 'لا بأس! سنراجعها غداً لتثبت تماماً (+2 XP)');
    } else if (rating == 1) {
      item.reps += 1;
      nextDays = item.reps == 1 ? 1 : (item.reps == 2 ? 3 : 6);
      xpGain = 5;
      _setBotReaction('happy', 'ممتاز! تقدّم ثابت نحو B2 (+5 XP)');
    } else {
      item.reps += 2;
      nextDays = item.intervalDays <= 0 ? 4 : item.intervalDays * 2;
      xpGain = 10;
      _setBotReaction('happy', 'وحش! إتقان فوري (+10 XP)');
    }
    item.intervalDays = nextDays;
    item.nextReviewMs =
        DateTime.now().add(Duration(days: nextDays)).millisecondsSinceEpoch;
    _addXp(xpGain);
    _saveData();
    setState(() {
      _showAnswer = false;
      _selectedAnswer = null;
      _cardIndex++;
    });
    _prepareTrainingRound();
  }

  void _evaluateMatchSelection() {
    final deId = _pickedDeId;
    final arId = _pickedArId;
    if (deId == null || arId == null) return;
    if (deId == arId) {
      setState(() {
        _matchedIds.add(deId);
        _pickedDeId = null;
        _pickedArId = null;
        _wrongPairNote = null;
      });
      _addXp(5);
      _setBotReaction('happy', 'تطابق مثالي! (+5 XP)');
      if (_matchedIds.length == _matchPool.length) {
        _addXp(10);
        _setBotReaction('happy', 'أنهيت الجولة بالكامل! (+10 XP مكافأة)');
      }
    } else {
      setState(() {
        _wrongPairNote = '❌ غير متطابق — حاول مرة أخرى';
        _pickedDeId = null;
        _pickedArId = null;
      });
      _setBotReaction('oops', 'قريبة! جرّب مطابقة أخرى.');
    }
  }

  int _parseSrtTimestampToMs(String ts) {
    final clean = ts.trim().replaceAll('.', ',');
    final m = RegExp(r'(?:(\d+):)?(\d+):(\d+)[,.](\d+)').firstMatch(clean);
    if (m == null) return 0;
    final h = int.tryParse(m.group(1) ?? '0') ?? 0;
    final minVal = int.tryParse(m.group(2) ?? '0') ?? 0;
    final sec = int.tryParse(m.group(3) ?? '0') ?? 0;
    final msRaw = (m.group(4) ?? '0').padRight(3, '0').substring(0, 3);
    final ms = int.tryParse(msRaw) ?? 0;
    return ((h * 3600) + (minVal * 60) + sec) * 1000 + ms;
  }

  List<TimedCue> _parseTimedCues(String raw) {
    final lines = raw.split('\n');
    final List<TimedCue> cues = [];
    int i = 0;
    int idx = 1;
    while (i < lines.length) {
      final line = lines[i].trim();
      if (line.contains('-->')) {
        final parts = line.split('-->');
        final st = _parseSrtTimestampToMs(parts[0]);
        final en = parts.length > 1
            ? _parseSrtTimestampToMs(parts[1].split(' ').first)
            : st + 2500;
        i++;
        final buf = StringBuffer();
        while (i < lines.length && lines[i].trim().isNotEmpty) {
          final t = lines[i].trim();
          if (t.contains('-->')) break;
          if (buf.isNotEmpty) buf.write(' ');
          buf.write(t);
          i++;
        }
        final txt = buf.toString().trim();
        if (txt.isNotEmpty) {
          cues.add(TimedCue(index: idx++, startMs: st, endMs: en, text: txt));
        }
      } else {
        i++;
      }
    }
    if (cues.isNotEmpty) {
      for (int k = 0; k < cues.length - 1; k++) {
        if (cues[k + 1].startMs > cues[k].startMs &&
            cues[k].endMs > cues[k + 1].startMs) {
          cues[k].endMs = cues[k + 1].startMs;
        }
      }
      return cues;
    }
    for (final l in lines) {
      final t = l.trim();
      if (t.isEmpty ||
          t.toUpperCase() == 'WEBVTT' ||
          RegExp(r'^\d+$').hasMatch(t)) {
        continue;
      }
      cues.add(TimedCue(index: idx++, startMs: 0, endMs: 0, text: t));
    }
    return cues;
  }

  void _openMediaDialog() {
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final srtCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '▶️ إضافة درس / ملف SRT يدوياً',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: kBlue,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الدرس أو الفيديو',
                      filled: true,
                      fillColor: kBg,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: urlCtrl,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'رابط يوتيوب (لتحميل الصوت عبر yt-dlp)',
                      filled: true,
                      fillColor: kBg,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: srtCtrl,
                    maxLines: 6,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'نص الترجمة الموقّت (SRT أو VTT أو نص عادي)',
                      filled: true,
                      fillColor: kBg,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DuoButton(
                    label: 'حفظ الدرس',
                    icon: Icons.check,
                    color: kGreen,
                    shadowColor: kGreenDark,
                    onPressed: () {
                      final item = MediaSourceItem(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        title: titleCtrl.text.trim().isEmpty
                            ? 'درس ألماني'
                            : titleCtrl.text.trim(),
                        url: urlCtrl.text.trim(),
                        srtText: srtCtrl.text.trim(),
                        createdAtMs: DateTime.now().millisecondsSinceEpoch,
                      );
                      setState(() {
                        _mediaList.insert(0, item);
                        _mediaSubTab = 1;
                      });
                      LocalStore.saveMedia(_mediaList);
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _saveCueAsShadow(MediaSourceItem media, TimedCue cue) {
    final exists = _shadows.any(
      (s) => s.textDe.toLowerCase() == cue.text.toLowerCase(),
    );
    if (exists) return false;
    final item = ShadowSentenceItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      textDe: cue.text,
      mediaId: media.id,
      mediaTitle: media.title,
      audioPath: media.audioPath,
      startMs: cue.startMs,
      endMs: cue.endMs,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    setState(() {
      _shadows.insert(0, item);
    });
    LocalStore.saveShadows(_shadows);
    return true;
  }

  void _openShadowingReader(MediaSourceItem media) {
    final cues = _parseTimedCues(media.srtText);
    int activeIdx = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: kBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final currentCue = cues.isNotEmpty ? cues[activeIdx] : null;
          final canPlay = currentCue != null &&
              currentCue.hasTiming &&
              media.hasAudioFile;
          final isSaved = currentCue != null &&
              _shadows.any(
                (s) => s.textDe.toLowerCase() == currentCue.text.toLowerCase(),
              );
          return SafeArea(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.88,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '🎧 ${media.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: kBlue,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: kGold.withAlpha(35),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '⭐ ${_shadows.length}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: kGold,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _playbackRate =
                                    _playbackRate == 1.0 ? 0.75 : 1.0;
                              });
                              setModalState(() {});
                            },
                            child: Text(
                              _playbackRate == 1.0 ? '⚡ 1.0x' : '🐢 0.75x',
                              style: const TextStyle(
                                color: kGold,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white70),
                            onPressed: () {
                              _stopAudio();
                              Navigator.pop(ctx);
                            },
                          ),
                        ],
                      ),
                      const Text(
                        'اضغط على أي كلمة لإضافتها للبنك مع صوت الجملة، أو اضغط «حفظ الجملة»:',
                        style: TextStyle(fontSize: 12, color: Colors.white60),
                      ),
                      const SizedBox(height: 10),
                      if (currentCue == null)
                        const Expanded(
                          child: Center(
                            child: Text(
                              'لا يوجد نص ترجمة في هذا الدرس.',
                              style: TextStyle(color: Colors.white54),
                            ),
                          ),
                        )
                      else ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: kCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSaved ? kGreen : kBorder,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'جملة ${activeIdx + 1} / ${cues.length}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: kGold,
                                    ),
                                  ),
                                  if (currentCue.hasTiming)
                                    Text(
                                      '${_formatSrtTime(currentCue.startMs).substring(0, 8)} ➔ ${_formatSrtTime(currentCue.endMs).substring(0, 8)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: kGreen,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: currentCue.text
                                      .split(RegExp(r'\s+'))
                                      .map((rawWord) {
                                    final cleanWord = rawWord.replaceAll(
                                      RegExp(
                                        r'^[^A-Za-zÄÖÜäöüß]+|[^A-Za-zÄÖÜäöüß]+$',
                                      ),
                                      '',
                                    );
                                    final exists = cleanWord.isNotEmpty &&
                                        _vocab.any((v) =>
                                            v.lemma ==
                                                cleanWord.toLowerCase() ||
                                            v.displayForm
                                                .toLowerCase()
                                                .endsWith(
                                                  ' ${cleanWord.toLowerCase()}',
                                                ));
                                    return InkWell(
                                      onTap: cleanWord.length < 2
                                          ? null
                                          : () {
                                              Navigator.pop(ctx);
                                              _openImportDialog(
                                                prefillWord: cleanWord,
                                                prefillExample: currentCue.text,
                                                prefillMediaId: media.id,
                                                prefillAudioPath:
                                                    media.audioPath,
                                                prefillStartMs:
                                                    currentCue.startMs,
                                                prefillEndMs: currentCue.endMs,
                                              );
                                            },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: exists
                                              ? kGreen.withAlpha(45)
                                              : kBg,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: exists ? kGreen : kBorder,
                                          ),
                                        ),
                                        child: Text(
                                          rawWord,
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: exists ? kGreen : Colors.white,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: DuoButton(
                                      label: 'صوت أصلي',
                                      icon: Icons.volume_up,
                                      color: kGreen,
                                      shadowColor: kGreenDark,
                                      onPressed: canPlay
                                          ? () {
                                              _playAudioSegment(
                                                keyId:
                                                    'cue_${media.id}_$activeIdx',
                                                path: media.audioPath,
                                                startMs: currentCue.startMs,
                                                endMs: currentCue.endMs,
                                              );
                                              setModalState(() {});
                                            }
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: DuoButton(
                                      label: isSaved ? '✅ تم الحفظ' : 'حفظ الجملة',
                                      icon: isSaved
                                          ? Icons.check_circle
                                          : Icons.bookmark_add,
                                      color: isSaved ? kGreen : kGold,
                                      shadowColor:
                                          isSaved ? kGreenDark : kGoldDark,
                                      textColor:
                                          isSaved ? Colors.white : Colors.black,
                                      onPressed: () {
                                        _saveCueAsShadow(media, currentCue);
                                        setModalState(() {});
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  OutlinedButton(
                                    onPressed: activeIdx > 0
                                        ? () =>
                                            setModalState(() => activeIdx--)
                                        : null,
                                    child: const Text('السابق'),
                                  ),
                                  OutlinedButton(
                                    onPressed: activeIdx < cues.length - 1
                                        ? () =>
                                            setModalState(() => activeIdx++)
                                        : null,
                                    child: const Text('التالي'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.builder(
                            itemCount: cues.length,
                            itemBuilder: (_, idx) {
                              final isCurrent = idx == activeIdx;
                              return ListTile(
                                dense: true,
                                tileColor: isCurrent
                                    ? kBlue.withAlpha(35)
                                    : null,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                title: Text(
                                  cues[idx].text,
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isCurrent ? kBlue : Colors.white70,
                                  ),
                                ),
                                onTap: () =>
                                    setModalState(() => activeIdx = idx),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _startShadowPlaybackWithCountdown(ShadowSentenceItem s) {
    final durSec = max(2, ((s.endMs - s.startMs) / 1000).ceil());
    _playAudioSegment(
      keyId: 'sh_train_${s.id}',
      path: s.audioPath,
      startMs: s.startMs,
      endMs: s.endMs,
      onComplete: () {
        if (!mounted) return;
        setState(() => _shadowCountdownSec = durSec);
        _shadowCountdownTimer?.cancel();
        _shadowCountdownTimer = Timer.periodic(
          const Duration(seconds: 1),
          (t) {
            if (!mounted) {
              t.cancel();
              return;
            }
            if (_shadowCountdownSec <= 1) {
              t.cancel();
              setState(() => _shadowCountdownSec = 0);
              if (_shadowAutoLoop && _shadows.isNotEmpty) {
                final cur = _shadows[_shadowIdx % _shadows.length];
                if (cur.id == s.id) {
                  _startShadowPlaybackWithCountdown(cur);
                }
              }
            } else {
              setState(() => _shadowCountdownSec--);
            }
          },
        );
      },
    );
  }

  void _rateShadow(ShadowSentenceItem s, int rating) {
    _shadowCountdownTimer?.cancel();
    _stopAudio();
    final days = rating == 0 ? 1 : (rating == 1 ? 3 : max(5, (s.reps + 1) * 3));
    setState(() {
      s.reps = rating == 0 ? max(0, s.reps - 1) : s.reps + 1;
      s.nextReviewMs =
          DateTime.now().add(Duration(days: days)).millisecondsSinceEpoch;
      _shadowIdx = (_shadowIdx + 1) % max(1, _shadows.length);
      _shadowCountdownSec = 0;
    });
    _addXp(rating == 0 ? 2 : (rating == 1 ? 5 : 10));
    LocalStore.saveShadows(_shadows);
  }

  Widget _buildShadowTrainerView() {
    if (_shadows.isEmpty) {
      return const Center(
        child: Text(
          '🎧 لا توجد جمل شادوينغ بعد\nاضغط «⭐ للشادوينغ» بجانب أي مثال في البنك أو احفظ جملة من يوتيوب',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    final s = _shadows[_shadowIdx % _shadows.length];
    final isPlaying = _playingKey == 'sh_train_${s.id}';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final r in [0.75, 1.0, 1.25])
                ChoiceChip(
                  showCheckmark: false,
                  label: Text('${r}x'),
                  selected: _playbackRate == r,
                  onSelected: (_) => setState(() => _playbackRate = r),
                ),
              FilterChip(
                showCheckmark: false,
                label: const Text('إخفاء الألماني'),
                selected: _shadowHideDe,
                onSelected: (v) => setState(() => _shadowHideDe = v),
              ),
              FilterChip(
                showCheckmark: false,
                label: const Text('إخفاء العربي'),
                selected: _shadowHideAr,
                onSelected: (v) => setState(() => _shadowHideAr = v),
              ),
              FilterChip(
                showCheckmark: false,
                label: const Text('تكرار تلقائي 🔁'),
                selected: _shadowAutoLoop,
                onSelected: (v) => setState(() => _shadowAutoLoop = v),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _shadowCountdownSec > 0 ? kGold : kBorder,
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'جملة ${(_shadowIdx % _shadows.length) + 1} / ${_shadows.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: kBlue,
                      ),
                    ),
                    if (_shadowCountdownSec > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kGold.withAlpha(40),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '🎙️ دورك ردّد الآن: $_shadowCountdownSec ث',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: kGold,
                          ),
                        ),
                      )
                    else
                      Text(
                        'تكرارات: ${s.reps}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!_shadowHideDe)
                  Text(
                    s.textDe,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  )
                else
                  const Text(
                    '🎧 استمع جيداً وحاول الفهم قبل إظهار النص',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.white54),
                  ),
                if (!_shadowHideAr && s.textAr.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    s.textAr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, color: kGold),
                  ),
                ],
                const SizedBox(height: 16),
                DuoButton(
                  label: isPlaying
                      ? 'إيقاف الصوت'
                      : (s.hasAudio ? 'استماع وترديد (Shadowing)' : 'بلا ملف صوتي'),
                  icon: isPlaying ? Icons.stop : Icons.volume_up,
                  color: isPlaying ? kRed : kGreen,
                  shadowColor: isPlaying ? kRedDark : kGreenDark,
                  onPressed: s.hasAudio
                      ? () => _startShadowPlaybackWithCountdown(s)
                      : null,
                ),
                if (s.hasAudio) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: kBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'ضبط التوقيت: ${(s.startMs / 1000).toStringAsFixed(1)}s ➔ ${(s.endMs / 1000).toStringAsFixed(1)}s',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white60,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  s.startMs = max(0, s.startMs - 200);
                                });
                                LocalStore.saveShadows(_shadows);
                              },
                              child: const Text('بداية -0.2s', style: TextStyle(fontSize: 11)),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  if (s.startMs + 200 < s.endMs) {
                                    s.startMs += 200;
                                  }
                                });
                                LocalStore.saveShadows(_shadows);
                              },
                              child: const Text('بداية +0.2s', style: TextStyle(fontSize: 11)),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  if (s.endMs - 200 > s.startMs) {
                                    s.endMs -= 200;
                                  }
                                });
                                LocalStore.saveShadows(_shadows);
                              },
                              child: const Text('نهاية -0.2s', style: TextStyle(fontSize: 11)),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  s.endMs += 200;
                                });
                                LocalStore.saveShadows(_shadows);
                              },
                              child: const Text('نهاية +0.2s', style: TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DuoButton(
                  label: 'صعب',
                  color: kRed,
                  shadowColor: kRedDark,
                  onPressed: () => _rateShadow(s, 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DuoButton(
                  label: 'جيد',
                  color: kBlue,
                  shadowColor: kBlueDark,
                  onPressed: () => _rateShadow(s, 1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DuoButton(
                  label: 'متقَن',
                  color: kGreen,
                  shadowColor: kGreenDark,
                  onPressed: () => _rateShadow(s, 2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSavedShadowsSection() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: const Center(child: Text('🎙️ تدريب Shadowing')),
                  selected: _shadowTrainMode,
                  onSelected: (_) => setState(() => _shadowTrainMode = true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: Center(child: Text('📋 القائمة (${_shadows.length})')),
                  selected: !_shadowTrainMode,
                  onSelected: (_) => setState(() => _shadowTrainMode = false),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _shadowTrainMode
              ? _buildShadowTrainerView()
              : (_shadows.isEmpty
                  ? const Center(
                      child: Text(
                        '🎧 لا توجد جمل محفوظة بعد',
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _shadows.length,
                      itemBuilder: (_, i) {
                        final s = _shadows[i];
                        final isPlaying = _playingKey == 'sh_${s.id}';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: kCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: kBorder, width: 1.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                s.textDe,
                                textDirection: TextDirection.ltr,
                                textAlign: TextAlign.left,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              if (s.textAr.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  s.textAr,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: kGold,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: DuoButton(
                                      label: isPlaying
                                          ? 'إيقاف'
                                          : (s.hasAudio ? 'استماع' : 'بلا صوت'),
                                      icon: isPlaying
                                          ? Icons.stop
                                          : Icons.volume_up,
                                      color: isPlaying ? kRed : kGreen,
                                      shadowColor:
                                          isPlaying ? kRedDark : kGreenDark,
                                      verticalPadding: 8,
                                      fontSize: 12,
                                      onPressed: s.hasAudio
                                          ? () => _playAudioSegment(
                                                keyId: 'sh_${s.id}',
                                                path: s.audioPath,
                                                startMs: s.startMs,
                                                endMs: s.endMs,
                                              )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () {
                                      setState(() {
                                        _shadowIdx = i;
                                        _shadowTrainMode = true;
                                      });
                                    },
                                    child: const Text(
                                      'تدرّب عليها',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: kRed,
                                    ),
                                    onPressed: () {
                                      setState(() => _shadows.remove(s));
                                      LocalStore.saveShadows(_shadows);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    )),
        ),
      ],
    );
  }

  Widget _buildMediaTab() {
    if (_mediaSubTab == 0 && _webCtrl == null && _webError == null) {
      _ensureWebViewInit();
    }
    final ctrl = _webCtrl;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: const Center(
                    child: Text('يوتيوب', style: TextStyle(fontSize: 12)),
                  ),
                  selected: _mediaSubTab == 0,
                  onSelected: (_) {
                    setState(() {
                      _mediaSubTab = 0;
                      _ensureWebViewInit();
                    });
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: Center(
                    child: Text(
                      'الدروس (${_mediaList.length})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  selected: _mediaSubTab == 1,
                  onSelected: (_) => setState(() => _mediaSubTab = 1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: Center(
                    child: Text(
                      'شادوينغ (${_shadows.length})',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  selected: _mediaSubTab == 2,
                  onSelected: (_) => setState(() => _mediaSubTab = 2),
                ),
              ),
              const SizedBox(width: 6),
              FloatingActionButton.small(
                backgroundColor: kBlue,
                foregroundColor: Colors.white,
                onPressed: _openMediaDialog,
                child: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        if (_mediaSubTab == 0) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'رجوع',
                  icon: const Icon(Icons.arrow_back, size: 19),
                  onPressed: ctrl == null
                      ? null
                      : () async {
                          if (await ctrl.canGoBack()) {
                            await ctrl.goBack();
                          }
                        },
                ),
                Expanded(
                  child: DuoButton(
                    label: _dualSubEnabled ? 'ثنائية: ON' : 'ترجمة ثنائية',
                    icon: Icons.translate,
                    color: _dualSubEnabled ? kPurple : kCard,
                    shadowColor: _dualSubEnabled ? kPurpleDark : kBorder,
                    textColor: _dualSubEnabled ? Colors.black : Colors.white,
                    verticalPadding: 9,
                    fontSize: 11,
                    onPressed: ctrl == null ? null : _toggleLiveDualSubtitles,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: DuoButton(
                    label: _webExtracting ? 'يسحب...' : 'سحب السكربت',
                    icon: Icons.subtitles,
                    color: kGreen,
                    shadowColor: kGreenDark,
                    verticalPadding: 9,
                    fontSize: 11,
                    onPressed: (_webExtracting || ctrl == null)
                        ? null
                        : _extractCaptionsFromWebView,
                  ),
                ),
              ],
            ),
          ),
          if (_dualSubEnabled)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(10, 0, 10, 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kPurple, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 2,
                            children: (_liveSubDe.isEmpty
                                    ? '—'
                                    : _liveSubDe)
                                .split(RegExp(r'\s+'))
                                .map((w) {
                              final clean = w.replaceAll(
                                RegExp(r'^[^A-Za-zÄÖÜäöüß]+|[^A-Za-zÄÖÜäöüß]+$'),
                                '',
                              );
                              return InkWell(
                                onTap: clean.length < 2
                                    ? null
                                    : () => _openImportDialog(
                                          prefillWord: clean,
                                          prefillExample: _liveSubDe,
                                        ),
                                child: Text(
                                  '$w ',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 30,
                          minHeight: 30,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: _dualHideAr ? 'إظهار العربي' : 'إخفاء العربي',
                        icon: Icon(
                          _dualHideAr
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 18,
                          color: kGold,
                        ),
                        onPressed: () =>
                            setState(() => _dualHideAr = !_dualHideAr),
                      ),
                    ],
                  ),
                  if (!_dualHideAr && _liveSubAr.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      _liveSubAr,
                      style: const TextStyle(fontSize: 12, color: kGold),
                    ),
                  ],
                ],
              ),
            ),
          Expanded(
            child: ctrl != null
                ? WebViewWidget(controller: ctrl)
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _webError ?? 'المتصفح غير جاهز بعد.',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 12),
                        DuoButton(
                          label: 'إعادة المحاولة',
                          color: kBlue,
                          shadowColor: kBlueDark,
                          onPressed: () {
                            setState(() {
                              _webError = null;
                              _ensureWebViewInit();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
          ),
        ] else if (_mediaSubTab == 2)
          Expanded(child: _buildSavedShadowsSection())
        else
          Expanded(
            child: _mediaList.isEmpty
                ? const Center(
                    child: Text(
                      '📚 لا توجد دروس محفوظة بعد\nشغّل فيديو في يوتيوب واضغط سحب السكربت، أو اضغط + للصق SRT',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _mediaList.length,
                    itemBuilder: (_, i) {
                      final m = _mediaList[i];
                      final isDownloading = _downloadingMediaId == m.id;
                      final hasAudio = m.hasAudioFile;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: kCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: hasAudio ? kGreen : kBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    m.title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: hasAudio
                                        ? kGreen.withAlpha(40)
                                        : kBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    hasAudio ? '🔊 صوت أوفلاين' : '🔇 بلا صوت',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: hasAudio ? kGreen : Colors.white54,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: DuoButton(
                                    label: isDownloading
                                        ? 'يحمل yt-dlp...'
                                        : 'تحميل الصوت (yt-dlp)',
                                    icon: Icons.download,
                                    color: kBg,
                                    shadowColor: kBorder,
                                    verticalPadding: 9,
                                    fontSize: 11,
                                    onPressed: isDownloading
                                        ? null
                                        : () => _downloadYoutubeAudio(m),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DuoButton(
                                    label: 'إرفاق من الهاتف',
                                    icon: Icons.folder_open,
                                    color: kBg,
                                    shadowColor: kBorder,
                                    verticalPadding: 9,
                                    fontSize: 11,
                                    onPressed: () => _attachLocalAudio(m),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: DuoButton(
                                    label: _apiBusy
                                        ? 'يحلل...'
                                        : 'تحليل شامل 100% (API)',
                                    icon: Icons.bolt,
                                    color: kBlue,
                                    shadowColor: kBlueDark,
                                    verticalPadding: 10,
                                    fontSize: 11,
                                    onPressed: _apiBusy
                                        ? null
                                        : () => _analyzeViaGeminiApi(m),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DuoButton(
                                    label: 'نسخ لجيميناي',
                                    icon: Icons.auto_awesome,
                                    color: kPurple,
                                    shadowColor: kPurpleDark,
                                    textColor: Colors.black,
                                    verticalPadding: 10,
                                    fontSize: 11,
                                    onPressed: () => _sendToGeminiBridge(m),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: DuoButton(
                                    label: 'قارئ السكربت وحفظ الجمل',
                                    icon: Icons.headphones,
                                    color: kGreen,
                                    shadowColor: kGreenDark,
                                    verticalPadding: 10,
                                    fontSize: 12,
                                    onPressed: () => _openShadowingReader(m),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                    color: kRed,
                                  ),
                                  onPressed: () {
                                    setState(() => _mediaList.remove(m));
                                    LocalStore.saveMedia(_mediaList);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
      ],
    );
  }

  String _rankForXp(int xp) {
    if (xp >= 2000) return 'S-Rank • Shadow Monarch';
    if (xp >= 1200) return 'A-Rank Hunter';
    if (xp >= 700) return 'B-Rank Hunter';
    if (xp >= 350) return 'C-Rank Hunter';
    if (xp >= 120) return 'D-Rank Hunter';
    return 'E-Rank Hunter';
  }

  void _launchTrainingFromNode({required String level, bool medical = false}) {
    setState(() {
      _filterMedicalOnly = medical;
      _trainingLevelFilter = level;
      _dueOnlyTraining = false;
      _cardIndex = 0;
      _showAnswer = false;
      _selectedAnswer = null;
      _tabIndex = 1;
    });
    _prepareTrainingRound();
  }

  Widget _buildMapTab() {
    final total = _vocab.length;
    final dueCount = _vocab.where((v) => v.isDue).length;
    final masteredCount = _vocab.where((v) => v.isMastered).length;
    final levelNum = (_xp ~/ 100) + 1;
    final xpInLevel = _xp % 100;
    final rank = _rankForXp(_xp);

    final nodes = [
      {'key': 'A1', 'title': 'Goethe A1', 'medical': false, 'align': 0.0},
      {'key': 'A2', 'title': 'Goethe A2', 'medical': false, 'align': 0.45},
      {'key': 'B1', 'title': 'Goethe B1', 'medical': false, 'align': -0.45},
      {'key': 'B2', 'title': 'Goethe B2', 'medical': false, 'align': 0.45},
      {'key': 'C1', 'title': 'Goethe C1', 'medical': false, 'align': -0.45},
      {'key': 'MED', 'title': 'الطبي FSP', 'medical': true, 'align': 0.0},
    ];

    int activeNodeIdx = 3;
    for (int i = 0; i < nodes.length; i++) {
      final isMed = nodes[i]['medical'] as bool;
      final key = nodes[i]['key'] as String;
      final list = isMed
          ? _vocab.where((v) => v.domain == 'medical')
          : _vocab.where((v) => v.domain != 'medical' && v.level == key);
      if (list.any((v) => v.isDue)) {
        activeNodeIdx = i;
        break;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder, width: 1.5),
          ),
          child: Row(
            children: [
              HunterAvatarWidget(xp: _xp),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'المستوى $levelNum',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: kGold.withAlpha(35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '⚡ $_xp XP',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: kGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rank,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: kPurple,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: xpInLevel / 100.0,
                        backgroundColor: kBg,
                        valueColor: const AlwaysStoppedAnimation<Color>(kGreen),
                        minHeight: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'المتبقي للتطور القادم: ${100 - xpInLevel} XP',
                      style: const TextStyle(fontSize: 11, color: Colors.white60),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _statCard('إجمالي', '$total', kBlue),
            const SizedBox(width: 8),
            _statCard('للمراجعة', '$dueCount', kGold),
            const SizedBox(width: 8),
            _statCard('متقَنة', '$masteredCount', kGreen),
          ],
        ),
        const SizedBox(height: 20),
        const Center(
          child: Text(
            'مسار الصيّاد • اضغط على أي مرحلة للتدريب',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.white70,
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (int i = 0; i < nodes.length; i++)
          _buildWindingNode(
            keyName: nodes[i]['key'] as String,
            title: nodes[i]['title'] as String,
            isMedical: nodes[i]['medical'] as bool,
            alignX: nodes[i]['align'] as double,
            isActive: i == activeNodeIdx,
          ),
      ],
    );
  }

  Widget _buildWindingNode({
    required String keyName,
    required String title,
    required bool isMedical,
    required double alignX,
    required bool isActive,
  }) {
    final items = isMedical
        ? _vocab.where((v) => v.domain == 'medical').toList()
        : _vocab
            .where((v) => v.domain != 'medical' && v.level == keyName)
            .toList();
    final mastered = items.where((v) => v.isMastered).length;
    final due = items.where((v) => v.isDue).length;
    final ratio = items.isEmpty ? 0.0 : mastered / items.length;
    final nodeColor = isMedical
        ? kPurple
        : (isActive ? kGreen : (items.isNotEmpty ? kBlue : const Color(0xFF2B3E47)));
    final shadowColor = isMedical
        ? kPurpleDark
        : (isActive ? kGreenDark : (items.isNotEmpty ? kBlueDark : kBg));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Align(
        alignment: Alignment(alignX, 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (isActive) ...[
              const SystemBotWidget(mood: 'idle', size: 52),
              const SizedBox(width: 10),
            ],
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isActive)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: kCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kGreen, width: 1.5),
                    ),
                    child: const Text(
                      'ابدأ الآن',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: kGreen,
                      ),
                    ),
                  ),
                GestureDetector(
                  onTap: () => _launchTrainingFromNode(
                    level: isMedical ? 'ALL' : keyName,
                    medical: isMedical,
                  ),
                  child: SizedBox(
                    width: 86,
                    height: 86,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 84,
                          height: 84,
                          child: CircularProgressIndicator(
                            value: ratio,
                            strokeWidth: 6,
                            backgroundColor: kBorder,
                            valueColor: AlwaysStoppedAnimation<Color>(nodeColor),
                          ),
                        ),
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: nodeColor,
                            border: Border(
                              bottom: BorderSide(color: shadowColor, width: 5),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              isMedical ? '🩺' : keyName,
                              style: TextStyle(
                                fontSize: isMedical ? 24 : 20,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${items.length} كلمة • مستحق $due',
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder, width: 1.5),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStyledGermanWord(VocabItem item, {double fontSize = 18}) {
    final art = item.article;
    if (art == null) {
      return Text(
        item.displayForm,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }
    final artColor = art == 'der' ? kBlue : (art == 'die' ? kPink : kGreen);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          children: [
            TextSpan(
              text: '$art ',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w900,
                color: artColor,
              ),
            ),
            TextSpan(
              text: item.nounWithoutArticle,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrainingTab() {
    final pool = _trainingPool;
    final progress =
        pool.isEmpty ? 0.0 : ((_cardIndex % pool.length) + 1) / pool.length;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: kCard,
              valueColor: const AlwaysStoppedAnimation<Color>(kGreen),
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: const Center(child: Text('SRS')),
                  selected: _trainingMode == 0,
                  onSelected: (_) {
                    setState(() {
                      _trainingMode = 0;
                      _showAnswer = false;
                      _selectedAnswer = null;
                    });
                    _prepareTrainingRound();
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: const Center(child: Text('اختيار')),
                  selected: _trainingMode == 1,
                  onSelected: (_) {
                    setState(() {
                      _trainingMode = 1;
                      _showAnswer = false;
                      _selectedAnswer = null;
                    });
                    _prepareTrainingRound();
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: const Center(child: Text('الأداة')),
                  selected: _trainingMode == 2,
                  onSelected: (_) {
                    setState(() {
                      _trainingMode = 2;
                      _showAnswer = false;
                      _selectedAnswer = null;
                    });
                    _prepareTrainingRound();
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: const Center(child: Text('توصيل')),
                  selected: _trainingMode == 3,
                  onSelected: (_) {
                    setState(() {
                      _trainingMode = 3;
                      _showAnswer = false;
                      _selectedAnswer = null;
                    });
                    _prepareTrainingRound();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  showCheckmark: false,
                  label: const Text('طبي فقط 🩺'),
                  selected: _filterMedicalOnly,
                  onSelected: (v) {
                    setState(() {
                      _filterMedicalOnly = v;
                      _cardIndex = 0;
                      _showAnswer = false;
                      _selectedAnswer = null;
                    });
                    _prepareTrainingRound();
                  },
                ),
                const SizedBox(width: 6),
                FilterChip(
                  showCheckmark: false,
                  label: const Text('المستحق ⏰'),
                  selected: _dueOnlyTraining,
                  onSelected: (v) {
                    setState(() {
                      _dueOnlyTraining = v;
                      _cardIndex = 0;
                      _showAnswer = false;
                      _selectedAnswer = null;
                    });
                    _prepareTrainingRound();
                  },
                ),
                const SizedBox(width: 6),
                for (final lvl in ['ALL', 'A1', 'A2', 'B1', 'B2', 'C1']) ...[
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(lvl == 'ALL' ? 'الكل' : lvl),
                    selected: _trainingLevelFilter == lvl,
                    onSelected: (_) {
                      setState(() {
                        _trainingLevelFilter = lvl;
                        _cardIndex = 0;
                        _showAnswer = false;
                        _selectedAnswer = null;
                      });
                      _prepareTrainingRound();
                    },
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kBorder),
            ),
            child: Row(
              children: [
                SystemBotWidget(mood: _botMood, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _botMessage,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: pool.isEmpty
                ? Center(
                    child: Text(
                      _trainingMode == 2
                          ? 'لا توجد أسماء تبدأ بـ der / die / das في هذه الفئة.'
                          : 'لا توجد كلمات مطابقة لخيارات التدريب الحالية.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white60),
                    ),
                  )
                : _trainingMode == 0
                    ? _buildSrsCard(pool[_cardIndex % pool.length])
                    : _trainingMode == 1
                        ? _buildQuizCard(pool[_cardIndex % pool.length])
                        : _trainingMode == 2
                            ? _buildArticleCard(pool[_cardIndex % pool.length])
                            : _buildMatchCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildSrsCard(VocabItem item) {
    final isPlaying = _playingKey == 'srs_${item.id}';
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: GestureDetector(
              onTap: () => setState(() => _showAnswer = !_showAnswer),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: kBorder, width: 2),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${item.level} • ${item.type}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: kBlue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildStyledGermanWord(item, fontSize: 24),
                      if (_showAnswer) ...[
                        const SizedBox(height: 18),
                        const Divider(color: kBorder),
                        const SizedBox(height: 12),
                        Text(
                          item.translationAr.isEmpty ? '—' : item.translationAr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: kGold,
                          ),
                        ),
                        if (item.medicalLay.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            '🩺 ↔ ${item.medicalLay}',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 14,
                              color: kPurple,
                            ),
                          ),
                        ],
                        if (item.exampleDe.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: kBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  item.exampleDe,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                                if (item.exampleAr.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    item.exampleAr,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white60,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              if (item.hasAudio) ...[
                                Expanded(
                                  child: DuoButton(
                                    label: isPlaying ? 'إيقاف' : 'صوت أصلي',
                                    icon: isPlaying
                                        ? Icons.stop
                                        : Icons.volume_up,
                                    color: isPlaying ? kRed : kGreen,
                                    shadowColor:
                                        isPlaying ? kRedDark : kGreenDark,
                                    verticalPadding: 9,
                                    fontSize: 12,
                                    onPressed: () => _playAudioSegment(
                                      keyId: 'srs_${item.id}',
                                      path: item.audioPath,
                                      startMs: item.audioStartMs,
                                      endMs: item.audioEndMs,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: DuoButton(
                                  label: '⭐ للشادوينغ',
                                  icon: Icons.bookmark_add,
                                  color: kGold,
                                  shadowColor: kGoldDark,
                                  textColor: Colors.black,
                                  verticalPadding: 9,
                                  fontSize: 12,
                                  onPressed: () =>
                                      _saveVocabExampleAsShadow(item),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ] else ...[
                        const SizedBox(height: 36),
                        const Text(
                          'اضغط على البطاقة لإظهار المعنى',
                          style: TextStyle(fontSize: 13, color: Colors.white38),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_showAnswer)
          Row(
            children: [
              Expanded(
                child: DuoButton(
                  label: 'صعب',
                  color: kRed,
                  shadowColor: kRedDark,
                  onPressed: () => _rateCard(item, 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DuoButton(
                  label: 'جيد',
                  color: kBlue,
                  shadowColor: kBlueDark,
                  onPressed: () => _rateCard(item, 1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DuoButton(
                  label: 'سهل',
                  color: kGreen,
                  shadowColor: kGreenDark,
                  onPressed: () => _rateCard(item, 2),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildQuizCard(VocabItem item) {
    final correct = item.translationAr.isEmpty ? '—' : item.translationAr;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kBorder, width: 2),
            ),
            child: _buildStyledGermanWord(item, fontSize: 22),
          ),
          const SizedBox(height: 14),
          for (final opt in _quizOptions) ...[
            DuoButton(
              label: opt,
              color: _selectedAnswer == null
                  ? kCard
                  : (opt == correct
                      ? kGreen
                      : (opt == _selectedAnswer ? kRed : kCard)),
              shadowColor: _selectedAnswer == null
                  ? kBorder
                  : (opt == correct
                      ? kGreenDark
                      : (opt == _selectedAnswer ? kRedDark : kBorder)),
              onPressed: _selectedAnswer != null
                  ? null
                  : () {
                      setState(() => _selectedAnswer = opt);
                      if (opt == correct) {
                        _addXp(5);
                        _setBotReaction('happy', 'إجابة صحيحة! (+5 XP)');
                      } else {
                        _setBotReaction('oops', 'الإجابة الصحيحة: $correct');
                      }
                    },
            ),
            const SizedBox(height: 8),
          ],
          if (_selectedAnswer != null) ...[
            const SizedBox(height: 6),
            DuoButton(
              label: 'الكلمة التالية',
              icon: Icons.arrow_back,
              color: kBlue,
              shadowColor: kBlueDark,
              onPressed: () {
                setState(() {
                  _selectedAnswer = null;
                  _cardIndex++;
                });
                _prepareTrainingRound();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildArticleCard(VocabItem item) {
    final correct = item.article ?? '';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder, width: 2),
          ),
          child: Column(
            children: [
              Text(
                item.nounWithoutArticle,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.translationAr,
                style: const TextStyle(fontSize: 16, color: kGold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            {'a': 'der', 'c': kBlue, 's': kBlueDark},
            {'a': 'die', 'c': kPink, 's': kRedDark},
            {'a': 'das', 'c': kGreen, 's': kGreenDark},
          ].map((entry) {
            final art = entry['a'] as String;
            Color bg = kCard;
            Color sh = kBorder;
            if (_selectedAnswer != null) {
              if (art == correct) {
                bg = entry['c'] as Color;
                sh = entry['s'] as Color;
              } else if (art == _selectedAnswer) {
                bg = kRed;
                sh = kRedDark;
              }
            }
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: DuoButton(
                  label: art,
                  color: bg,
                  shadowColor: sh,
                  fontSize: 18,
                  verticalPadding: 14,
                  onPressed: _selectedAnswer != null
                      ? null
                      : () {
                          setState(() => _selectedAnswer = art);
                          if (art == correct) {
                            _addXp(5);
                            _setBotReaction('happy', 'أداة صحيحة! (+5 XP)');
                          } else {
                            _setBotReaction('oops', 'الأداة الصحيحة هي: $correct');
                          }
                        },
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        if (_selectedAnswer != null)
          DuoButton(
            label: 'الاسم التالي',
            color: kBlue,
            shadowColor: kBlueDark,
            onPressed: () {
              setState(() {
                _selectedAnswer = null;
                _cardIndex++;
              });
            },
          ),
      ],
    );
  }

  Widget _buildMatchCard() {
    if (_matchPool.isEmpty) {
      return const Center(child: Text('أضف كلمات لها ترجمة لبدء التوصيل'));
    }
    final allDone = _matchedIds.length == _matchPool.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_wrongPairNote != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _wrongPairNote!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kRed, fontSize: 13),
            ),
          ),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: ListView(
                  children: _matchPool.map((v) {
                    final done = _matchedIds.contains(v.id);
                    final picked = _pickedDeId == v.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DuoButton(
                        label: v.displayForm,
                        color: done
                            ? kGreen.withAlpha(60)
                            : (picked ? kBlue : kCard),
                        shadowColor: done
                            ? kBg
                            : (picked ? kBlueDark : kBorder),
                        onPressed: done
                            ? null
                            : () {
                                setState(() {
                                  _pickedDeId = v.id;
                                  _wrongPairNote = null;
                                });
                                _evaluateMatchSelection();
                              },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ListView(
                  children: _matchPool.map((v) {
                    final done = _matchedIds.contains(v.id);
                    final picked = _pickedArId == v.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DuoButton(
                        label: v.translationAr,
                        color: done
                            ? kGreen.withAlpha(60)
                            : (picked ? kGold : kCard),
                        shadowColor: done
                            ? kBg
                            : (picked ? kGoldDark : kBorder),
                        textColor: picked ? Colors.black : Colors.white,
                        onPressed: done
                            ? null
                            : () {
                                setState(() {
                                  _pickedArId = v.id;
                                  _wrongPairNote = null;
                                });
                                _evaluateMatchSelection();
                              },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        if (allDone)
          DuoButton(
            label: '🎉 أحسنت! جولة جديدة',
            color: kGreen,
            shadowColor: kGreenDark,
            onPressed: () => setState(() => _prepareTrainingRound()),
          ),
      ],
    );
  }

  Widget _buildVocabList({required bool medicalOnly}) {
    final q = (medicalOnly ? _medSearch : _searchQuery).toLowerCase();
    final filtered = _vocab.where((v) {
      final domOk =
          medicalOnly ? v.domain == 'medical' : v.domain != 'medical';
      final lvlOk = _levelFilter == 'ALL' || v.level == _levelFilter;
      final typeOk = _typeFilter == 'ALL' || v.type == _typeFilter;
      final dueOk = !_dueOnlyFilter || v.isDue;
      final qOk = q.isEmpty ||
          v.displayForm.toLowerCase().contains(q) ||
          v.translationAr.toLowerCase().contains(q);
      return domOk && lvlOk && typeOk && dueOk && qOk;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(
                    () => medicalOnly ? _medSearch = val : _searchQuery = val,
                  ),
                  decoration: InputDecoration(
                    hintText: medicalOnly
                        ? 'بحث في المصطلحات الطبية...'
                        : 'بحث في البنك العام...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: kCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton.small(
                backgroundColor: medicalOnly ? kPurple : kGreen,
                foregroundColor: Colors.white,
                onPressed: () =>
                    _openImportDialog(defaultMedical: medicalOnly),
                child: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              FilterChip(
                showCheckmark: false,
                label: const Text('للمراجعة ⏰'),
                selected: _dueOnlyFilter,
                onSelected: (v) => setState(() => _dueOnlyFilter = v),
              ),
              const SizedBox(width: 6),
              for (final lvl in ['ALL', 'A1', 'A2', 'B1', 'B2', 'C1']) ...[
                ChoiceChip(
                  showCheckmark: false,
                  label: Text(lvl == 'ALL' ? 'الكل' : lvl),
                  selected: _levelFilter == lvl,
                  onSelected: (_) => setState(() => _levelFilter = lvl),
                ),
                const SizedBox(width: 6),
              ],
              for (final tp in ['ALL', ...kWordTypes]) ...[
                ChoiceChip(
                  showCheckmark: false,
                  label: Text(tp == 'ALL' ? 'كل التصنيفات' : tp),
                  selected: _typeFilter == tp,
                  onSelected: (_) => setState(() => _typeFilter = tp),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    medicalOnly
                        ? '🩺 لا توجد مصطلحات طبية مطابقة\nاضغط + للاستيراد أو الإضافة اليدوية'
                        : '📚 لا توجد كلمات مطابقة\nاضغط + للاستيراد أو الإضافة اليدوية',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white54),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final v = filtered[i];
                    final isPlaying = _playingKey == 'voc_${v.id}';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: medicalOnly ? kPurple.withAlpha(90) : kBorder,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: kBg,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${v.level} • ${v.type}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: kBlue,
                                  ),
                                ),
                              ),
                              if (v.isDue) ...[
                                const SizedBox(width: 6),
                                const Text(
                                  '⏰ مستحق',
                                  style: TextStyle(fontSize: 11, color: kGold),
                                ),
                              ],
                              const Spacer(),
                              Text(
                                '🔁 ×${v.occurrences}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white60,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _buildStyledGermanWord(v, fontSize: 18),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            v.translationAr.isEmpty ? '—' : v.translationAr,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: kGold,
                            ),
                          ),
                          if (v.medicalLay.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '🩺 ↔ ${v.medicalLay}',
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: kPurple,
                                ),
                              ),
                            ),
                          ],
                          if (v.exampleDe.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: kBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          v.exampleDe,
                                          textDirection: TextDirection.ltr,
                                          textAlign: TextAlign.left,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        constraints: const BoxConstraints(
                                          minWidth: 34,
                                          minHeight: 34,
                                        ),
                                        padding: EdgeInsets.zero,
                                        tooltip: 'حفظ المثال للشادوينغ',
                                        icon: const Icon(
                                          Icons.bookmark_add_outlined,
                                          color: kGold,
                                          size: 20,
                                        ),
                                        onPressed: () =>
                                            _saveVocabExampleAsShadow(v),
                                      ),
                                      if (v.hasAudio)
                                        Container(
                                          margin: const EdgeInsets.only(right: 4),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isPlaying ? kRed : kGreen,
                                          ),
                                          child: IconButton(
                                            constraints: const BoxConstraints(
                                              minWidth: 34,
                                              minHeight: 34,
                                            ),
                                            padding: EdgeInsets.zero,
                                            tooltip: 'سماع المثال بالصوت الأصلي',
                                            icon: Icon(
                                              isPlaying
                                                  ? Icons.stop
                                                  : Icons.volume_up,
                                              color: Colors.white,
                                              size: 19,
                                            ),
                                            onPressed: () => _playAudioSegment(
                                              keyId: 'voc_${v.id}',
                                              path: v.audioPath,
                                              startMs: v.audioStartMs,
                                              endMs: v.audioEndMs,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (v.exampleAr.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      v.exampleAr,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.white54,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: kRed,
                                    ),
                                    onPressed: () => _deleteItem(v),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                      color: kBlue,
                                    ),
                                    onPressed: () =>
                                        _openImportDialog(editTarget: v),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () => _toggleDomain(v),
                                child: Text(
                                  medicalOnly ? '📚 نقل للعام' : '🩺 نقل للطبي',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: kBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final genCount = _vocab.where((v) => v.domain != 'medical').length;
    final medCount = _vocab.where((v) => v.domain == 'medical').length;

    final pages = [
      _buildMapTab(),
      _buildTrainingTab(),
      _buildVocabList(medicalOnly: true),
      _buildMediaTab(),
      _buildVocabList(medicalOnly: false),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: Text(
          _storageOk ? 'THE SYSTEM • v9' : 'THE SYSTEM • وضع الذاكرة',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: kGreen,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'إعدادات Gemini API و cookies',
            icon: Icon(
              Icons.settings,
              color: _apiKey.isNotEmpty ? kGreen : Colors.white70,
            ),
            onPressed: _openApiSettingsDialog,
          ),
          IconButton(
            tooltip: 'نسخ احتياطي شامل واستعادة (.zip)',
            icon: const Icon(Icons.save_alt, color: kGold),
            onPressed: _openBackupSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_chunkProgressText.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: const Color(0xFF1E3A5F),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: kGreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _chunkProgressText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_detectedClipJson != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: const Color(0xFF2E1065),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '✨ تم اكتشاف ملف JSON جاهز في الحافظة!',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: kGold,
                      ),
                    ),
                  ),
                  DuoButton(
                    label: 'استيراد الكل',
                    color: kGreen,
                    shadowColor: kGreenDark,
                    verticalPadding: 6,
                    fontSize: 11,
                    onPressed: () {
                      final raw = _detectedClipJson!;
                      final res = _analyzeOrImport(
                        raw,
                        commit: true,
                        linkedMediaId: _activeBridgeMedia?.id ?? '',
                        linkedAudioPath: _activeBridgeMedia?.audioPath ?? '',
                        linkedMediaTitle: _activeBridgeMedia?.title ?? '',
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('⚡ $res')),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Colors.white60),
                    onPressed: () {
                      setState(() {
                        _lastDismissedClip = _detectedClipJson ?? '';
                        _detectedClipJson = null;
                      });
                    },
                  ),
                ],
              ),
            ),
          Expanded(child: pages[_tabIndex]),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: kBorder, width: 1.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tabIndex,
          onTap: (i) {
            setState(() {
              _tabIndex = i;
              if (i == 1) {
                _showAnswer = false;
                _selectedAnswer = null;
                _prepareTrainingRound();
              } else if (i == 3 && _mediaSubTab == 0) {
                _ensureWebViewInit();
              }
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: kBg,
          selectedItemColor: kGreen,
          unselectedItemColor: Colors.white54,
          selectedFontSize: 11,
          unselectedFontSize: 10,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.account_tree),
              label: 'الشجرة',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.sports_esports),
              label: 'تدريب',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.medical_services),
              label: 'طبي ($medCount)',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.play_circle_fill),
              label: 'يوتيوب',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.menu_book),
              label: 'البنك ($genCount)',
            ),
          ],
        ),
      ),
    );
  }
}
