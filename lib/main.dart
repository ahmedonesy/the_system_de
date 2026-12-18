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

// Palette: Solo Leveling Dark Sovereign
const Color kBg = Color(0xFF090E14);
const Color kCard = Color(0xFF111922);
const Color kBorder = Color(0xFF1E2B38);
const Color kCyan = Color(0xFF00E5FF);
const Color kCyanDark = Color(0xFF00B4D8);
const Color kPurple = Color(0xFF9D4EDD);
const Color kPurpleDark = Color(0xFF7B2CBF);
const Color kGold = Color(0xFFF7B731);
const Color kGoldDark = Color(0xFFD48806);
const Color kGreen = Color(0xFF2ED573);
const Color kGreenDark = Color(0xFF26AF58);
const Color kRed = Color(0xFFFF4757);
const Color kRedDark = Color(0xFFD63031);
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

const List<String> kProviders = [
  'gemini',
  'openrouter',
  'groq',
  'deepseek',
  'mistral',
];

const Map<String, String> kProviderLabels = {
  'gemini': 'Gemini (Google)',
  'openrouter': 'OpenRouter (مجاني / DeepSeek)',
  'groq': 'Groq (مجاني فائق السرعة)',
  'deepseek': 'DeepSeek الرسمي',
  'mistral': 'Mistral (قوي بالألمانية)',
};

const Map<String, String> kDefaultModels = {
  'gemini': 'gemini-2.5-flash',
  'openrouter': 'deepseek/deepseek-chat-v3-0324:free',
  'groq': 'llama-3.3-70b-versatile',
  'deepseek': 'deepseek-chat',
  'mistral': 'mistral-small-latest',
};

const List<String> kGeminiFallbackModels = [
  'gemini-2.5-flash',
  'gemini-2.5-flash-lite',
  'gemini-2.0-flash',
  'gemini-1.5-flash',
];

const List<String> kGermanPrefixes = [
  'zurück', 'zusammen', 'gegenüber', 'auseinander', 'weiter', 'wieder',
  'heraus', 'herein', 'hinaus', 'hinein', 'vorbei', 'vorher', 'durch',
  'unter', 'über', 'gegen', 'nach', 'raus', 'rein', 'hoch', 'fest',
  'frei', 'teil', 'statt', 'fern', 'fort', 'heim', 'fehl', 'miss',
  'auf', 'aus', 'bei', 'ein', 'her', 'hin', 'los', 'mit', 'vor', 'weg',
  'ver', 'zer', 'ent', 'emp', 'ab', 'an', 'be', 'er', 'ge', 'um', 'zu',
];

void main() {
  runApp(const AriseSystemApp());
}

class AriseSystemApp extends StatelessWidget {
  const AriseSystemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ARISE • THE SYSTEM DE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(
          primary: kCyan,
          secondary: kPurple,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: kCard,
          selectedColor: kCyan,
          showCheckmark: false,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: kBorder, width: 1.2),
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
    this.verticalPadding = 11,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final bg = disabled ? const Color(0xFF1B222A) : color;
    final sh = disabled ? const Color(0xFF13181E) : shadowColor;
    final fg = disabled ? Colors.white30 : textColor;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: verticalPadding,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border(
            bottom: BorderSide(color: sh, width: 3.5),
          ),
          boxShadow: [
            if (!disabled)
              BoxShadow(
                color: shadowColor.withAlpha(50),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: fontSize + 3, color: fg),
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
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HunterEvolStage {
  final String rank;
  final String title;
  final String desc;
  final Color auraColor;
  final int minXp;

  HunterEvolStage({
    required this.rank,
    required this.title,
    required this.desc,
    required this.auraColor,
    required this.minXp,
  });
}

class HunterEvolutionWidget extends StatefulWidget {
  final int xp;
  const HunterEvolutionWidget({super.key, required this.xp});

  @override
  State<HunterEvolutionWidget> createState() => _HunterEvolutionWidgetState();
}

class _HunterEvolutionWidgetState extends State<HunterEvolutionWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  final List<HunterEvolStage> stages = [
    HunterEvolStage(
      rank: 'E-RANK',
      title: 'The Weakest Hunter',
      desc: 'صياد ضعيف، بداية رحلة النظام',
      auraColor: Colors.blueGrey,
      minXp: 0,
    ),
    HunterEvolStage(
      rank: 'D-RANK',
      title: 'System Awakening',
      desc: 'تدريب يومي شاق، نمو الوعي الأول',
      auraColor: kCyan,
      minXp: 150,
    ),
    HunterEvolStage(
      rank: 'C-RANK',
      title: 'Shadow Assassin',
      desc: 'خناجر كاساكا، سرعة فائقة وقتال متقن',
      auraColor: const Color(0xFF00B4D8),
      minXp: 400,
    ),
    HunterEvolStage(
      rank: 'B-RANK',
      title: 'High Hunter',
      desc: 'معطف أسود طويل، حضور مهيب وهالة متصاعدة',
      auraColor: kPurple,
      minXp: 800,
    ),
    HunterEvolStage(
      rank: 'A-RANK',
      title: 'Shadow Necromancer',
      desc: 'استدعاء الجنود، هالة بنفسجية ملكية واسعة',
      auraColor: const Color(0xFF7B2CBF),
      minXp: 1400,
    ),
    HunterEvolStage(
      rank: 'S-RANK',
      title: 'SHADOW MONARCH',
      desc: 'ملك الظلال • سيد الملوك • قوة مطلقة',
      auraColor: const Color(0xFFC77DFF),
      minXp: 2200,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  HunterEvolStage _getCurrentStage(int xp) {
    for (int i = stages.length - 1; i >= 0; i--) {
      if (xp >= stages[i].minXp) return stages[i];
    }
    return stages[0];
  }

  @override
  Widget build(BuildContext context) {
    final cur = _getCurrentStage(widget.xp);
    final idx = stages.indexOf(cur);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final val = _ctrl.value;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cur.auraColor.withAlpha(120), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: cur.auraColor.withAlpha((40 + val * 40).round()),
                blurRadius: 12 + val * 8,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            children: [
              CustomPaint(
                size: const Size(82, 82),
                painter: _JinwooPainter(
                  stageIdx: idx,
                  pulse: val,
                  auraColor: cur.auraColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: cur.auraColor.withAlpha(45),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: cur.auraColor, width: 1),
                          ),
                          child: Text(
                            cur.rank,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: cur.auraColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            cur.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      cur.desc,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'المستوى ${(widget.xp ~/ 100) + 1}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: kCyan,
                          ),
                        ),
                        Text(
                          '${widget.xp} XP',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: kGold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _getProgressValue(widget.xp, idx),
                        backgroundColor: kBg,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(cur.auraColor),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  double _getProgressValue(int xp, int idx) {
    if (idx >= stages.length - 1) return 1.0;
    final curMin = stages[idx].minXp;
    final nextMin = stages[idx + 1].minXp;
    final diff = nextMin - curMin;
    if (diff <= 0) return 0.0;
    return ((xp - curMin) / diff).clamp(0.0, 1.0);
  }
}

class _JinwooPainter extends CustomPainter {
  final int stageIdx;
  final double pulse;
  final Color auraColor;

  _JinwooPainter({
    required this.stageIdx,
    required this.pulse,
    required this.auraColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final auraRadius = 32 + (stageIdx * 1.5) + (pulse * 5);
    canvas.drawCircle(
      Offset(cx, cy),
      auraRadius,
      Paint()
        ..color = auraColor.withAlpha((40 + pulse * 45).round())
        ..style = PaintingStyle.fill,
    );

    if (stageIdx >= 3) {
      final wispPaint = Paint()
        ..color = auraColor.withAlpha(60)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      for (int i = 0; i < 4; i++) {
        final r = auraRadius + 4 + i * 2 + pulse * 2;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: r),
          (i * pi / 2) + pulse * 0.5,
          pi / 3,
          false,
          wispPaint,
        );
      }
    }

    canvas.drawCircle(
      Offset(cx, cy - 6),
      14,
      Paint()..color = const Color(0xFF0F141C),
    );

    if (stageIdx == 0) {
      canvas.drawCircle(
        Offset(cx, cy - 6),
        15,
        Paint()..color = const Color(0xFF26466D).withAlpha(150),
      );
      canvas.drawRect(
        Rect.fromLTWH(cx - 5, cy - 4, 4, 3),
        Paint()..color = Colors.white70,
      );
      final body = Path()
        ..moveTo(cx - 15, cy + 10)
        ..lineTo(cx + 15, cy + 10)
        ..lineTo(cx + 11, cy + 28)
        ..lineTo(cx - 11, cy + 28)
        ..close();
      canvas.drawPath(body, Paint()..color = const Color(0xFF1B324D));
    } else if (stageIdx == 1) {
      final body = Path()
        ..moveTo(cx - 18, cy + 10)
        ..lineTo(cx + 18, cy + 10)
        ..lineTo(cx + 13, cy + 28)
        ..lineTo(cx - 13, cy + 28)
        ..close();
      canvas.drawPath(body, Paint()..color = const Color(0xFF141A24));
    } else if (stageIdx == 2) {
      final body = Path()
        ..moveTo(cx - 20, cy + 10)
        ..lineTo(cx + 20, cy + 10)
        ..lineTo(cx + 14, cy + 28)
        ..lineTo(cx - 14, cy + 28)
        ..close();
      canvas.drawPath(body, Paint()..color = const Color(0xFF1E2530));
      canvas.drawLine(
        Offset(cx - 16, cy + 16),
        Offset(cx - 22, cy + 24),
        Paint()
          ..color = kCyan
          ..strokeWidth = 2,
      );
    } else if (stageIdx == 3) {
      final body = Path()
        ..moveTo(cx - 22, cy + 8)
        ..lineTo(cx + 22, cy + 8)
        ..lineTo(cx + 16, cy + 30)
        ..lineTo(cx - 16, cy + 30)
        ..close();
      canvas.drawPath(body, Paint()..color = const Color(0xFF0A0F16));
      final eye = Paint()..color = kCyan;
      canvas.drawCircle(Offset(cx - 4, cy - 6), 2, eye);
      canvas.drawCircle(Offset(cx + 4, cy - 6), 2, eye);
    } else if (stageIdx == 4) {
      final body = Path()
        ..moveTo(cx - 23, cy + 8)
        ..lineTo(cx + 23, cy + 8)
        ..lineTo(cx + 17, cy + 32)
        ..lineTo(cx - 17, cy + 32)
        ..close();
      canvas.drawPath(body, Paint()..color = const Color(0xFF150A24));
      final eye = Paint()..color = kPurple;
      canvas.drawCircle(Offset(cx - 4, cy - 6), 2.2, eye);
      canvas.drawCircle(Offset(cx + 4, cy - 6), 2.2, eye);
      canvas.drawCircle(
        Offset(cx - 20, cy + 4),
        3,
        Paint()..color = kPurple.withAlpha(160),
      );
      canvas.drawCircle(
        Offset(cx + 20, cy + 4),
        3,
        Paint()..color = kPurple.withAlpha(160),
      );
    } else {
      final body = Path()
        ..moveTo(cx - 25, cy + 6)
        ..lineTo(cx + 25, cy + 6)
        ..lineTo(cx + 18, cy + 34)
        ..lineTo(cx - 18, cy + 34)
        ..close();
      canvas.drawPath(body, Paint()..color = const Color(0xFF0F051C));
      final armor = Path()
        ..moveTo(cx - 23, cy + 6)
        ..lineTo(cx - 27, cy - 2)
        ..lineTo(cx - 18, cy + 6)
        ..moveTo(cx + 23, cy + 6)
        ..lineTo(cx + 27, cy - 2)
        ..lineTo(cx + 18, cy + 6);
      canvas.drawPath(
        armor,
        Paint()
          ..color = kPurple
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final eye = Paint()..color = const Color(0xFFD699FF);
      canvas.drawCircle(Offset(cx - 4, cy - 6), 2.5, eye);
      canvas.drawCircle(Offset(cx + 4, cy - 6), 2.5, eye);
      final crn = Path()
        ..moveTo(cx - 6, cy - 21)
        ..lineTo(cx - 3, cy - 26)
        ..lineTo(cx, cy - 22)
        ..lineTo(cx + 3, cy - 26)
        ..lineTo(cx + 6, cy - 21);
      canvas.drawPath(crn, Paint()..color = kGold);
    }

    canvas.drawCircle(
      Offset(cx, cy),
      size.width / 2 - 2,
      Paint()
        ..color = auraColor.withAlpha(140)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _JinwooPainter old) =>
      old.stageIdx != stageIdx ||
      old.pulse != pulse ||
      old.auraColor != auraColor;
}

class SystemBotWidget extends StatefulWidget {
  final String mood;
  final double size;

  const SystemBotWidget({super.key, this.mood = 'idle', this.size = 42});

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
      duration: const Duration(milliseconds: 1000),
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
        final dy = (widget.mood == 'happy' ? -5.0 : -3.0) * _ctrl.value;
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
        : (mood == 'oops' ? kGold : kCyan);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 2),
        width: size.width * (0.45 - step * 0.06),
        height: 4,
      ),
      Paint()..color = Colors.black54,
    );
    canvas.drawLine(
      Offset(cx, cy - 13),
      Offset(cx, cy - 20),
      Paint()
        ..color = accent
        ..strokeWidth = 2,
    );
    canvas.drawCircle(Offset(cx, cy - 21), 2.5, Paint()..color = accent);

    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy - 1), width: 28, height: 21),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF141E26));
    canvas.drawRRect(
      body,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final visor = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy - 1), width: 21, height: 11),
      const Radius.circular(4),
    );
    canvas.drawRRect(visor, Paint()..color = const Color(0xFF090E14));

    final eyePaint = Paint()..color = accent;
    if (mood == 'happy') {
      final p = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx - 4.5, cy), width: 5, height: 4),
        pi,
        pi,
        false,
        p,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx + 4.5, cy), width: 5, height: 4),
        pi,
        pi,
        false,
        p,
      );
    } else {
      canvas.drawCircle(Offset(cx - 4.5, cy - 1), 2.2, eyePaint);
      canvas.drawCircle(Offset(cx + 4.5, cy - 1), 2.2, eyePaint);
    }

    final legOffset = (step - 0.5) * 4;
    final legPaint = Paint()
      ..color = accent
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - 5, cy + 10),
      Offset(cx - 5 - legOffset, cy + 15),
      legPaint,
    );
    canvas.drawLine(
      Offset(cx + 5, cy + 10),
      Offset(cx + 5 + legOffset, cy + 15),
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
  String text;
  String textAr;

  TimedCue({
    required this.index,
    required this.startMs,
    required this.endMs,
    required this.text,
    this.textAr = '',
  });

  bool get hasTiming => endMs > startMs;

  JsonMap toJson() => {
        'index': index,
        'start_ms': startMs,
        'end_ms': endMs,
        'text': text,
        'text_ar': textAr,
      };

  factory TimedCue.fromJson(JsonMap j) => TimedCue(
        index: int.tryParse('${j['index'] ?? 1}') ?? 1,
        startMs: int.tryParse('${j['start_ms'] ?? 0}') ?? 0,
        endMs: int.tryParse('${j['end_ms'] ?? 0}') ?? 0,
        text: (j['text'] ?? '').toString(),
        textAr: (j['text_ar'] ?? '').toString(),
      );
}

class VocabItem {
  String id;
  String lemma;
  String displayForm;
  String type;
  String domain;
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
  List<TimedCue> cues;

  MediaSourceItem({
    required this.id,
    required this.title,
    required this.url,
    required this.srtText,
    this.audioPath = '',
    required this.createdAtMs,
    List<TimedCue>? cues,
  }) : cues = cues ?? [];

  bool get hasAudioFile =>
      audioPath.isNotEmpty && File(audioPath).existsSync();
  bool get hasAiTranslation => cues.any((c) => c.textAr.trim().isNotEmpty);

  JsonMap toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'srt_text': srtText,
        'audio_path': audioPath,
        'created_at_ms': createdAtMs,
        'cues': cues.map((c) => c.toJson()).toList(),
      };

  factory MediaSourceItem.fromJson(JsonMap j) {
    final cuesRaw = j['cues'] as List?;
    final List<TimedCue> parsedCues = cuesRaw != null
        ? cuesRaw
            .whereType()
            .map((e) => TimedCue.fromJson(JsonMap.from(e)))
            .toList()
        : [];
    return MediaSourceItem(
      id: j['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: (j['title'] ?? 'مقطع ألماني').toString(),
      url: (j['url'] ?? '').toString(),
      srtText: (j['srt_text'] ?? '').toString(),
      audioPath: (j['audio_path'] ?? '').toString(),
      createdAtMs: int.tryParse('${j['created_at_ms'] ?? 0}') ?? 0,
      cues: parsedCues,
    );
  }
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

class SmartGroup {
  final String title;
  final String subtitle;
  final String category; // verb_family | synonym | ai
  final VocabList items;

  SmartGroup({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.items,
  });
}

class ChatMessage {
  final String role; // user | assistant
  final String text;
  final int ts;

  ChatMessage({required this.role, required this.text, required this.ts});

  JsonMap toJson() => {'role': role, 'text': text, 'ts': ts};

  factory ChatMessage.fromJson(JsonMap j) => ChatMessage(
        role: (j['role'] ?? 'assistant').toString(),
        text: (j['text'] ?? '').toString(),
        ts: int.tryParse('${j['ts'] ?? 0}') ?? 0,
      );
}

class AiCallResult {
  final bool ok;
  final String text;
  final String providerUsed;
  final String modelUsed;
  final String error;

  AiCallResult({
    required this.ok,
    this.text = '',
    this.providerUsed = '',
    this.modelUsed = '',
    this.error = '',
  });
}

class LocalStore {
  static File? _cachedFile;
  static File? _cachedMetaFile;
  static File? _cachedMediaFile;
  static File? _cachedShadowFile;
  static const String _fileName = 'arise_vocab_v10.json';
  static const String _metaFileName = 'arise_meta_v10.json';
  static const String _mediaFileName = 'arise_media_v10.json';
  static const String _shadowFileName = 'arise_shadow_v10.json';

  static Future<String?> getWritableDir() async {
    final existing = _cachedFile;
    if (existing != null) return existing.parent.path;

    final List<String> candidates = [];
    if (Platform.isAndroid) {
      candidates.add('/data/user/0/com.ahmedonesy.arise_the_system/files');
      candidates.add('/data/data/com.ahmedonesy.arise_the_system/files');
    }
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      candidates.add('$home/arise_flutter');
      candidates.add(home);
    }
    try {
      final parent = Directory.systemTemp.parent.path;
      candidates.add('$parent/arise_flutter');
      candidates.add(Directory.systemTemp.path);
    } catch (_) {}

    for (final dirPath in candidates) {
      try {
        final dir = Directory(dirPath);
        if (!await dir.exists()) await dir.create(recursive: true);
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
    if (!await dir.exists()) await dir.create(recursive: true);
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
      await file.writeAsString(
        jsonEncode(items.map((e) => e.toJson()).toList()),
        flush: true,
      );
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
  int _tabIndex = 0; // 0: Map, 1: Train, 2: Elena, 3: YouTube, 4: Med, 5: General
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

  // Multi-AI Engine State
  String _activeProvider = 'gemini';
  Map<String, String> _providerKeys = {};
  Map<String, String> _providerModels = Map.from(kDefaultModels);
  bool _apiBusy = false;
  String _apiProgressText = '';
  String? _detectedClipJson;
  String _lastDismissedClip = '';
  bool _backupBusy = false;

  // Smart Study AI Groups (persisted)
  List<JsonMap> _aiSmartGroupsRaw = [];
  int _smartFilterTab = 0; // 0: All, 1: Verb Families, 2: Synonyms/AI

  // Elena AI Coach State
  List<ChatMessage> _elenaMessages = [];
  String _elenaMemory = '';
  bool _elenaBusy = false;
  final TextEditingController _elenaInputCtrl = TextEditingController();
  final ScrollController _elenaScrollCtrl = ScrollController();

  // Audio Playback
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<Duration>? _posSub;
  Timer? _audioSafetyTimer;
  String? _playingKey;
  int _activeEndMs = 0;
  double _playbackRate = 1.0;
  VoidCallback? _onSegmentComplete;

  // Shadowing Trainer
  bool _shadowTrainMode = true;
  int _shadowIdx = 0;
  bool _shadowHideDe = false;
  bool _shadowHideAr = false;
  bool _shadowAutoLoop = false;
  int _shadowCountdownSec = 0;
  Timer? _shadowCountdownTimer;

  // Training & Bot Reaction
  int _trainingMode = 0; // 0: SRS, 1: Quiz, 2: Article, 3: Match, 4: Smart Study
  bool _filterMedicalOnly = false;
  bool _dueOnlyTraining = false;
  String _trainingLevelFilter = 'ALL';
  int _cardIndex = 0;
  bool _showAnswer = false;
  String? _selectedAnswer;
  List<String> _quizOptions = [];
  String _botMood = 'idle';
  String _botMessage = 'أهلاً بك يا صياد! مستعد لرفع مستواك اللغوي؟';

  // Match Game State
  VocabList _matchPool = [];
  String? _pickedDeId;
  String? _pickedArId;
  Set<String> _matchedIds = {};
  String? _wrongPairNote;

  // YouTube WebView + Live AI Dual Subtitles Overlay
  int _mediaSubTab = 0; // 0: YouTube, 1: Lessons, 2: Shadowing
  WebViewController? _webCtrl;
  bool _webError = false;
  bool _webExtracting = false;
  bool _aiOverlayEnabled = false;
  bool _aiOverlayHideAr = false;
  MediaSourceItem? _activeOverlayMedia;
  String _liveAiDe = '';
  String _liveAiAr = '';

  final Random _rng = Random();
  final RegExp _medRx = RegExp(
    r'(itis|ose|skopie|ektomie|therapie|diagnose|symptom|infarkt|hyperton|diabet|anamnes|patient|klinik|schmerz|blutdruck|fieber|infektion|verschreib|untersuch)',
    caseSensitive: false,
  );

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

      if (!window.__sysTimeTimer) {
        window.__sysTimeTimer = setInterval(function() {
          try {
            const vid = document.querySelector('video');
            if (!vid || vid.paused) return;
            const ms = Math.floor(vid.currentTime * 1000);
            SystemChannel.postMessage(JSON.stringify({
              type: 'video_time',
              url: window.location.href,
              ms: ms
            }));
          } catch (_) {}
        }, 250);
      }
    })();
  ''';

  bool get _hasAnyApiKey =>
      _providerKeys.values.any((k) => k.trim().isNotEmpty);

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
    _elenaInputCtrl.dispose();
    _elenaScrollCtrl.dispose();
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

  // ==================== MULTI-AI ENGINE ====================

  Future<AiCallResult> _callSingleProvider({
    required String provider,
    required String apiKey,
    required String model,
    required String prompt,
    String systemPrompt = '',
    bool expectJson = false,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      return AiCallResult(ok: false, error: 'لا يوجد مفتاح لـ $provider');
    }

    if (provider == 'gemini') {
      final modelsToTry = <String>[
        if (model.trim().isNotEmpty) model.trim(),
        ...kGeminiFallbackModels.where((m) => m != model.trim()),
      ];
      String lastErr = '';
      for (final m in modelsToTry) {
        final res = await _callGeminiEndpoint(
          apiKey: key,
          model: m,
          prompt: prompt,
          systemPrompt: systemPrompt,
          expectJson: expectJson,
        );
        if (res.ok) {
          _providerModels['gemini'] = m;
          return res;
        }
        lastErr = res.error;
      }
      return AiCallResult(ok: false, error: 'Gemini: $lastErr');
    }

    // OpenAI-Compatible Providers: OpenRouter, Groq, DeepSeek, Mistral
    String host;
    String path;
    final Map<String, String> extraHeaders = {};
    if (provider == 'openrouter') {
      host = 'openrouter.ai';
      path = '/api/v1/chat/completions';
      extraHeaders['HTTP-Referer'] = 'https://arise-the-system.local';
      extraHeaders['X-Title'] = 'ARISE THE SYSTEM DE';
    } else if (provider == 'groq') {
      host = 'api.groq.com';
      path = '/openai/v1/chat/completions';
    } else if (provider == 'deepseek') {
      host = 'api.deepseek.com';
      path = '/chat/completions';
    } else {
      host = 'api.mistral.ai';
      path = '/v1/chat/completions';
    }

    final useModel =
        model.trim().isEmpty ? (kDefaultModels[provider] ?? '') : model.trim();
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 25);
      final req = await client.postUrl(Uri.https(host, path));
      req.headers.contentType = ContentType.json;
      req.headers.set('Authorization', 'Bearer $key');
      extraHeaders.forEach((k, v) => req.headers.set(k, v));

      final messages = <JsonMap>[];
      if (systemPrompt.trim().isNotEmpty) {
        messages.add({'role': 'system', 'content': systemPrompt.trim()});
      }
      messages.add({'role': 'user', 'content': prompt});

      final bodyMap = <String, dynamic>{
        'model': useModel,
        'messages': messages,
      };
      if (expectJson && provider != 'openrouter') {
        bodyMap['response_format'] = {'type': 'json_object'};
      }
      req.add(utf8.encode(jsonEncode(bodyMap)));

      final resp = await req.close().timeout(const Duration(seconds: 75));
      final respBody = await resp.transform(utf8.decoder).join();
      if (resp.statusCode == 200) {
        final parsed = jsonDecode(respBody);
        final choices = parsed['choices'];
        if (choices is List && choices.isNotEmpty) {
          final txt = (choices[0]['message']?['content'] ?? '').toString();
          if (txt.trim().isNotEmpty) {
            return AiCallResult(
              ok: true,
              text: txt,
              providerUsed: provider,
              modelUsed: useModel,
            );
          }
        }
        return AiCallResult(ok: false, error: 'رد فارغ من $provider');
      }
      return AiCallResult(
        ok: false,
        error: 'HTTP ${resp.statusCode}: ${_shortErr(respBody)}',
      );
    } catch (e) {
      return AiCallResult(ok: false, error: e.toString().split('\n').first);
    } finally {
      client?.close(force: true);
    }
  }

  Future<AiCallResult> _callGeminiEndpoint({
    required String apiKey,
    required String model,
    required String prompt,
    String systemPrompt = '',
    bool expectJson = false,
  }) async {
    final bool isVertexKey = apiKey.startsWith('AQ.');
    final List<Uri> uris = isVertexKey
        ? [
            Uri.https(
              'aiplatform.googleapis.com',
              '/v1/publishers/google/models/$model:generateContent',
              {'key': apiKey},
            ),
            Uri.https(
              'generativelanguage.googleapis.com',
              '/v1beta/models/$model:generateContent',
              {'key': apiKey},
            ),
          ]
        : [
            Uri.https(
              'generativelanguage.googleapis.com',
              '/v1beta/models/$model:generateContent',
              {'key': apiKey},
            ),
          ];

    String lastErr = '';
    for (final uri in uris) {
      HttpClient? client;
      try {
        client = HttpClient()..connectionTimeout = const Duration(seconds: 25);
        final req = await client.postUrl(uri);
        req.headers.contentType = ContentType.json;
        final fullPrompt = systemPrompt.trim().isEmpty
            ? prompt
            : '$systemPrompt\n\n$prompt';
        final bodyMap = <String, dynamic>{
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': fullPrompt},
              ],
            },
          ],
          if (expectJson)
            'generationConfig': {'responseMimeType': 'application/json'},
        };
        req.add(utf8.encode(jsonEncode(bodyMap)));
        final resp = await req.close().timeout(const Duration(seconds: 75));
        final respBody = await resp.transform(utf8.decoder).join();
        if (resp.statusCode == 200) {
          final parsed = jsonDecode(respBody);
          final candidates = parsed['candidates'];
          if (candidates is List && candidates.isNotEmpty) {
            final parts = candidates[0]['content']?['parts'];
            final txt = (parts is List && parts.isNotEmpty)
                ? (parts[0]['text'] ?? '').toString()
                : '';
            if (txt.trim().isNotEmpty) {
              return AiCallResult(
                ok: true,
                text: txt,
                providerUsed: 'gemini',
                modelUsed: model,
              );
            }
          }
          lastErr = 'رد فارغ ($model)';
        } else {
          lastErr = 'HTTP ${resp.statusCode} ($model): ${_shortErr(respBody)}';
        }
      } catch (e) {
        lastErr = e.toString().split('\n').first;
      } finally {
        client?.close(force: true);
      }
    }
    return AiCallResult(ok: false, error: lastErr);
  }

  String _shortErr(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map && j['error'] is Map && j['error']['message'] != null) {
        final msg = j['error']['message'].toString();
        return msg.length > 110 ? '${msg.substring(0, 110)}...' : msg;
      }
    } catch (_) {}
    final clean = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.length > 110 ? '${clean.substring(0, 110)}...' : clean;
  }

  Future<AiCallResult> _callAiWithFailover({
    required String prompt,
    String systemPrompt = '',
    bool expectJson = false,
  }) async {
    final order = <String>[
      _activeProvider,
      ...kProviders.where((p) => p != _activeProvider),
    ];
    final errors = <String>[];
    for (final p in order) {
      final key = (_providerKeys[p] ?? '').trim();
      if (key.isEmpty) continue;
      final model = _providerModels[p] ?? kDefaultModels[p] ?? '';
      final res = await _callSingleProvider(
        provider: p,
        apiKey: key,
        model: model,
        prompt: prompt,
        systemPrompt: systemPrompt,
        expectJson: expectJson,
      );
      if (res.ok) {
        if (p != _activeProvider && mounted) {
          setState(() => _activeProvider = p);
          _saveMeta();
        }
        return res;
      }
      errors.add('$p: ${res.error}');
    }
    return AiCallResult(
      ok: false,
      error: errors.isEmpty
          ? 'لم تقم بإدخال أي مفتاح API بعد. افتح الإعدادات ⚙️.'
          : errors.join(' | '),
    );
  }

  void _openApiSettingsDialog() {
    String selectedProv = _activeProvider;
    final keyCtrl = TextEditingController(
      text: _providerKeys[selectedProv] ?? '',
    );
    final modelCtrl = TextEditingController(
      text: _providerModels[selectedProv] ?? kDefaultModels[selectedProv] ?? '',
    );
    String testStatus = '';
    bool testing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                    const Text(
                      '⚙️ محرّك الذكاء المتعدد (Multi-AI Engine)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: kCyan,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'أدخل مفتاحاً أو أكثر؛ ينتقل التطبيق تلقائياً للمزوّد الاحتياطي عند أي انقطاع.',
                      style: TextStyle(fontSize: 11.5, color: Colors.white60),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedProv,
                      decoration: const InputDecoration(
                        labelText: 'المزوّد النشط',
                        filled: true,
                        fillColor: kBg,
                      ),
                      items: kProviders.map((p) {
                        final hasKey = (_providerKeys[p] ?? '').trim().isNotEmpty;
                        return DropdownMenuItem(
                          value: p,
                          child: Text(
                            '${hasKey ? "✅ " : ""}${kProviderLabels[p]}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        _providerKeys[selectedProv] = keyCtrl.text.trim();
                        _providerModels[selectedProv] = modelCtrl.text.trim();
                        setModalState(() {
                          selectedProv = v;
                          keyCtrl.text = _providerKeys[selectedProv] ?? '';
                          modelCtrl.text = _providerModels[selectedProv] ??
                              kDefaultModels[selectedProv] ??
                              '';
                          testStatus = '';
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: keyCtrl,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        labelText: 'API Key لـ ${kProviderLabels[selectedProv]}',
                        filled: true,
                        fillColor: kBg,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: modelCtrl,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        labelText: 'اسم النموذج (اتركه افتراضياً للتبديل التلقائي)',
                        filled: true,
                        fillColor: kBg,
                      ),
                    ),
                    if (testStatus.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: kBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: testStatus.startsWith('✅') ? kGreen : kRed,
                          ),
                        ),
                        child: Text(
                          testStatus,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: testStatus.startsWith('✅') ? kGreen : kRed,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: DuoButton(
                            label: testing ? 'يفحص...' : 'فحص المفتاح 🔍',
                            color: kPurple,
                            shadowColor: kPurpleDark,
                            onPressed: testing
                                ? null
                                : () async {
                                    setModalState(() {
                                      testing = true;
                                      testStatus = 'جاري الفحص...';
                                    });
                                    final res = await _callSingleProvider(
                                      provider: selectedProv,
                                      apiKey: keyCtrl.text.trim(),
                                      model: modelCtrl.text.trim(),
                                      prompt: 'Reply with OK only.',
                                    );
                                    setModalState(() {
                                      testing = false;
                                      if (res.ok) {
                                        modelCtrl.text = res.modelUsed;
                                        testStatus =
                                            '✅ شغّال 100%! النموذج: ${res.modelUsed}';
                                      } else {
                                        testStatus = '❌ ${res.error}';
                                      }
                                    });
                                  },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DuoButton(
                            label: 'حفظ الإعدادات',
                            icon: Icons.save,
                            color: kGreen,
                            shadowColor: kGreenDark,
                            onPressed: () {
                              setState(() {
                                _activeProvider = selectedProv;
                                _providerKeys[selectedProv] =
                                    keyCtrl.text.trim();
                                _providerModels[selectedProv] =
                                    modelCtrl.text.trim().isEmpty
                                        ? (kDefaultModels[selectedProv] ?? '')
                                        : modelCtrl.text.trim();
                              });
                              _saveMeta();
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '✅ تم حفظ إعدادات ${kProviderLabels[selectedProv]}',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==================== SMART STUDY ENGINE ====================

  String _extractVerbRoot(VocabItem v) {
    var clean = v.lemma.toLowerCase().trim();
    clean = clean.replaceFirst(RegExp(r'^sich\s+'), '');
    clean = clean.replaceAll('|', '');
    clean = clean.split(RegExp(r'[\s,/]')).first;
    if (!clean.endsWith('en') && !clean.endsWith('ern') && !clean.endsWith('eln')) {
      return '';
    }
    for (final p in kGermanPrefixes) {
      if (clean.startsWith(p) && clean.length - p.length >= 4) {
        return clean.substring(p.length);
      }
    }
    return clean;
  }

  List<SmartGroup> _buildSmartStudyGroups() {
    final List<SmartGroup> groups = [];

    // 1. Offline Verb Families (same root, different prefixes)
    final Map<String, VocabList> rootMap = {};
    for (final v in _vocab) {
      if (v.type == 'Verb' || v.type == 'Trennbares Verb') {
        final root = _extractVerbRoot(v);
        if (root.length >= 4) {
          rootMap.putIfAbsent(root, () => []).add(v);
        }
      }
    }
    rootMap.forEach((root, list) {
      if (list.length >= 2) {
        groups.add(SmartGroup(
          title: 'عائلة الفعل: -$root',
          subtitle: '${list.length} أفعال بلواحق مختلفة (أوفلاين)',
          category: 'verb_family',
          items: list,
        ));
      }
    });

    // 2. AI-Generated Semantic Groups (persisted offline)
    final byLemma = {for (final v in _vocab) v.lemma: v};
    for (final g in _aiSmartGroupsRaw) {
      final title = (g['title'] ?? 'مجموعة ذكية').toString();
      final desc = (g['subtitle'] ?? 'تجميع AI').toString();
      final lemmas = (g['lemmas'] is List ? g['lemmas'] as List : [])
          .map((e) => e.toString().toLowerCase().trim())
          .toList();
      final matched = <VocabItem>[];
      for (final l in lemmas) {
        final item = byLemma[l];
        if (item != null && !matched.contains(item)) matched.add(item);
      }
      if (matched.length >= 2) {
        groups.add(SmartGroup(
          title: '✨ $title',
          subtitle: '$desc (${matched.length} كلمات)',
          category: 'ai',
          items: matched,
        ));
      }
    }

    // 3. Offline Meaning Overlap (Synonyms by Arabic keyword)
    final Map<String, VocabList> arMap = {};
    for (final v in _vocab) {
      final ar = v.translationAr.trim();
      if (ar.length < 3) continue;
      final core = ar.split(RegExp(r'[\s،,/()]')).first.trim();
      if (core.length >= 3) {
        arMap.putIfAbsent(core, () => []).add(v);
      }
    }
    arMap.forEach((kw, list) {
      if (list.length >= 2) {
        groups.add(SmartGroup(
          title: 'مترادفات: $kw',
          subtitle: '${list.length} كلمات متقاربة المعنى (أوفلاين)',
          category: 'synonym',
          items: list,
        ));
      }
    });

    if (_smartFilterTab == 1) {
      return groups.where((g) => g.category == 'verb_family').toList();
    }
    if (_smartFilterTab == 2) {
      return groups.where((g) => g.category != 'verb_family').toList();
    }
    return groups;
  }

  Future<void> _generateAiSmartGroups() async {
    if (!_hasAnyApiKey) {
      _openApiSettingsDialog();
      return;
    }
    if (_vocab.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ أضف 4 كلمات على الأقل للتجميع الذكي.')),
      );
      return;
    }
    setState(() {
      _apiBusy = true;
      _apiProgressText = '🧠 جاري تجميع بنكك في عائلات مترادفات ذكية...';
    });

    final sample = _vocab.take(120).map((v) => '${v.lemma} (${v.type}: ${v.translationAr})').join('\n');
    final prompt = '''أنت خبير تعليم لغة ألمانية (B2/C1 و FSP).
صنّف الكلمات التالية إلى مجموعات دراسة ذكية (مترادفات لها نفس المعنى، أو صفات/تعابير متشابهة، أو أفعال متقاربة في السياق). كل مجموعة تحتوي من 2 إلى 10 كلمات من القائمة فقط.
أرجع النتيجة بصيغة JSON فقط بهذا الشكل:
{
  "groups": [
    {
      "title": "أفعال الزيادة والنمو",
      "subtitle": "تُستخدم في تقارير B2 والوصف البياني",
      "lemmas": ["steigen", "zunehmen", "wachsen"]
    }
  ]
}

القائمة:
$sample''';

    final res = await _callAiWithFailover(prompt: prompt, expectJson: true);
    if (!mounted) return;
    setState(() {
      _apiBusy = false;
      _apiProgressText = '';
    });

    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('⚠️ ${res.error}')),
      );
      return;
    }
    try {
      final decoded = jsonDecode(_extractJsonPayload(res.text));
      final list = decoded is Map && decoded['groups'] is List
          ? decoded['groups'] as List
          : (decoded is List ? decoded : []);
      setState(() {
        _aiSmartGroupsRaw =
            list.whereType().map((e) => JsonMap.from(e)).toList();
      });
      await _saveMeta();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ تم إنشاء ${_aiSmartGroupsRaw.length} مجموعة ذكية وحفظها أوفلاين!',
          ),
        ),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ تعذّر قراءة مجموعات الـ AI.')),
      );
    }
  }

  void _masterSmartGroup(SmartGroup group, int rating) {
    final days = rating == 0 ? 1 : (rating == 1 ? 3 : 7);
    final xpPerWord = rating == 0 ? 2 : (rating == 1 ? 5 : 8);
    setState(() {
      for (final item in group.items) {
        item.reps = rating == 0 ? max(0, item.reps - 1) : item.reps + 1;
        item.intervalDays = days;
        item.nextReviewMs =
            DateTime.now().add(Duration(days: days)).millisecondsSinceEpoch;
      }
    });
    final totalXp = group.items.length * xpPerWord;
    _addXp(totalXp);
    _saveData();
    _setBotReaction(
      'happy',
      'أنهيت مجموعة «${group.title}» بالكامل! (+$totalXp XP)',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✅ تم تحديث SRS لـ ${group.items.length} كلمات دفعة واحدة (+$totalXp XP)!',
        ),
      ),
    );
  }

  // ==================== ELENA AI COACH ====================

  String _buildElenaSystemPrompt() {
    final dueWords = _vocab
        .where((v) => v.isDue)
        .take(12)
        .map((v) => '${v.displayForm} (${v.translationAr})')
        .join(', ');
    final medWords = _vocab
        .where((v) => v.domain == 'medical')
        .take(10)
        .map((v) => '${v.displayForm} [${v.medicalLay}]')
        .join(', ');
    final latestLesson =
        _mediaList.isNotEmpty ? _mediaList.first.title : 'لا يوجد درس بعد';

    return '''أنتِ Elena، مدرّبة لغة ألمانية وزميلة طبيبة في ألمانيا (شخصية أنثوية هادئة، مهنية، داعمة ولكن صريحة ودقيقة جداً في التصحيح).
المستخدم طبيب يحضّر لامتحان Goethe B2 وامتحان اللغة الطبية Fachsprachenprüfung (FSP).
بياناته الحالية داخل التطبيق:
- إجمالي مفرداته: ${_vocab.length} كلمة | نقاطه: $_xp XP.
- كلمات مستحقة للمراجعة الآن: [$dueWords]
- مصطلحاته الطبية (FSP): [$medWords]
- آخر درس عمل عليه: $latestLesson
- ذاكرتكِ المتراكمة عن نقاط ضعفه وتقدمه: ${_elenaMemory.isEmpty ? 'لم تتكوّن بعد' : _elenaMemory}

قواعد ردّكِ:
1. تحدثي بالألمانية الطبيعية المناسبة لمستوى B2/C1، وصحّحي أي خطأ لغوي فوراً باختصار واضح مع شرح عربي سياقي سريع عند الحاجة.
2. ادمجي كلمات من بنكه (خصوصاً المستحقة للمراجعة) داخل الحوار بشكل طبيعي.
3. إذا طلب «تقييم مستواي الحقيقي»، قيّمي مستواه بواقعية مقارنةً بمتحدث ألماني متقدم أو طبيب مقيم في ألمانيا (القواعد، طبيعية التعبير، دقة FSP) بدون مجاملة فارغة.
4. إذا لاحظتِ نمط خطأ متكرر أو معلومة مهمة عن أسلوب تعلمه، أضيفي في آخر سطر فقط: [MEMORY: ملاحظة قصيرة جداً] ليحفظها التطبيق في ذاكرتكِ.''';
  }

  Future<void> _sendToElena(String userText) async {
    final text = userText.trim();
    if (text.isEmpty) return;
    if (!_hasAnyApiKey) {
      _openApiSettingsDialog();
      return;
    }

    _elenaInputCtrl.clear();
    setState(() {
      _elenaMessages.add(ChatMessage(
        role: 'user',
        text: text,
        ts: DateTime.now().millisecondsSinceEpoch,
      ));
      _elenaBusy = true;
    });
    _scrollElenaToBottom();

    final recentHistory = _elenaMessages
        .skip(max(0, _elenaMessages.length - 8))
        .map((m) => '${m.role == "user" ? "User" : "Elena"}: ${m.text}')
        .join('\n');

    final res = await _callAiWithFailover(
      systemPrompt: _buildElenaSystemPrompt(),
      prompt: 'سجل المحادثة الأخير:\n$recentHistory\n\nردّي الآن كـ Elena:',
    );

    if (!mounted) return;
    if (res.ok) {
      String reply = res.text.trim();
      final memMatch = RegExp(r'\[MEMORY:\s*(.+?)\]').firstMatch(reply);
      if (memMatch != null) {
        final note = (memMatch.group(1) ?? '').trim();
        if (note.isNotEmpty) {
          _elenaMemory = _elenaMemory.isEmpty
              ? note
              : '$_elenaMemory • $note';
          if (_elenaMemory.length > 500) {
            _elenaMemory = _elenaMemory.substring(_elenaMemory.length - 500);
          }
        }
        reply = reply.replaceAll(RegExp(r'\[MEMORY:.*?\]'), '').trim();
      }
      setState(() {
        _elenaMessages.add(ChatMessage(
          role: 'assistant',
          text: reply,
          ts: DateTime.now().millisecondsSinceEpoch,
        ));
        _elenaBusy = false;
      });
      _addXp(3);
      _saveMeta();
    } else {
      setState(() {
        _elenaMessages.add(ChatMessage(
          role: 'assistant',
          text: '⚠️ تعذّر الاتصال بالذكاء الاصطناعي:\n${res.error}',
          ts: DateTime.now().millisecondsSinceEpoch,
        ));
        _elenaBusy = false;
      });
    }
    _scrollElenaToBottom();
  }

  void _scrollElenaToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_elenaScrollCtrl.hasClients) {
        _elenaScrollCtrl.animateTo(
          _elenaScrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildElenaTab() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: kCard,
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [kPurple, kCyan]),
                ),
                child: const Center(
                  child: Text(
                    'E',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Elena • مدرّبتك الألمانية وزميلتك السريرية',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      _elenaMemory.isEmpty
                          ? 'تقرأ بنكك (${_vocab.length} كلمة) وتقيس تطورك الحقيقي'
                          : '🧠 الذاكرة النشطة: $_elenaMemory',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, color: kGold),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'مسح المحادثة',
                icon: const Icon(Icons.delete_sweep, size: 20, color: Colors.white54),
                onPressed: () {
                  setState(() => _elenaMessages.clear());
                  _saveMeta();
                },
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
          child: Row(
            children: [
              ActionChip(
                label: const Text('📊 تقييم مستواي الحقيقي', style: TextStyle(fontSize: 11)),
                onPressed: _elenaBusy
                    ? null
                    : () => _sendToElena(
                          'قيّمي مستواي الحقيقي الآن بالألمانية مقارنةً بمتحدث متقدم وطبيب مقيم في ألمانيا، واعطيني خطة مركّزة لأهم نقاط ضعفي.',
                        ),
              ),
              const SizedBox(width: 6),
              ActionChip(
                label: const Text('🩺 محاكاة مريض FSP', style: TextStyle(fontSize: 11)),
                onPressed: _elenaBusy
                    ? null
                    : () => _sendToElena(
                          'ابدئي معي الآن محاكاة Anamnesegespräch لـ FSP بدور مريضة في قسم الإسعاف، وسأجيبك بالألمانية.',
                        ),
              ),
              const SizedBox(width: 6),
              ActionChip(
                label: const Text('🎯 اختبريني بكلماتي المستحقة', style: TextStyle(fontSize: 11)),
                onPressed: _elenaBusy
                    ? null
                    : () => _sendToElena(
                          'اختبريني الآن بـ 3 أسئلة حوارية طبيعية تدمج كلماتي المستحقة للمراجعة من بنكي.',
                        ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _elenaMessages.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'مرحباً! أنا Elena.\nاختر أحد الأزرار السريعة بالأعلى أو اكتب لي بالألمانية أو العربية لنبدأ التدريب فوراً.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, height: 1.6),
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _elenaScrollCtrl,
                  padding: const EdgeInsets.all(12),
                  itemCount: _elenaMessages.length,
                  itemBuilder: (_, i) {
                    final m = _elenaMessages[i];
                    final isUser = m.role == 'user';
                    return Align(
                      alignment:
                          isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.84,
                        ),
                        decoration: BoxDecoration(
                          color: isUser ? kCyan.withAlpha(35) : kCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isUser ? kCyan : kPurple.withAlpha(120),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SelectableText(
                              m.text,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: Colors.white,
                                height: 1.45,
                              ),
                            ),
                            if (!isUser) ...[
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 26),
                                  ),
                                  onPressed: () {
                                    final firstLine = m.text
                                        .split('\n')
                                        .firstWhere(
                                          (l) => l.trim().length > 6,
                                          orElse: () => m.text,
                                        )
                                        .trim();
                                    setState(() {
                                      _shadows.insert(
                                        0,
                                        ShadowSentenceItem(
                                          id: DateTime.now()
                                              .microsecondsSinceEpoch
                                              .toString(),
                                          textDe: firstLine,
                                          mediaTitle: 'Elena Coach',
                                          createdAtMs: DateTime.now()
                                              .millisecondsSinceEpoch,
                                        ),
                                      );
                                    });
                                    LocalStore.saveShadows(_shadows);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          '⭐ تم حفظ الجملة في الشادوينغ!',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.bookmark_add_outlined,
                                    size: 15,
                                    color: kGold,
                                  ),
                                  label: const Text(
                                    'حفظ للشادوينغ',
                                    style: TextStyle(fontSize: 11, color: kGold),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_elenaBusy)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'Elena تكتب ردّها...',
              style: TextStyle(fontSize: 11, color: kPurple),
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          color: kCard,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _elenaInputCtrl,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'اكتب بالألمانية أو العربية لـ Elena...',
                    filled: true,
                    fillColor: kBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton.small(
                backgroundColor: kPurple,
                foregroundColor: Colors.white,
                onPressed:
                    _elenaBusy ? null : () => _sendToElena(_elenaInputCtrl.text),
                child: const Icon(Icons.send, size: 18),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== YOUTUBE & DUAL SUBS ====================

  String _extractVideoId(String url) {
    final m = RegExp(r'(?:v=|youtu\.be/|shorts/)([A-Za-z0-9_-]{11})')
        .firstMatch(url);
    return m?.group(1) ?? '';
  }

  void _syncAiOverlayForTime(String currentUrl, int ms) {
    if (!_aiOverlayEnabled) return;
    MediaSourceItem? target = _activeOverlayMedia;
    final curVid = _extractVideoId(currentUrl);
    if (curVid.isNotEmpty) {
      for (final m in _mediaList) {
        if (_extractVideoId(m.url) == curVid) {
          target = m;
          break;
        }
      }
    }
    if (target == null) return;
    final cues =
        target.cues.isNotEmpty ? target.cues : _parseTimedCues(target.srtText);
    if (cues.isEmpty) return;

    TimedCue? hit;
    for (final c in cues) {
      if (ms >= c.startMs && ms <= c.endMs) {
        hit = c;
        break;
      }
    }
    final newDe = hit?.text ?? '';
    final newAr = hit?.textAr ?? '';
    if (newDe != _liveAiDe || newAr != _liveAiAr) {
      setState(() {
        _activeOverlayMedia = target;
        _liveAiDe = newDe;
        _liveAiAr = newAr;
      });
    }
  }

  void _openLessonInYoutubeWithAi(MediaSourceItem media) {
    if (media.url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ لا يوجد رابط يوتيوب محفوظ لهذا الدرس.')),
      );
      return;
    }
    setState(() {
      _activeOverlayMedia = media;
      _aiOverlayEnabled = true;
      _liveAiDe = media.hasAiTranslation
          ? '▶️ شغّل الفيديو لتظهر الترجمة الثنائية (AI) متزامنة...'
          : '⚠️ لم تُترجم هذا الدرس بـ AI بعد (سيظهر الألماني فقط)';
      _liveAiAr = '';
      _mediaSubTab = 0;
      _ensureWebViewInit();
    });
    try {
      _webCtrl?.loadRequest(Uri.parse(media.url.trim()));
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
      _webError = false;
      ctrl.loadRequest(Uri.https('m.youtube.com', '/'));
    } catch (_) {
      _webCtrl = null;
      _webError = true;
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
      if (decoded['type'] == 'video_time') {
        final url = (decoded['url'] ?? '').toString();
        final ms = int.tryParse('${decoded['ms'] ?? 0}') ?? 0;
        _syncAiOverlayForTime(url, ms);
        return;
      }

      final url = (decoded['url'] ?? '').toString().trim();
      final title = (decoded['title'] ?? 'مقطع يوتيوب').toString().trim();
      String text = (decoded['text'] ?? '').toString().trim();
      final err = decoded['error']?.toString();

      if ((text.isEmpty && url.contains('youtube.com')) ||
          (text.isEmpty && url.contains('youtu.be'))) {
        final fallback = await _fetchTimedSrtViaExplode(url);
        if (fallback != null && fallback.isNotEmpty) text = fallback;
      }

      setState(() => _webExtracting = false);

      if (text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ ${err ?? 'شغّل الفيديو وفعّل الترجمة (CC) لثانية ثم اضغط السحب.'}',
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
        cues: _parseTimedCues(text),
      );
      setState(() {
        _mediaList.insert(0, item);
        _activeOverlayMedia = item;
        _mediaSubTab = 1;
      });
      await LocalStore.saveMedia(_mediaList);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ تم سحب السكربت! يمكنك الآن ترجمته أو تحليله عبر AI.'),
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _webExtracting = false);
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
          if (nextSt > stMs && enMs > nextSt) enMs = nextSt;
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
              for (const ev of (j.events || [])) {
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
            const doc = new DOMParser().parseFromString(raw, 'text/xml');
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
              const srt = parseRawToSrt(await resp.text());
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
      if (mounted) setState(() => _webExtracting = false);
    }
  }

  // ==================== BACKUP & STORAGE ====================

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
        setState(() => _detectedClipJson = cleaned);
      }
    } catch (_) {}
  }

  Future<void> _createFullZipBackup() async {
    setState(() => _backupBusy = true);
    try {
      final archive = Archive();
      final bundle = jsonEncode({
        'version': 11,
        'exported_at_ms': DateTime.now().millisecondsSinceEpoch,
        'meta': {
          'xp': _xp,
          'active_provider': _activeProvider,
          'provider_keys': _providerKeys,
          'provider_models': _providerModels,
          'ai_smart_groups': _aiSmartGroupsRaw,
          'elena_memory': _elenaMemory,
          'elena_messages': _elenaMessages.map((e) => e.toJson()).toList(),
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
        dialogTitle: 'حفظ النسخة الاحتياطية الشاملة ARISE',
        fileName: 'arise_backup_$stamp.zip',
        bytes: Uint8List.fromList(zipBytes),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ تم حفظ النسخة الشاملة (${_vocab.length} كلمة + $audioCount صوت + ذاكرة Elena)!',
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
        throw Exception('ملف النسخة غير صالح');
      }

      final decoded = jsonDecode(dataJsonStr);
      if (decoded is! Map) throw Exception('صيغة البيانات غير صالحة');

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
        _applyMetaMap(meta);
      });
      await _saveData();
      await LocalStore.saveMedia(_mediaList);
      _prepareTrainingRound();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ تمت الاستعادة: ${_vocab.length} كلمة، ${_shadows.length} جملة، و ${restoredAudioMap.length} صوت!',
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                  '💾 النسخ الاحتياطي والاستعادة الشاملة',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: kCyan,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'ملف ZIP يحفظ كل شيء: الكلمات، الدروس، السكربتات، ذاكرة Elena، مجموعات الدراسة الذكية، وملفات الصوت.',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                const SizedBox(height: 14),
                DuoButton(
                  label: _backupBusy
                      ? 'جارٍ التجهيز...'
                      : 'تصدير نسخة احتياطية كاملة (.zip)',
                  icon: Icons.archive,
                  color: kPurple,
                  shadowColor: kPurpleDark,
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
                  color: kCyan,
                  shadowColor: kCyanDark,
                  textColor: Colors.black,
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

  // ==================== AUDIO & MEDIA ACTIONS ====================

  Future<int> _retroLinkAudioToMedia(MediaSourceItem media) async {
    if (media.audioPath.isEmpty) return 0;
    int linked = 0;
    for (final v in _vocab) {
      if (v.mediaId == media.id || (v.audioPath.isEmpty && v.audioEndMs > 0)) {
        v.mediaId = media.id;
        v.audioPath = media.audioPath;
        linked++;
      }
    }
    for (final s in _shadows) {
      if (s.mediaId == media.id ||
          s.mediaTitle == media.title ||
          (s.audioPath.isEmpty && s.endMs > 0)) {
        s.mediaId = media.id;
        s.audioPath = media.audioPath;
        linked++;
      }
    }
    if (linked > 0) await _saveData();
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
            content: Text('⚠️ ملف الصوت غير موجود. أرفق الصوت للدرس أولاً.'),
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
      final safetyMs = (spanMs / _playbackRate).round() + 1000;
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
    }
  }

  Future<void> _stopAudio() async {
    _audioSafetyTimer?.cancel();
    _onSegmentComplete = null;
    _activeEndMs = 0;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    if (mounted) setState(() => _playingKey = null);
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
      setState(() => media.audioPath = dest.path);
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
    if (_shadows.any((s) => s.textDe.toLowerCase() == ex.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ℹ️ هذا المثال محفوظ مسبقاً في الشادوينغ.')),
      );
      return;
    }
    setState(() {
      _shadows.insert(
        0,
        ShadowSentenceItem(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          textDe: ex,
          textAr: v.exampleAr,
          mediaId: v.mediaId,
          mediaTitle: v.displayForm,
          audioPath: v.audioPath,
          startMs: v.audioStartMs,
          endMs: v.audioEndMs,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    });
    LocalStore.saveShadows(_shadows);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('⭐ تم حفظ المثال في شاشة تدريب الشادوينغ!')),
    );
  }

  Future<void> _translateScriptViaAi(MediaSourceItem media) async {
    if (!_hasAnyApiKey) {
      _openApiSettingsDialog();
      return;
    }
    final cues =
        media.cues.isNotEmpty ? media.cues : _parseTimedCues(media.srtText);
    if (cues.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ لا يوجد نص سكربت لترجمته.')),
      );
      return;
    }

    setState(() {
      _apiBusy = true;
      _apiProgressText = '🤖 جاري ترجمة السكربت ثنائياً عبر AI...';
    });

    const int batchSize = 30;
    int translatedCount = 0;
    String lastErr = '';

    for (int i = 0; i < cues.length; i += batchSize) {
      final slice = cues.sublist(i, min(i + batchSize, cues.length));
      final sliceText = slice.map((c) => '[${c.index}] ${c.text}').join('\n');
      final prompt =
          '''أنت مترجم لغوي ألماني-عربي محترف. ترجم الأسطر الألمانية التالية بدقة سياقية طبيعية (B2/C1).
أرجع النتيجة بصيغة JSON كقائمة كائنات فقط:
{"translations": [{"index": 1, "translation": "الترجمة العربية السياقية"}]}

الأسطر:
$sliceText''';

      final res = await _callAiWithFailover(prompt: prompt, expectJson: true);
      if (res.ok) {
        try {
          final decoded = jsonDecode(_extractJsonPayload(res.text));
          final List transList = decoded is List
              ? decoded
              : (decoded is Map && decoded['translations'] is List
                  ? decoded['translations'] as List
                  : []);
          final transMap = {
            for (final item in transList.whereType())
              int.tryParse('${item['index']}') ?? 0:
                  (item['translation'] ?? '').toString().trim()
          };
          for (final c in slice) {
            final tr = transMap[c.index];
            if (tr != null && tr.isNotEmpty) {
              c.textAr = tr;
              translatedCount++;
            }
          }
        } catch (_) {}
      } else {
        lastErr = res.error;
      }
      if (!mounted) break;
      await Future.delayed(const Duration(milliseconds: 500));
    }

    media.cues = cues;
    await LocalStore.saveMedia(_mediaList);

    if (mounted) {
      setState(() {
        _apiBusy = false;
        _apiProgressText = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            translatedCount > 0
                ? '✅ تم ترجمة $translatedCount سطر ثنائياً بنجاح!'
                : '⚠️ فشلت الترجمة: $lastErr',
          ),
        ),
      );
    }
  }

  Future<void> _analyzeViaAi(MediaSourceItem media) async {
    if (!_hasAnyApiKey) {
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
      _apiProgressText = '🤖 جاري التحليل الشامل: دفعة 1 من ${chunks.length}...';
    });

    int successChunks = 0;
    String lastErr = '';
    for (int i = 0; i < chunks.length; i++) {
      if (!mounted) break;
      setState(() {
        _apiProgressText =
            '🤖 جاري التحليل الشامل 100%: دفعة ${i + 1} من ${chunks.length}...';
      });
      final res = await _callAiWithFailover(
        prompt: _buildChunkPrompt(media.title, chunks[i]),
        expectJson: true,
      );
      if (res.ok) {
        _analyzeOrImport(
          res.text,
          commit: true,
          linkedMediaId: media.id,
          linkedAudioPath: media.audioPath,
          linkedMediaTitle: media.title,
        );
        successChunks++;
      } else {
        lastErr = res.error;
      }
      if (i + 1 < chunks.length) {
        await Future.delayed(const Duration(milliseconds: 800));
      }
    }

    if (mounted) {
      setState(() {
        _apiBusy = false;
        _apiProgressText = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            successChunks > 0
                ? '✅ اكتمل التحليل ($successChunks / ${chunks.length} دفعة) وتم دمج المفردات!'
                : '⚠️ تعذّر التحليل: $lastErr',
          ),
        ),
      );
    }
  }

  void _applyMetaMap(JsonMap meta) {
    final ap = (meta['active_provider'] ?? '').toString();
    if (kProviders.contains(ap)) _activeProvider = ap;

    if (meta['provider_keys'] is Map) {
      _providerKeys = Map<String, String>.from(
        (meta['provider_keys'] as Map).map(
          (k, v) => MapEntry(k.toString(), v.toString()),
        ),
      );
    } else if ((meta['api_key'] ?? '').toString().isNotEmpty) {
      _providerKeys['gemini'] = meta['api_key'].toString();
    }

    if (meta['provider_models'] is Map) {
      final m = Map<String, String>.from(
        (meta['provider_models'] as Map).map(
          (k, v) => MapEntry(k.toString(), v.toString()),
        ),
      );
      _providerModels = {...kDefaultModels, ...m};
    } else if ((meta['api_model'] ?? '').toString().isNotEmpty) {
      _providerModels['gemini'] = meta['api_model'].toString();
    }

    if (meta['ai_smart_groups'] is List) {
      _aiSmartGroupsRaw = (meta['ai_smart_groups'] as List)
          .whereType()
          .map((e) => JsonMap.from(e))
          .toList();
    }
    _elenaMemory = (meta['elena_memory'] ?? _elenaMemory).toString();
    if (meta['elena_messages'] is List) {
      _elenaMessages = (meta['elena_messages'] as List)
          .whereType()
          .map((e) => ChatMessage.fromJson(JsonMap.from(e)))
          .toList();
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
      _applyMetaMap(meta);
      _mediaList = media;
      _shadows = shadows;
    });
    _prepareTrainingRound();
  }

  Future<void> _saveMeta() async {
    await LocalStore.saveMeta({
      'xp': _xp,
      'active_provider': _activeProvider,
      'provider_keys': _providerKeys,
      'provider_models': _providerModels,
      'ai_smart_groups': _aiSmartGroupsRaw,
      'elena_memory': _elenaMemory,
      'elena_messages': _elenaMessages.map((e) => e.toJson()).toList(),
    });
  }

  Future<void> _saveData() async {
    final ok = await LocalStore.save(_vocab);
    await _saveMeta();
    await LocalStore.saveShadows(_shadows);
    if (!mounted) return;
    setState(() => _storageOk = ok);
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
    return '''أنت محلل لغوي ألماني شامل ودقيق لتطبيق ARISE THE SYSTEM DE (تحضير Goethe B2 و Fachsprachenprüfung).
المهمة: حلّل المقطع الموقّت التالي بالكامل واستخرج كل كلمة ألمانية فريدة، وأرجع النتيجة بصيغة JSON فقط.

القواعد:
1. استخرج كل كلمة ألمانية فريدة وأرجعها لأصلها (lemma).
2. حدّد النوع في "type" من: "Nomen", "Trennbares Verb", "Verb", "Adjektiv", "Adverb", "Redewendung", "Ausdruck".
3. الترجمة العربية (translation_ar) سياقية دقيقة.
4. فرّق بين "general" و "medical" (مع medical_lay للمصطلح الطبي).
5. حدّد المستوى (A1/A2/B1/B2/C1) و example_de و example_ar و audio_start_ms و audio_end_ms.
6. استخرج 2 إلى 4 جمل نموذجية في shadowing_sentences.
7. استبعد الكلمات الموجودة مسبقاً: [$existingLemmas]

الصيغة:
{
  "vocabulary": [
    {
      "lemma": "losfahren",
      "display_form": "los|fahren",
      "type": "Trennbares Verb",
      "domain": "general",
      "medical_lay": "",
      "level": "B1",
      "translation_ar": "ينطلق",
      "example_de": "...",
      "example_ar": "...",
      "audio_start_ms": 12000,
      "audio_end_ms": 15500,
      "occurrences": 1
    }
  ],
  "shadowing_sentences": [
    {"text_de": "...", "text_ar": "...", "start_ms": 12000, "end_ms": 15500}
  ]
}

عنوان الفيديو: $title
المقطع الموقّت:
$chunkSrt''';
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
    if (!kWordTypes.contains(selectedType)) selectedType = 'Nomen';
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                          color: kCyan,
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
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: kCyan,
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
                      const SizedBox(height: 6),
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
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('استبدال البنك الحالي بالكامل'),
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
                            border: Border.all(color: kCyan),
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
                              color: kBg,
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
                                        child: Text(
                                          t,
                                          style: const TextStyle(fontSize: 12),
                                        ),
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
                      const SizedBox(height: 12),
                      DuoButton(
                        label: isEdit ? 'حفظ التعديلات' : 'حفظ الكلمة',
                        icon: Icons.check,
                        color: kGreen,
                        shadowColor: kGreenDark,
                        onPressed: () {
                          final de = deCtrl.text.trim();
                          if (de.isEmpty) return;
                          if (isEdit) {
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
                            setState(() {
                              _vocab.insert(
                                0,
                                VocabItem(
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
                                ),
                              );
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
      return '❌ خطأ في صيغة JSON';
    }
  }

  void _toggleDomain(VocabItem item) {
    setState(() {
      item.domain = item.domain == 'medical' ? 'general' : 'medical';
    });
    _saveData();
  }

  void _deleteItem(VocabItem item) {
    setState(() => _vocab.remove(item));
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
    if (_dueOnlyTraining) list = list.where((v) => v.isDue).toList();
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
      final current = pool[_cardIndex % pool.length];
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
      final opts = [correct, ...distractors.take(3)]..shuffle(_rng);
      _quizOptions = opts;
    } else if (_trainingMode == 3) {
      final copy = VocabList.from(pool)..shuffle(_rng);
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
      _setBotReaction('happy', 'ممتاز! تقدم ثابت نحو B2 (+5 XP)');
    } else {
      item.reps += 2;
      nextDays = item.intervalDays <= 0 ? 4 : item.intervalDays * 2;
      xpGain = 10;
      _setBotReaction('happy', 'إتقان فوري! (+10 XP)');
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
      _setBotReaction('oops', 'جرّب مطابقة أخرى.');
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                    '▶️ إضافة درس / ملف SRT جديد',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: kCyan,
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
                      labelText: 'رابط يوتيوب (للمشاهدة والربط)',
                      filled: true,
                      fillColor: kBg,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: srtCtrl,
                    maxLines: 5,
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
                      final srt = srtCtrl.text.trim();
                      final item = MediaSourceItem(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        title: titleCtrl.text.trim().isEmpty
                            ? 'درس ألماني'
                            : titleCtrl.text.trim(),
                        url: urlCtrl.text.trim(),
                        srtText: srt,
                        createdAtMs: DateTime.now().millisecondsSinceEpoch,
                        cues: _parseTimedCues(srt),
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
    if (_shadows.any((s) => s.textDe.toLowerCase() == cue.text.toLowerCase())) {
      return false;
    }
    setState(() {
      _shadows.insert(
        0,
        ShadowSentenceItem(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          textDe: cue.text,
          textAr: cue.textAr,
          mediaId: media.id,
          mediaTitle: media.title,
          audioPath: media.audioPath,
          startMs: cue.startMs,
          endMs: cue.endMs,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    });
    LocalStore.saveShadows(_shadows);
    return true;
  }

  void _openShadowingReader(MediaSourceItem media) {
    final cues =
        media.cues.isNotEmpty ? media.cues : _parseTimedCues(media.srtText);
    int activeIdx = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: kBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final currentCue = cues.isNotEmpty ? cues[activeIdx] : null;
          final canPlay =
              currentCue != null && currentCue.hasTiming && media.hasAudioFile;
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
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: kCyan,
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
                            borderRadius: BorderRadius.circular(16),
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
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: exists
                                              ? kGreen.withAlpha(35)
                                              : kBg,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: exists ? kGreen : kBorder,
                                          ),
                                        ),
                                        child: Text(
                                          rawWord,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color:
                                                exists ? kGreen : Colors.white,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              if (currentCue.textAr.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  currentCue.textAr,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: kGold,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: DuoButton(
                                      label: _playingKey ==
                                              'cue_${media.id}_$activeIdx'
                                          ? 'إيقاف'
                                          : 'استماع',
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
                                      label: isSaved
                                          ? '✅ تم الحفظ'
                                          : 'حفظ الجملة',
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
                              const SizedBox(height: 8),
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
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView.builder(
                            itemCount: cues.length,
                            itemBuilder: (_, idx) {
                              final isCurrent = idx == activeIdx;
                              return ListTile(
                                dense: true,
                                tileColor: isCurrent
                                    ? kCyan.withAlpha(25)
                                    : null,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                title: Text(
                                  cues[idx].text,
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isCurrent ? kCyan : Colors.white70,
                                  ),
                                ),
                                subtitle: cues[idx].textAr.isNotEmpty
                                    ? Text(
                                        cues[idx].textAr,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: kGold,
                                        ),
                                      )
                                    : null,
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
                if (cur.id == s.id) _startShadowPlaybackWithCountdown(cur);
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
          '🎧 لا توجد جمل شادوينغ بعد\nاحفظ جملة من أي درس أو من Elena للتدريب هنا',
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
              borderRadius: BorderRadius.circular(20),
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
                        color: kCyan,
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
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '🎙️ دورك ردّد الآن: $_shadowCountdownSec ث',
                          style: const TextStyle(
                            fontSize: 11,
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
                const SizedBox(height: 14),
                if (!_shadowHideDe)
                  Text(
                    s.textDe,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  )
                else
                  const Text(
                    '🎧 استمع وردّد النص',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.white54),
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
                      : (s.hasAudio
                          ? 'استماع وترديد (Shadowing)'
                          : 'بلا ملف صوتي'),
                  icon: isPlaying ? Icons.stop : Icons.volume_up,
                  color: isPlaying ? kRed : kGreen,
                  shadowColor: isPlaying ? kRedDark : kGreenDark,
                  onPressed: s.hasAudio
                      ? () => _startShadowPlaybackWithCountdown(s)
                      : null,
                ),
                if (s.hasAudio) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                    decoration: BoxDecoration(
                      color: kBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'ضبط دقيق: ${(s.startMs / 1000).toStringAsFixed(1)}s ➔ ${(s.endMs / 1000).toStringAsFixed(1)}s',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white60,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            TextButton(
                              onPressed: () {
                                setState(
                                    () => s.startMs = max(0, s.startMs - 100));
                                LocalStore.saveShadows(_shadows);
                              },
                              child: const Text(
                                '-0.1s',
                                style: TextStyle(fontSize: 10, color: kCyan),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  if (s.startMs + 100 < s.endMs) {
                                    s.startMs += 100;
                                  }
                                });
                                LocalStore.saveShadows(_shadows);
                              },
                              child: const Text(
                                '+0.1s',
                                style: TextStyle(fontSize: 10, color: kCyan),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  if (s.endMs - 100 > s.startMs) {
                                    s.endMs -= 100;
                                  }
                                });
                                LocalStore.saveShadows(_shadows);
                              },
                              child: const Text(
                                '-0.1s ن',
                                style: TextStyle(fontSize: 10, color: kGold),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() => s.endMs += 100);
                                LocalStore.saveShadows(_shadows);
                              },
                              child: const Text(
                                '+0.1s ن',
                                style: TextStyle(fontSize: 10, color: kGold),
                              ),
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
                  color: kCyan,
                  shadowColor: kCyanDark,
                  textColor: Colors.black,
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
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: kCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: kBorder, width: 1.2),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                s.textDe,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              if (s.textAr.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  s.textAr,
                                  style: const TextStyle(
                                    fontSize: 12,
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
                                      verticalPadding: 7,
                                      fontSize: 11,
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
                                      'تدرّب',
                                      style: TextStyle(fontSize: 11),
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
    if (_mediaSubTab == 0 && _webCtrl == null && !_webError) {
      _ensureWebViewInit();
    }
    final ctrl = _webCtrl;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  showCheckmark: false,
                  label: const Center(
                    child: Text('يوتيوب', style: TextStyle(fontSize: 11)),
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
                      style: const TextStyle(fontSize: 11),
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
                backgroundColor: kCyan,
                foregroundColor: Colors.black,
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
                          if (await ctrl.canGoBack()) await ctrl.goBack();
                        },
                ),
                Expanded(
                  child: DuoButton(
                    label:
                        _aiOverlayEnabled ? 'ترجمة AI: ON' : 'ترجمة AI فوق الفيديو',
                    icon: Icons.subtitles,
                    color: _aiOverlayEnabled ? kPurple : kCard,
                    shadowColor: _aiOverlayEnabled ? kPurpleDark : kBorder,
                    verticalPadding: 8,
                    fontSize: 10.5,
                    onPressed: ctrl == null
                        ? null
                        : () {
                            setState(() {
                              _aiOverlayEnabled = !_aiOverlayEnabled;
                              if (!_aiOverlayEnabled) {
                                _liveAiDe = '';
                                _liveAiAr = '';
                              } else if (_liveAiDe.isEmpty) {
                                _liveAiDe =
                                    '▶️ شغّل الفيديو لمزامنة ترجمة AI المحفوظة...';
                              }
                            });
                            ctrl.runJavaScript(_jsInterceptor);
                          },
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: DuoButton(
                    label: _webExtracting ? 'يسحب...' : 'سحب السكربت',
                    icon: Icons.download,
                    color: kGreen,
                    shadowColor: kGreenDark,
                    verticalPadding: 8,
                    fontSize: 10.5,
                    onPressed: (_webExtracting || ctrl == null)
                        ? null
                        : _extractCaptionsFromWebView,
                  ),
                ),
              ],
            ),
          ),
          if (_aiOverlayEnabled)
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
                            children:
                                (_liveAiDe.isEmpty ? '—' : _liveAiDe)
                                    .split(RegExp(r'\s+'))
                                    .map((w) {
                              final clean = w.replaceAll(
                                RegExp(
                                  r'^[^A-Za-zÄÖÜäöüß]+|[^A-Za-zÄÖÜäöüß]+$',
                                ),
                                '',
                              );
                              return InkWell(
                                onTap: clean.length < 2
                                    ? null
                                    : () => _openImportDialog(
                                          prefillWord: clean,
                                          prefillExample: _liveAiDe,
                                        ),
                                child: Text(
                                  '$w ',
                                  style: const TextStyle(
                                    fontSize: 13.5,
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
                        icon: Icon(
                          _aiOverlayHideAr
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 18,
                          color: kGold,
                        ),
                        onPressed: () => setState(
                          () => _aiOverlayHideAr = !_aiOverlayHideAr,
                        ),
                      ),
                    ],
                  ),
                  if (!_aiOverlayHideAr && _liveAiAr.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      _liveAiAr,
                      style: const TextStyle(fontSize: 12.5, color: kGold),
                    ),
                  ],
                ],
              ),
            ),
          Expanded(
            child: ctrl != null
                ? WebViewWidget(controller: ctrl)
                : Center(
                    child: DuoButton(
                      label: 'إعادة تشغيل متصفح يوتيوب',
                      color: kCyan,
                      shadowColor: kCyanDark,
                      textColor: Colors.black,
                      onPressed: () {
                        setState(() {
                          _webError = false;
                          _ensureWebViewInit();
                        });
                      },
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
                      '📚 لا توجد دروس مضافة بعد\nافتح تبويب يوتيوب واسحب السكربت أو اضغط +',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _mediaList.length,
                    itemBuilder: (_, i) {
                      final m = _mediaList[i];
                      final hasAudio = m.hasAudioFile;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: kCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: hasAudio ? kGreen.withAlpha(120) : kBorder,
                            width: 1.2,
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
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: hasAudio
                                        ? kGreen.withAlpha(35)
                                        : kBg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    hasAudio ? '🔊 صوت متصل' : '🔇 بلا صوت',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: hasAudio ? kGreen : Colors.white54,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: DuoButton(
                                    label: 'نسخ رابط الفيديو 🔗',
                                    icon: Icons.copy,
                                    color: kBg,
                                    shadowColor: kBorder,
                                    verticalPadding: 8,
                                    fontSize: 10.5,
                                    onPressed: () {
                                      Clipboard.setData(
                                          ClipboardData(text: m.url));
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            '✅ تم نسخ رابط الفيديو للحافظة!',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DuoButton(
                                    label: 'إرفاق ملف الصوت 🔊',
                                    icon: Icons.audio_file,
                                    color: kBg,
                                    shadowColor: kBorder,
                                    verticalPadding: 8,
                                    fontSize: 10.5,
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
                                    label: m.hasAiTranslation
                                        ? '✅ مترجم (إعادة ترجمة)'
                                        : 'ترجمة السكربت (AI)',
                                    icon: Icons.g_translate,
                                    color: kPurple,
                                    shadowColor: kPurpleDark,
                                    verticalPadding: 8,
                                    fontSize: 10.5,
                                    onPressed: _apiBusy
                                        ? null
                                        : () => _translateScriptViaAi(m),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: DuoButton(
                                    label: 'تحليل المفردات (AI)',
                                    icon: Icons.bolt,
                                    color: kCyan,
                                    shadowColor: kCyanDark,
                                    textColor: Colors.black,
                                    verticalPadding: 8,
                                    fontSize: 10.5,
                                    onPressed: _apiBusy
                                        ? null
                                        : () => _analyzeViaAi(m),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (m.url.isNotEmpty) ...[
                                  Expanded(
                                    child: DuoButton(
                                      label: 'مشاهدة بترجمة AI 🎬',
                                      icon: Icons.ondemand_video,
                                      color: kGold,
                                      shadowColor: kGoldDark,
                                      textColor: Colors.black,
                                      verticalPadding: 9,
                                      fontSize: 11,
                                      onPressed: () =>
                                          _openLessonInYoutubeWithAi(m),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: DuoButton(
                                    label: 'قارئ السكربت 🎧',
                                    icon: Icons.headphones,
                                    color: kGreen,
                                    shadowColor: kGreenDark,
                                    verticalPadding: 9,
                                    fontSize: 11,
                                    onPressed: () => _openShadowingReader(m),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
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

  // ==================== MAP & TRAINING ====================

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

    final nodes = [
      {'key': 'A1', 'title': 'Goethe A1', 'medical': false, 'align': 0.0},
      {'key': 'A2', 'title': 'Goethe A2', 'medical': false, 'align': 0.45},
      {'key': 'B1', 'title': 'Goethe B1', 'medical': false, 'align': -0.45},
      {'key': 'B2', 'title': 'Goethe B2', 'medical': false, 'align': 0.45},
      {'key': 'C1', 'title': 'Goethe C1', 'medical': false, 'align': -0.45},
      {'key': 'MED', 'title': 'المصطلحات الطبية FSP', 'medical': true, 'align': 0.0},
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
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        HunterEvolutionWidget(xp: _xp),
        const SizedBox(height: 10),
        Row(
          children: [
            _statCard('إجمالي المفردات', '$total', kCyan),
            const SizedBox(width: 6),
            _statCard('مستحق للمراجعة', '$dueCount', kGold),
            const SizedBox(width: 6),
            _statCard('متقنة بالكامل', '$masteredCount', kGreen),
          ],
        ),
        const SizedBox(height: 18),
        const Center(
          child: Text(
            '🔮 مسار مستويات الصيّاد • اضغط للمراجعة والتدريب',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white70,
            ),
          ),
        ),
        const SizedBox(height: 12),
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
        : (isActive
            ? kGreen
            : (items.isNotEmpty ? kCyan : const Color(0xFF1E2B38)));
    final shadowColor = isMedical
        ? kPurpleDark
        : (isActive ? kGreenDark : (items.isNotEmpty ? kCyanDark : kBg));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Align(
        alignment: Alignment(alignX, 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (isActive) ...[
              const SystemBotWidget(mood: 'idle', size: 44),
              const SizedBox(width: 10),
            ],
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isActive)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: kCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kGreen, width: 1.2),
                    ),
                    child: const Text(
                      'المستوى النشط',
                      style: TextStyle(
                        fontSize: 10,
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
                    width: 76,
                    height: 76,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 74,
                          height: 74,
                          child: CircularProgressIndicator(
                            value: ratio,
                            strokeWidth: 5,
                            backgroundColor: kBorder,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(nodeColor),
                          ),
                        ),
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: nodeColor,
                            border: Border(
                              bottom: BorderSide(color: shadowColor, width: 4),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              isMedical ? '🩺' : keyName,
                              style: TextStyle(
                                fontSize: isMedical ? 22 : 18,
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
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${items.length} مفردة • مستحق $due',
                  style: const TextStyle(fontSize: 10, color: Colors.white54),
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
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kBorder, width: 1.2),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9.5, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStyledGermanWord(VocabItem item, {double fontSize = 17}) {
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
    final artColor = art == 'der' ? kCyan : (art == 'die' ? kPink : kGreen);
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

  Widget _buildSmartStudyView() {
    final groups = _buildSmartStudyGroups();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                showCheckmark: false,
                label: const Center(child: Text('الكل', style: TextStyle(fontSize: 11))),
                selected: _smartFilterTab == 0,
                onSelected: (_) => setState(() => _smartFilterTab = 0),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: ChoiceChip(
                showCheckmark: false,
                label: const Center(child: Text('عائلات الأفعال', style: TextStyle(fontSize: 11))),
                selected: _smartFilterTab == 1,
                onSelected: (_) => setState(() => _smartFilterTab = 1),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: ChoiceChip(
                showCheckmark: false,
                label: const Center(child: Text('مترادفات / AI', style: TextStyle(fontSize: 11))),
                selected: _smartFilterTab == 2,
                onSelected: (_) => setState(() => _smartFilterTab = 2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DuoButton(
          label: _apiBusy
              ? 'جاري التجميع الذكي...'
              : '✨ تجميع بنكك في مجموعات مترادفات عبر AI',
          icon: Icons.auto_awesome,
          color: kPurple,
          shadowColor: kPurpleDark,
          verticalPadding: 9,
          fontSize: 11.5,
          onPressed: _apiBusy ? null : _generateAiSmartGroups,
        ),
        const SizedBox(height: 10),
        Expanded(
          child: groups.isEmpty
              ? const Center(
                  child: Text(
                    '🧠 لا توجد مجموعات مترابطة بعد.\nأضف مزيداً من الأفعال والكلمات أو اضغط «تجميع عبر AI».',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, height: 1.5),
                  ),
                )
              : ListView.builder(
                  itemCount: groups.length,
                  itemBuilder: (_, i) {
                    final g = groups[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: g.category == 'ai'
                              ? kPurple
                              : (g.category == 'verb_family' ? kCyan : kGold),
                          width: 1.3,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            g.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            g.subtitle,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white60,
                            ),
                          ),
                          const Divider(color: kBorder, height: 16),
                          for (final item in g.items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.displayForm,
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: kCyan,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.translationAr.isEmpty
                                          ? '—'
                                          : item.translationAr,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: kGold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DuoButton(
                                  label: 'صعب',
                                  color: kRed,
                                  shadowColor: kRedDark,
                                  verticalPadding: 7,
                                  fontSize: 11,
                                  onPressed: () => _masterSmartGroup(g, 0),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: DuoButton(
                                  label: 'جيد',
                                  color: kCyan,
                                  shadowColor: kCyanDark,
                                  textColor: Colors.black,
                                  verticalPadding: 7,
                                  fontSize: 11,
                                  onPressed: () => _masterSmartGroup(g, 1),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: DuoButton(
                                  label: 'أتممت المجموعة ✅',
                                  color: kGreen,
                                  shadowColor: kGreenDark,
                                  verticalPadding: 7,
                                  fontSize: 11,
                                  onPressed: () => _masterSmartGroup(g, 2),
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

  Widget _buildTrainingTab() {
    final pool = _trainingPool;
    final progress =
        pool.isEmpty ? 0.0 : ((_cardIndex % pool.length) + 1) / pool.length;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: kCard,
              valueColor: const AlwaysStoppedAnimation<Color>(kCyan),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final entry in [
                  {'i': 0, 'l': 'SRS'},
                  {'i': 4, 'l': '🧠 دراسة ذكية'},
                  {'i': 1, 'l': 'اختيار'},
                  {'i': 2, 'l': 'الأداة'},
                  {'i': 3, 'l': 'توصيل'},
                ]) ...[
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(entry['l'] as String),
                    selected: _trainingMode == entry['i'],
                    onSelected: (_) {
                      setState(() {
                        _trainingMode = entry['i'] as int;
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
          if (_trainingMode != 4) ...[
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
                    const SizedBox(width: 5),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBorder),
            ),
            child: Row(
              children: [
                SystemBotWidget(mood: _botMood, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _botMessage,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _trainingMode == 4
                ? _buildSmartStudyView()
                : (pool.isEmpty
                    ? const Center(
                        child: Text(
                          'لا توجد كلمات مطابقة لخيارات التدريب الحالية.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white60),
                        ),
                      )
                    : _trainingMode == 0
                        ? _buildSrsCard(pool[_cardIndex % pool.length])
                        : _trainingMode == 1
                            ? _buildQuizCard(pool[_cardIndex % pool.length])
                            : _trainingMode == 2
                                ? _buildArticleCard(
                                    pool[_cardIndex % pool.length],
                                  )
                                : _buildMatchCard()),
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
            borderRadius: BorderRadius.circular(18),
            child: GestureDetector(
              onTap: () => setState(() => _showAnswer = !_showAnswer),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kBorder, width: 2),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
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
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${item.level} • ${item.type}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: kCyan,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildStyledGermanWord(item, fontSize: 22),
                      if (_showAnswer) ...[
                        const SizedBox(height: 14),
                        const Divider(color: kBorder),
                        const SizedBox(height: 8),
                        Text(
                          item.translationAr.isEmpty ? '—' : item.translationAr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: kGold,
                          ),
                        ),
                        if (item.medicalLay.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            '🩺 ↔ ${item.medicalLay}',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 13,
                              color: kPurple,
                            ),
                          ),
                        ],
                        if (item.exampleDe.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: kBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  item.exampleDe,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.white,
                                  ),
                                ),
                                if (item.exampleAr.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.exampleAr,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.white60,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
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
                                    verticalPadding: 8,
                                    fontSize: 11.5,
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
                                  verticalPadding: 8,
                                  fontSize: 11.5,
                                  onPressed: () =>
                                      _saveVocabExampleAsShadow(item),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ] else ...[
                        const SizedBox(height: 28),
                        const Text(
                          'اضغط لإظهار المعنى',
                          style: TextStyle(fontSize: 12, color: Colors.white38),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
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
              const SizedBox(width: 6),
              Expanded(
                child: DuoButton(
                  label: 'جيد',
                  color: kCyan,
                  shadowColor: kCyanDark,
                  textColor: Colors.black,
                  onPressed: () => _rateCard(item, 1),
                ),
              ),
              const SizedBox(width: 6),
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
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorder, width: 2),
            ),
            child: _buildStyledGermanWord(item, fontSize: 20),
          ),
          const SizedBox(height: 12),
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
              color: kCyan,
              shadowColor: kCyanDark,
              textColor: Colors.black,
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
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kBorder, width: 2),
          ),
          child: Column(
            children: [
              Text(
                item.nounWithoutArticle,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.translationAr,
                style: const TextStyle(fontSize: 15, color: kGold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            {'a': 'der', 'c': kCyan, 's': kCyanDark},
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
                  fontSize: 16,
                  verticalPadding: 12,
                  onPressed: _selectedAnswer != null
                      ? null
                      : () {
                          setState(() => _selectedAnswer = art);
                          if (art == correct) {
                            _addXp(5);
                            _setBotReaction('happy', 'أداة صحيحة! (+5 XP)');
                          } else {
                            _setBotReaction(
                              'oops',
                              'الأداة الصحيحة هي: $correct',
                            );
                          }
                        },
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (_selectedAnswer != null)
          DuoButton(
            label: 'الاسم التالي',
            color: kCyan,
            shadowColor: kCyanDark,
            textColor: Colors.black,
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
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              _wrongPairNote!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kRed, fontSize: 12),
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
                            ? kGreen.withAlpha(50)
                            : (picked ? kCyan : kCard),
                        shadowColor:
                            done ? kBg : (picked ? kCyanDark : kBorder),
                        textColor: picked ? Colors.black : Colors.white,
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
                            ? kGreen.withAlpha(50)
                            : (picked ? kGold : kCard),
                        shadowColor:
                            done ? kBg : (picked ? kGoldDark : kBorder),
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
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(
                    () => medicalOnly ? _medSearch = val : _searchQuery = val,
                  ),
                  decoration: InputDecoration(
                    hintText: medicalOnly
                        ? 'بحث في المصطلحات الطبية FSP...'
                        : 'بحث في البنك العام...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: kCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton.small(
                backgroundColor: medicalOnly ? kPurple : kCyan,
                foregroundColor: Colors.black,
                onPressed: () => _openImportDialog(defaultMedical: medicalOnly),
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
                        ? '🩺 لا توجد مصطلحات طبية مطابقة'
                        : '📚 لا توجد كلمات مطابقة',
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
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color:
                              medicalOnly ? kPurple.withAlpha(80) : kBorder,
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: kBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${v.level} • ${v.type}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: kCyan,
                                  ),
                                ),
                              ),
                              if (v.isDue) ...[
                                const SizedBox(width: 6),
                                const Text(
                                  '⏰ مستحق',
                                  style: TextStyle(fontSize: 10, color: kGold),
                                ),
                              ],
                              const Spacer(),
                              Text(
                                '🔁 ×${v.occurrences}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white54,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _buildStyledGermanWord(v, fontSize: 16),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            v.translationAr.isEmpty ? '—' : v.translationAr,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: kGold,
                            ),
                          ),
                          if (v.medicalLay.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '🩺 ↔ ${v.medicalLay}',
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: kPurple,
                                ),
                              ),
                            ),
                          ],
                          if (v.exampleDe.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: kBg,
                                borderRadius: BorderRadius.circular(10),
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
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(
                                          Icons.bookmark_add_outlined,
                                          color: kGold,
                                          size: 18,
                                        ),
                                        onPressed: () =>
                                            _saveVocabExampleAsShadow(v),
                                      ),
                                      if (v.hasAudio)
                                        Container(
                                          margin:
                                              const EdgeInsets.only(right: 4),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isPlaying ? kRed : kGreen,
                                          ),
                                          child: IconButton(
                                            constraints: const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 32,
                                            ),
                                            padding: EdgeInsets.zero,
                                            icon: Icon(
                                              isPlaying
                                                  ? Icons.stop
                                                  : Icons.volume_up,
                                              color: Colors.white,
                                              size: 17,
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
                                    const SizedBox(height: 3),
                                    Text(
                                      v.exampleAr,
                                      style: const TextStyle(
                                        fontSize: 10.5,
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
                                      size: 17,
                                      color: kRed,
                                    ),
                                    onPressed: () => _deleteItem(v),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 17,
                                      color: kCyan,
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
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: kCyan,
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
      _buildElenaTab(),
      _buildMediaTab(),
      _buildVocabList(medicalOnly: true),
      _buildVocabList(medicalOnly: false),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: Text(
          _storageOk ? 'ARISE • THE SYSTEM DE' : 'ARISE • وضع الذاكرة',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: kCyan,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'إعدادات Multi-AI',
            icon: Icon(
              Icons.settings,
              color: _hasAnyApiKey ? kGreen : Colors.white70,
            ),
            onPressed: _openApiSettingsDialog,
          ),
          IconButton(
            tooltip: 'نسخ احتياطي واستعادة (.zip)',
            icon: const Icon(Icons.save_alt, color: kGold),
            onPressed: _openBackupSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_apiProgressText.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              color: const Color(0xFF150A21),
              child: Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: kCyan,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _apiProgressText,
                      style: const TextStyle(
                        fontSize: 11,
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              color: const Color(0xFF1E1035),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '✨ تم اكتشاف JSON جاهز في الحافظة!',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: kGold,
                      ),
                    ),
                  ),
                  DuoButton(
                    label: 'استيراد الكل',
                    color: kGreen,
                    shadowColor: kGreenDark,
                    verticalPadding: 5,
                    fontSize: 10,
                    onPressed: () {
                      final raw = _detectedClipJson!;
                      final res = _analyzeOrImport(raw, commit: true);
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('⚡ $res')));
                    },
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      size: 16,
                      color: Colors.white60,
                    ),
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
          border: Border(top: BorderSide(color: kBorder, width: 1.2)),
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
          selectedItemColor: kCyan,
          unselectedItemColor: Colors.white54,
          selectedFontSize: 10,
          unselectedFontSize: 9.5,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.account_tree),
              label: 'الشجرة',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.sports_esports),
              label: 'تدريب',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.forum),
              label: 'Elena',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.play_circle_fill),
              label: 'يوتيوب',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.medical_services),
              label: 'طبي ($medCount)',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.menu_book),
              label: 'العام ($genCount)',
            ),
          ],
        ),
      ),
    );
  }
}
