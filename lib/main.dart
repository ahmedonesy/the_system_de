import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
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
        scaffoldBackgroundColor: const Color(0xFF030712),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00D8FF),
          secondary: Color(0xFF8B5CF6),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: MainShell(),
      ),
    );
  }
}

class TimedCue {
  final int index;
  final int startMs;
  final int endMs;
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

  static Future<String?> _getWritableDir() async {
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
      candidates.add('/data/user/0/com.ahmedonesy.the_system_v6/files');
      candidates.add('/data/data/com.ahmedonesy.the_system_v6/files');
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
    final base = await _getWritableDir();
    if (base == null) return null;
    final dir = Directory('$base/audio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<VocabList> load() async {
    try {
      await _getWritableDir();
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
      await _getWritableDir();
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
      await _getWritableDir();
      final f = _cachedMetaFile;
      if (f == null || !await f.exists()) return {};
      final raw = jsonDecode(await f.readAsString());
      if (raw is Map) {
        return JsonMap.from(raw);
      }
      return {};
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveMeta(JsonMap meta) async {
    try {
      await _getWritableDir();
      final f = _cachedMetaFile;
      if (f == null) return;
      await f.writeAsString(jsonEncode(meta), flush: true);
    } catch (_) {}
  }

  static Future<MediaList> loadMedia() async {
    try {
      await _getWritableDir();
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
      await _getWritableDir();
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
      await _getWritableDir();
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
      await _getWritableDir();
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

  // API & Bridge settings
  String _apiKey = '';
  String _apiModel = 'gemini-2.5-flash';
  MediaSourceItem? _activeBridgeMedia;
  String? _detectedClipJson;
  String _lastDismissedClip = '';
  bool _apiBusy = false;

  // Audio playback state
  final AudioPlayer _audioPlayer = AudioPlayer();
  Timer? _audioStopTimer;
  String? _playingKey;
  double _playbackRate = 1.0;
  String? _downloadingMediaId;

  // Training state
  int _trainingMode = 0; // 0: SRS, 1: Quiz, 2: Article, 3: Match
  bool _filterMedicalOnly = false;
  bool _dueOnlyTraining = false;
  String _trainingLevelFilter = 'ALL';
  int _cardIndex = 0;
  bool _showAnswer = false;
  String? _selectedAnswer;
  List<String> _quizOptions = [];

  // Matching game state
  VocabList _matchPool = [];
  String? _pickedDeId;
  String? _pickedArId;
  Set<String> _matchedIds = {};
  String? _wrongPairNote;

  // YouTube WebView state
  int _mediaSubTab = 0; // 0: YouTube, 1: Saved Clips, 2: Saved Shadows
  WebViewController? _webCtrl;
  bool _webExtracting = false;
  String? _webError;

  final Random _rng = Random();

  final RegExp _medRx = RegExp(
    r'(itis|ose|skopie|ektomie|therapie|diagnose|symptom|infarkt|hyperton|diabet|anamnes|patient|klinik|schmerz|blutdruck|fieber|infektion|verschreib|untersuch)',
    caseSensitive: false,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioStopTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboardForBridgeJson();
    }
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

  Future<void> _playAudioSegment({
    required String keyId,
    required String path,
    required int startMs,
    required int endMs,
  }) async {
    if (_playingKey == keyId) {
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
      _audioStopTimer?.cancel();
      await _audioPlayer.stop();
      setState(() => _playingKey = keyId);
      await _audioPlayer.setSource(DeviceFileSource(path));
      await _audioPlayer.setPlaybackRate(_playbackRate);
      if (startMs > 0) {
        await _audioPlayer.seek(Duration(milliseconds: startMs));
      }
      await _audioPlayer.resume();
      final spanMs = max(600, endMs - startMs);
      final adjustedMs = (spanMs / _playbackRate).round() + 180;
      _audioStopTimer = Timer(Duration(milliseconds: adjustedMs), () {
        _stopAudio();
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
    _audioStopTimer?.cancel();
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    if (mounted) {
      setState(() => _playingKey = null);
    }
  }

  Future<void> _downloadYoutubeAudio(MediaSourceItem media) async {
    if (media.url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ لا يوجد رابط يوتيوب محفوظ لهذا الدرس.')),
      );
      return;
    }
    setState(() => _downloadingMediaId = media.id);
    YoutubeExplode? yt;
    try {
      yt = YoutubeExplode();
      final manifest = await yt.videos.streamsClient.getManifest(media.url);
      final audios = manifest.audioOnly;
      if (audios.isEmpty) {
        throw Exception('No audio stream found');
      }
      final streamInfo = audios.withHighestBitrate();
      final dir = await LocalStore.getAudioDir();
      if (dir == null) throw Exception('No writable audio directory');
      final ext = streamInfo.container.name.toLowerCase();
      final safeExt = ext.isEmpty ? 'm4a' : ext;
      final outFile = File('${dir.path}/audio_${media.id}.$safeExt');
      final stream = yt.videos.streamsClient.get(streamInfo);
      final sink = outFile.openWrite();
      await stream.pipe(sink);
      await sink.flush();
      await sink.close();

      setState(() {
        media.audioPath = outFile.path;
        _downloadingMediaId = null;
      });
      await LocalStore.saveMedia(_mediaList);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ تم تحميل الصوت الأصلي وحفظه أوفلاين بنجاح!'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _downloadingMediaId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ رفض يوتيوب التحميل المباشر لهذا الفيديو. استخدم زر «إرفاق صوت» من هاتفك.',
            ),
          ),
        );
      }
    } finally {
      yt?.close();
    }
  }

  Future<void> _attachLocalAudio(MediaSourceItem media) async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.audio);
      final picked = result?.files.single;
      if (picked == null) return;
      final dir = await LocalStore.getAudioDir();
      if (dir == null) return;
      final parts = picked.name.split('.');
      final ext = parts.length > 1 ? parts.last.toLowerCase() : 'mp3';
      final dest = File('${dir.path}/audio_${media.id}.$ext');
      final path = picked.path;
      if (path != null && path.isNotEmpty) {
        await File(path).copy(dest.path);
      } else if (picked.bytes != null) {
        await dest.writeAsBytes(picked.bytes!, flush: true);
      } else {
        return;
      }
      setState(() {
        media.audioPath = dest.path;
      });
      await LocalStore.saveMedia(_mediaList);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ تم ربط ملف الصوت وحفظه داخل التطبيق أوفلاين!'),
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

  void _ensureWebViewInit({String initialUrl = '[https://m.youtube.com](https://m.youtube.com)'}) {
    if (_webCtrl != null) return;
    try {
      final ctrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF030712))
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
      ctrl.loadRequest(Uri.parse(initialUrl));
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
            '✅ تم سحب السكربت بالتوقيت الدقيق! يمكنك الآن تحميل الصوت أو إرساله للتحليل.',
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
      final buf = StringBuffer();
      int idx = 1;
      for (final cap in track.captions) {
        final t = cap.text.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (t.isEmpty) continue;
        final start = _formatSrtTime(cap.offset.inMilliseconds);
        final end = _formatSrtTime((cap.offset + cap.duration).inMilliseconds);
        buf.writeln(idx++);
        buf.writeln('$start --> $end');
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

        function parseRawToSrt(raw) {
          if (!raw) return '';
          raw = raw.trim();
          const out = [];
          let idx = 1;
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
                out.push(idx++ + '\n' + fmtTime(st) + ' --> ' + fmtTime(st + dur) + '\n' + txt);
              }
              return out.join('\n\n');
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
              out.push(idx++ + '\n' + fmtTime(st) + ' --> ' + fmtTime(st + dur) + '\n' + t);
            }
            return out.join('\n\n');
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
          content:
              Text('⚠️ تعذّر الحفظ الدائم، استخدم زر النسخ للاحتفاظ ببياناتك'),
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

  String _buildGeminiPrompt(MediaSourceItem media) {
    final existingLemmas =
        _vocab.take(200).map((v) => v.lemma).where((e) => e.isNotEmpty).join(', ');
    return '''أنت محلل لغوي ألماني خبير لتطبيق THE SYSTEM DE (تحضير Goethe B2 و Fachsprachenprüfung).
قم بتحليل نص الترجمة الألماني الموقّت التالي بالكامل وأرجع النتيجة بصيغة JSON فقط (بدون أي نص خارج كتلة JSON).

قواعد التحليل الصارمة:
1. استخرج المفردات المهمة وأرجع كل كلمة لأصلها (lemma) واستبعد أسماء الأعلام والأصوات الترددية والحشو.
2. للأسماء (Nomen): اكتب أداة التعريف (der/die/das) وصيغة الجمع في display_form مثال: "die Erfahrung, -en".
3. للأفعال المنفصلة (Verb): افصل البادئة بعلامة | واذكر حرف الجر والحالة الإعرابية إن وجدت مثال: "sich vor|bereiten auf + A".
4. فرّق بين المجال العام ("general") والطبي ("medical")، وللمصطلح الطبي أضف المقابل العامي للمريض في medical_lay.
5. حدّد المستوى اللغوي (A1/A2/B1/B2/C1) وعدد مرات التكرار (occurrences).
6. لكل مفردة: ضع جملة المثال من النص نفسه في example_de وترجمتها في example_ar، وضع التوقيت الدقيق لتلك الجملة بالملّي ثانية في audio_start_ms و audio_end_ms لتشغيل الصوت الأصلي.
7. استخرج أهم 5 إلى 12 جملة نموذجية للتدريب الصوتي في مصفوفة shadowing_sentences مع text_de و text_ar و start_ms و end_ms.
8. تجنّب تكرار الكلمات الموجودة مسبقاً في بنكي: [$existingLemmas]

الصيغة المطلوبة تماماً:
{
  "vocabulary": [
    {
      "lemma": "erfahrung",
      "display_form": "die Erfahrung, -en",
      "type": "Nomen",
      "domain": "general",
      "medical_lay": "",
      "level": "B1",
      "translation_ar": "الخبرة / التجربة",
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

عنوان الفيديو: ${media.title}
السكربت الموقّت:
${media.srtText}''';
  }

  Future<void> _sendToGeminiBridge(MediaSourceItem media) async {
    final prompt = _buildGeminiPrompt(media);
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
          backgroundColor: const Color(0xFF0A1124),
          title: const Text(
            '✨ تم نسخ برومبت التحليل والسكربت!',
            style: TextStyle(color: Color(0xFF00D8FF), fontSize: 16),
          ),
          content: const Text(
            '1. افتح محادثتنا في تطبيق جيميناي والصق النص المنسوخ.\n'
            '2. بعد أن يرد جيميناي بملف JSON، اضغط نسخ على رده.\n'
            '3. ارجع إلى تطبيق THE SYSTEM وسيظهر لك زر استيراد فوري بضغطة واحدة مع ربط الصوت تلقائياً!',
            style: TextStyle(color: Colors.white70, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('حسناً، فهمت'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _analyzeViaGeminiApi(MediaSourceItem media) async {
    if (_apiKey.trim().isEmpty) {
      _openApiSettingsDialog();
      return;
    }
    setState(() {
      _apiBusy = true;
      _activeBridgeMedia = media;
    });
    HttpClient? client;
    try {
      client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 25);
      final uri = Uri.parse(
        '[https://generativelanguage.googleapis.com/v1beta/models/$](https://generativelanguage.googleapis.com/v1beta/models/$){_apiModel.trim()}:generateContent?key=${_apiKey.trim()}',
      );
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': _buildGeminiPrompt(media)},
            ],
          },
        ],
        'generationConfig': {
          'responseMimeType': 'application/json',
        },
      });
      req.add(utf8.encode(body));
      final resp = await req.close().timeout(const Duration(seconds: 60));
      final respBody = await resp.transform(utf8.decoder).join();
      if (resp.statusCode != 200) {
        throw Exception('HTTP ${resp.statusCode}');
      }
      final parsed = jsonDecode(respBody);
      final candidates = parsed['candidates'];
      if (candidates is! List || candidates.isEmpty) {
        throw Exception('Empty response');
      }
      final parts = candidates[0]['content']['parts'];
      final textOut = (parts is List && parts.isNotEmpty)
          ? (parts[0]['text'] ?? '').toString()
          : '';
      if (textOut.trim().isEmpty) throw Exception('No JSON returned');
      final summary = _analyzeOrImport(
        textOut,
        commit: true,
        linkedAudioPath: media.audioPath,
        linkedMediaTitle: media.title,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('🤖 $summary')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ فشل التحليل التلقائي ($e). تأكد من المفتاح أو استخدم الجسر السريع لمحادثة جيميناي.',
            ),
          ),
        );
      }
    } finally {
      client?.close(force: true);
      if (mounted) {
        setState(() => _apiBusy = false);
      }
    }
  }

  void _openApiSettingsDialog() {
    final keyCtrl = TextEditingController(text: _apiKey);
    final modelCtrl = TextEditingController(text: _apiModel);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF0A1124),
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
                    '⚙️ إعدادات الجسر التلقائي (Gemini API)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00D8FF),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'يُحفظ المفتاح محلياً على جهازك فقط. يمكنك تركه فارغاً واستخدام الجسر السريع مع محادثة جيميناي مجاناً.',
                    style: TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: keyCtrl,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'Gemini API Key (من Google AI Studio)',
                      filled: true,
                      fillColor: Color(0xFF030712),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: modelCtrl,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'اسم النموذج (مثال: gemini-2.5-flash)',
                      filled: true,
                      fillColor: Color(0xFF030712),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00D8FF),
                      foregroundColor: Colors.black,
                    ),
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
                        const SnackBar(content: Text('✅ تم حفظ إعدادات API')),
                      );
                    },
                    child: const Text(
                      '💾 حفظ الإعدادات',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
    if (!['Nomen', 'Verb', 'Adjektiv', 'Ausdruck'].contains(selectedType)) {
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
      backgroundColor: const Color(0xFF0A1124),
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
                              label: const Text('استيراد JSON'),
                              selected: modalTab == 0,
                              onSelected: (_) =>
                                  setModalState(() => modalTab = 0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              label: const Text('إضافة يدوية'),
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
                          color: Color(0xFF00D8FF),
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
                                color: Color(0xFF00D8FF),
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
                          fillColor: const Color(0xFF030712),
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
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color.fromRGBO(0, 216, 255, 0.4),
                            ),
                          ),
                          child: Text(
                            xrayReport,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.amberAccent,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                final res = _analyzeOrImport(
                                  ctrl.text,
                                  commit: false,
                                  replaceExisting: replaceAll,
                                );
                                setModalState(() => xrayReport = res);
                              },
                              child: const Text('🔍 فحص X-Ray'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF00D8FF),
                                foregroundColor: Colors.black,
                              ),
                              onPressed: () {
                                final res = _analyzeOrImport(
                                  ctrl.text,
                                  commit: true,
                                  replaceExisting: replaceAll,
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
                              child: const Text(
                                '⚡ استيراد وفرز',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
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
                          fillColor: Color(0xFF030712),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: arCtrl,
                        decoration: const InputDecoration(
                          labelText: 'المعنى بالعربية',
                          filled: true,
                          fillColor: Color(0xFF030712),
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
                                fillColor: Color(0xFF030712),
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
                                labelText: 'النوع',
                                filled: true,
                                fillColor: Color(0xFF030712),
                              ),
                              items: ['Nomen', 'Verb', 'Adjektiv', 'Ausdruck']
                                  .map((t) => DropdownMenuItem(
                                        value: t,
                                        child: Text(t),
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
                            fillColor: Color(0xFF030712),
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
                          fillColor: Color(0xFF030712),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: exArCtrl,
                        decoration: const InputDecoration(
                          labelText: 'ترجمة المثال (اختياري)',
                          filled: true,
                          fillColor: Color(0xFF030712),
                        ),
                      ),
                      if ((prefillAudioPath ?? '').isNotEmpty &&
                          prefillEndMs > prefillStartMs) ...[
                        const SizedBox(height: 8),
                        const Text(
                          '🔊 سيتم ربط الصوت الأصلي لهذه الجملة تلقائياً مع الكلمة.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.tealAccent,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00D8FF),
                          foregroundColor: Colors.black,
                        ),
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
                        child: Text(
                          isEdit ? '💾 حفظ التعديلات' : '✅ حفظ الكلمة',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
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
                linkedAudioPath.isNotEmpty &&
                (int.tryParse('${mapIt['audio_end_ms'] ?? 0}') ?? 0) > 0) {
              existingItem.audioPath = linkedAudioPath;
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
    } else if (rating == 1) {
      item.reps += 1;
      nextDays = item.reps == 1 ? 1 : (item.reps == 2 ? 3 : 6);
      xpGain = 5;
    } else {
      item.reps += 2;
      nextDays = item.intervalDays <= 0 ? 4 : item.intervalDays * 2;
      xpGain = 10;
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
      if (_matchedIds.length == _matchPool.length) {
        _addXp(10);
      }
    } else {
      setState(() {
        _wrongPairNote = '❌ غير متطابق — حاول مرة أخرى';
        _pickedDeId = null;
        _pickedArId = null;
      });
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
    if (cues.isNotEmpty) return cues;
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
      backgroundColor: const Color(0xFF0A1124),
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
                      color: Color(0xFF00D8FF),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الدرس أو الفيديو',
                      filled: true,
                      fillColor: Color(0xFF030712),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: urlCtrl,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'رابط يوتيوب (اختياري لتحميل الصوت)',
                      filled: true,
                      fillColor: Color(0xFF030712),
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
                      fillColor: Color(0xFF030712),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00D8FF),
                      foregroundColor: Colors.black,
                    ),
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
                    child: const Text(
                      '✅ حفظ الدرس',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _saveCueAsShadow(MediaSourceItem media, TimedCue cue) {
    final exists = _shadows.any(
      (s) => s.textDe.toLowerCase() == cue.text.toLowerCase(),
    );
    if (exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ℹ️ هذه الجملة محفوظة مسبقاً في مكتبة الجمل.'),
        ),
      );
      return;
    }
    final item = ShadowSentenceItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      textDe: cue.text,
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⭐ تم حفظ الجملة مع الصوت الأصلي في مكتبة «الجمل»!'),
      ),
    );
  }

  void _openShadowingReader(MediaSourceItem media) {
    final cues = _parseTimedCues(media.srtText);
    int activeIdx = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF050B1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final currentCue = cues.isNotEmpty ? cues[activeIdx] : null;
          final canPlay = currentCue != null &&
              currentCue.hasTiming &&
              media.hasAudioFile;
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
                              '🎧 Shadowing • ${media.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00D8FF),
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
                              style: const TextStyle(color: Colors.amberAccent),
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
                            color: const Color(0xFF0A1124),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color.fromRGBO(0, 216, 255, 0.45),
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
                                      color: Colors.amberAccent,
                                    ),
                                  ),
                                  if (currentCue.hasTiming)
                                    Text(
                                      '${_formatSrtTime(currentCue.startMs).substring(0, 8)} ➔ ${_formatSrtTime(currentCue.endMs).substring(0, 8)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.tealAccent,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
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
                                              ? const Color.fromRGBO(
                                                  100, 255, 218, 0.2)
                                              : const Color(0xFF1E293B),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          rawWord,
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: exists
                                                ? Colors.tealAccent
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: canPlay
                                            ? Colors.tealAccent
                                            : const Color(0xFF1E293B),
                                        foregroundColor: canPlay
                                            ? Colors.black
                                            : Colors.white38,
                                      ),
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
                                      icon: const Icon(Icons.volume_up, size: 18),
                                      label: const Text(
                                        'صوت أصلي',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          _saveCueAsShadow(media, currentCue),
                                      icon: const Icon(
                                        Icons.bookmark_add,
                                        size: 18,
                                        color: Colors.amberAccent,
                                      ),
                                      label: const Text(
                                        'حفظ الجملة',
                                        style: TextStyle(
                                          color: Colors.amberAccent,
                                          fontSize: 12,
                                        ),
                                      ),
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
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.builder(
                            itemCount: cues.length,
                            itemBuilder: (_, idx) {
                              final isCurrent = idx == activeIdx;
                              return ListTile(
                                dense: true,
                                tileColor: isCurrent
                                    ? const Color.fromRGBO(0, 216, 255, 0.12)
                                    : null,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                title: Text(
                                  cues[idx].text,
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isCurrent
                                        ? const Color(0xFF00D8FF)
                                        : Colors.white70,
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

  Widget _buildSavedShadowsList() {
    if (_shadows.isEmpty) {
      return const Center(
        child: Text(
          '🎧 لا توجد جمل صوتية محفوظة بعد\nافتح أي درس واضغط «حفظ الجملة» أو استورد من جيميناي',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المكتبة الصوتية (${_shadows.length} جملة)',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _playbackRate = _playbackRate == 1.0 ? 0.75 : 1.0;
                  });
                },
                icon:
                    const Icon(Icons.speed, size: 16, color: Colors.amberAccent),
                label: Text(
                  _playbackRate == 1.0 ? 'السرعة: 1.0x' : 'السرعة: 0.75x',
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _shadows.length,
            itemBuilder: (_, i) {
              final s = _shadows[i];
              final isPlaying = _playingKey == 'sh_${s.id}';
              return Card(
                color: const Color(0xFF0A1124),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(
                    color: Color.fromRGBO(100, 255, 218, 0.3),
                  ),
                ),
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (s.mediaTitle.isNotEmpty)
                        Text(
                          '🎬 ${s.mediaTitle}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white54,
                          ),
                        ),
                      const SizedBox(height: 6),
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
                            color: Colors.amberAccent,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: s.hasAudio
                                  ? (isPlaying
                                      ? Colors.redAccent
                                      : Colors.tealAccent)
                                  : const Color(0xFF1E293B),
                              foregroundColor:
                                  s.hasAudio ? Colors.black : Colors.white38,
                            ),
                            onPressed: s.hasAudio
                                ? () => _playAudioSegment(
                                      keyId: 'sh_${s.id}',
                                      path: s.audioPath,
                                      startMs: s.startMs,
                                      endMs: s.endMs,
                                    )
                                : null,
                            icon: Icon(
                              isPlaying ? Icons.stop : Icons.volume_up,
                              size: 18,
                            ),
                            label: Text(
                              isPlaying
                                  ? 'إيقاف'
                                  : (s.hasAudio ? 'استماع أصلي' : 'بلا صوت'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () {
                              setState(() {
                                s.reps++;
                                s.nextReviewMs = DateTime.now()
                                    .add(Duration(days: max(1, s.reps * 2)))
                                    .millisecondsSinceEpoch;
                              });
                              _addXp(5);
                              LocalStore.saveShadows(_shadows);
                            },
                            child: Text(
                              '✅ أتقنتها (${s.reps})',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Colors.redAccent,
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
                ),
              );
            },
          ),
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
                  label: const Text('▶️ يوتيوب', style: TextStyle(fontSize: 11)),
                  selected: _mediaSubTab == 0,
                  onSelected: (_) {
                    setState(() {
                      _mediaSubTab = 0;
                      _ensureWebViewInit();
                    });
                  },
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: ChoiceChip(
                  label: Text(
                    '📚 الدروس (${_mediaList.length})',
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: _mediaSubTab == 1,
                  onSelected: (_) => setState(() => _mediaSubTab = 1),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: ChoiceChip(
                  label: Text(
                    '🎧 الجمل (${_shadows.length})',
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: _mediaSubTab == 2,
                  onSelected: (_) => setState(() => _mediaSubTab = 2),
                ),
              ),
              const SizedBox(width: 4),
              FloatingActionButton.small(
                backgroundColor: const Color(0xFF00D8FF),
                foregroundColor: Colors.black,
                onPressed: _openMediaDialog,
                child: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        if (_mediaSubTab == 0) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'رجوع',
                  icon: const Icon(Icons.arrow_back, size: 20),
                  onPressed: ctrl == null
                      ? null
                      : () async {
                          if (await ctrl.canGoBack()) {
                            await ctrl.goBack();
                          }
                        },
                ),
                IconButton(
                  tooltip: 'تحديث',
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: ctrl == null ? null : () => ctrl.reload(),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.tealAccent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: (_webExtracting || ctrl == null)
                        ? null
                        : _extractCaptionsFromWebView,
                    icon: const Icon(Icons.subtitles, size: 18),
                    label: Text(
                      _webExtracting
                          ? 'جارٍ سحب السكربت...'
                          : '⚡ سحب السكربت بالتوقيت',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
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
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _webError = null;
                              _ensureWebViewInit();
                            });
                          },
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
          ),
        ] else if (_mediaSubTab == 2)
          Expanded(child: _buildSavedShadowsList())
        else
          Expanded(
            child: _mediaList.isEmpty
                ? const Center(
                    child: Text(
                      '📚 لا توجد دروس محفوظة بعد\nشغّل فيديو في تبويب يوتيوب واضغط سحب السكربت، أو اضغط + للصق SRT يدوياً',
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
                      return Card(
                        color: const Color(0xFF0A1124),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: hasAudio
                                ? const Color.fromRGBO(100, 255, 218, 0.4)
                                : const Color.fromRGBO(0, 216, 255, 0.25),
                          ),
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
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
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: hasAudio
                                          ? const Color.fromRGBO(
                                              100, 255, 218, 0.2)
                                          : const Color(0xFF1E293B),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      hasAudio ? '🔊 صوت أوفلاين' : '🔇 بلا صوت',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: hasAudio
                                            ? Colors.tealAccent
                                            : Colors.white54,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: isDownloading
                                          ? null
                                          : () => _downloadYoutubeAudio(m),
                                      icon: const Icon(Icons.download, size: 16),
                                      label: Text(
                                        isDownloading
                                            ? 'جارٍ التحميل...'
                                            : 'تحميل الصوت',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _attachLocalAudio(m),
                                      icon: const Icon(Icons.folder_open, size: 16),
                                      label: const Text(
                                        'إرفاق من الهاتف',
                                        style: TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF8B5CF6),
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: () => _sendToGeminiBridge(m),
                                      icon: const Icon(
                                        Icons.auto_awesome,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'إرسال لجيميناي',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF00D8FF),
                                        foregroundColor: Colors.black,
                                      ),
                                      onPressed: _apiBusy
                                          ? null
                                          : () => _analyzeViaGeminiApi(m),
                                      icon: const Icon(Icons.bolt, size: 16),
                                      label: Text(
                                        _apiBusy ? 'يحلل...' : 'تحليل API',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.tealAccent,
                                        foregroundColor: Colors.black,
                                      ),
                                      onPressed: () => _openShadowingReader(m),
                                      icon:
                                          const Icon(Icons.headphones, size: 16),
                                      label: const Text(
                                        'قارئ Shadowing وحفظ الجمل',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                      color: Colors.redAccent,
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
                        ),
                      );
                    },
                  ),
          ),
      ],
    );
  }

  String _rankForXp(int xp) {
    if (xp >= 2000) return 'S-Rank';
    if (xp >= 1200) return 'A-Rank';
    if (xp >= 700) return 'B-Rank';
    if (xp >= 350) return 'C-Rank';
    if (xp >= 120) return 'D-Rank';
    return 'E-Rank';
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
      {
        'key': 'A1',
        'title': 'المرحلة 1 • Goethe A1',
        'subtitle': 'الأساسيات اليومية والجمل البسيطة',
        'medical': false,
      },
      {
        'key': 'A2',
        'title': 'المرحلة 2 • Goethe A2',
        'subtitle': 'المواقف اليومية والروتين والعمل',
        'medical': false,
      },
      {
        'key': 'B1',
        'title': 'المرحلة 3 • Goethe B1',
        'subtitle': 'الاستقلالية اللغوية وسرد الأحداث',
        'medical': false,
      },
      {
        'key': 'B2',
        'title': 'المرحلة 4 • Goethe B2',
        'subtitle': 'النقاش والحجج والاستعداد للامتحان',
        'medical': false,
      },
      {
        'key': 'C1',
        'title': 'المرحلة 5 • Goethe C1',
        'subtitle': 'الطلاقة الأكاديمية والتعبير الدقيق',
        'medical': false,
      },
      {
        'key': 'MED',
        'title': 'المسار التخصصي • الطبي FSP',
        'subtitle': 'المصطلحات الطبية ومقابلها العامي للمريض',
        'medical': true,
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1124),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color.fromRGBO(0, 216, 255, 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '⚡ المستوى $levelNum • $rank',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00D8FF),
                    ),
                  ),
                  Text(
                    '$_xp XP',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.amberAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: xpInLevel / 100.0,
                backgroundColor: const Color(0xFF1E293B),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFF00D8FF)),
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 6),
              Text(
                'المتبقي للمستوى القادم: ${100 - xpInLevel} XP',
                style: const TextStyle(fontSize: 12, color: Colors.white60),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _statCard('إجمالي الكلمات', '$total', const Color(0xFF00D8FF)),
            const SizedBox(width: 8),
            _statCard('للمراجعة اليوم', '$dueCount', Colors.amberAccent),
            const SizedBox(width: 8),
            _statCard('متقَنة', '$masteredCount', Colors.tealAccent),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          '🌳 شجرة التدريب والمسار الأساسي',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'اضغط على أي مرحلة لبدء التدريب المباشر على كلماتها:',
          style: TextStyle(fontSize: 12, color: Colors.white60),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < nodes.length; i++)
          _buildTreeNode(
            keyName: nodes[i]['key'] as String,
            title: nodes[i]['title'] as String,
            subtitle: nodes[i]['subtitle'] as String,
            isMedical: nodes[i]['medical'] as bool,
            isLast: i == nodes.length - 1,
          ),
      ],
    );
  }

  Widget _buildTreeNode({
    required String keyName,
    required String title,
    required String subtitle,
    required bool isMedical,
    required bool isLast,
  }) {
    final items = isMedical
        ? _vocab.where((v) => v.domain == 'medical').toList()
        : _vocab
            .where((v) => v.domain != 'medical' && v.level == keyName)
            .toList();
    final mastered = items.where((v) => v.isMastered).length;
    final due = items.where((v) => v.isDue).length;
    final ratio = items.isEmpty ? 0.0 : mastered / items.length;
    final accent = isMedical ? Colors.tealAccent : const Color(0xFF00D8FF);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 34,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: items.isNotEmpty ? accent : const Color(0xFF1E293B),
                  border: Border.all(color: accent, width: 2),
                ),
                child: Center(
                  child: Text(
                    isMedical ? '🩺' : keyName,
                    style: TextStyle(
                      fontSize: isMedical ? 11 : 9,
                      fontWeight: FontWeight.bold,
                      color: items.isNotEmpty ? Colors.black : Colors.white70,
                    ),
                  ),
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 92,
                  color: const Color.fromRGBO(0, 216, 255, 0.35),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0A1124),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isMedical
                    ? const Color.fromRGBO(100, 255, 218, 0.35)
                    : const Color.fromRGBO(0, 216, 255, 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: Colors.white60),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: ratio,
                  backgroundColor: const Color(0xFF1E293B),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'متقَنة: $mastered / ${items.length} • مستحق: $due',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _launchTrainingFromNode(
                        level: isMedical ? 'ALL' : keyName,
                        medical: isMedical,
                      ),
                      child: Text(
                        'تدرّب الآن ⟵',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1124),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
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

  Widget _buildTrainingTab() {
    final pool = _trainingPool;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('SRS'),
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
              const SizedBox(width: 4),
              Expanded(
                child: ChoiceChip(
                  label: const Text('اختيار'),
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
              const SizedBox(width: 4),
              Expanded(
                child: ChoiceChip(
                  label: const Text('الأداة'),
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
              const SizedBox(width: 4),
              Expanded(
                child: ChoiceChip(
                  label: const Text('توصيل'),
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
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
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
                    label: Text(lvl == 'ALL' ? 'كل المستويات' : lvl),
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
          const SizedBox(height: 12),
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
          child: GestureDetector(
            onTap: () => setState(() => _showAnswer = !_showAnswer),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF0A1124),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color.fromRGBO(0, 216, 255, 0.35),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${item.level} • ${item.type}',
                    style: const TextStyle(fontSize: 12, color: Colors.white54),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    item.displayForm,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  if (_showAnswer) ...[
                    const SizedBox(height: 18),
                    const Divider(color: Colors.white12),
                    const SizedBox(height: 12),
                    Text(
                      item.translationAr.isEmpty ? '—' : item.translationAr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.amberAccent,
                      ),
                    ),
                    if (item.medicalLay.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        '↔ ${item.medicalLay}',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.tealAccent,
                        ),
                      ),
                    ],
                    if (item.exampleDe.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        item.exampleDe,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                    if (item.hasAudio) ...[
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isPlaying
                              ? Colors.redAccent
                              : Colors.tealAccent,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () => _playAudioSegment(
                          keyId: 'srs_${item.id}',
                          path: item.audioPath,
                          startMs: item.audioStartMs,
                          endMs: item.audioEndMs,
                        ),
                        icon: Icon(
                          isPlaying ? Icons.stop : Icons.volume_up,
                          size: 18,
                        ),
                        label: Text(
                          isPlaying
                              ? 'إيقاف الصوت'
                              : '🔊 سماع المثال بالصوت الأصلي',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    const SizedBox(height: 24),
                    const Text(
                      'اضغط لإظهار المعنى',
                      style: TextStyle(fontSize: 13, color: Colors.white38),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_showAnswer)
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _rateCard(item, 0),
                  child: const Text('صعب'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00D8FF),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => _rateCard(item, 1),
                  child: const Text('جيد'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.tealAccent,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => _rateCard(item, 2),
                  child: const Text('سهل'),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildQuizCard(VocabItem item) {
    final correct = item.translationAr.isEmpty ? '—' : item.translationAr;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1124),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(
            item.displayForm,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (final opt in _quizOptions) ...[
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: _selectedAnswer == null
                  ? const Color(0xFF1E293B)
                  : (opt == correct
                      ? Colors.teal
                      : (opt == _selectedAnswer
                          ? Colors.redAccent
                          : const Color(0xFF1E293B))),
              foregroundColor: Colors.white,
            ),
            onPressed: _selectedAnswer != null
                ? null
                : () {
                    setState(() => _selectedAnswer = opt);
                    if (opt == correct) {
                      _addXp(5);
                    }
                  },
            child: Text(opt, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(height: 8),
        ],
        if (_selectedAnswer != null)
          TextButton(
            onPressed: () {
              setState(() {
                _selectedAnswer = null;
                _cardIndex++;
              });
              _prepareTrainingRound();
            },
            child: const Text(
              'الكلمة التالية ⟵',
              style: TextStyle(color: Color(0xFF00D8FF), fontSize: 16),
            ),
          ),
      ],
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
            color: const Color(0xFF0A1124),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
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
                style: const TextStyle(fontSize: 16, color: Colors.amberAccent),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: ['der', 'die', 'das'].map((art) {
            Color bg = const Color(0xFF1E293B);
            if (_selectedAnswer != null) {
              if (art == correct) {
                bg = Colors.teal;
              } else if (art == _selectedAnswer) {
                bg = Colors.redAccent;
              }
            }
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: bg,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _selectedAnswer != null
                      ? null
                      : () {
                          setState(() => _selectedAnswer = art);
                          if (art == correct) _addXp(5);
                        },
                  child: Text(
                    art,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (_selectedAnswer != null)
          TextButton(
            onPressed: () {
              setState(() {
                _selectedAnswer = null;
                _cardIndex++;
              });
            },
            child: const Text(
              'الاسم التالي ⟵',
              style: TextStyle(color: Color(0xFF00D8FF), fontSize: 16),
            ),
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
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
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
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: done
                              ? Colors.teal.withAlpha(80)
                              : (picked
                                  ? const Color(0xFF00D8FF)
                                  : const Color(0xFF1E293B)),
                          foregroundColor:
                              picked ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: done
                            ? null
                            : () {
                                setState(() {
                                  _pickedDeId = v.id;
                                  _wrongPairNote = null;
                                });
                                _evaluateMatchSelection();
                              },
                        child: Text(
                          v.displayForm,
                          textDirection: TextDirection.ltr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: done
                              ? Colors.teal.withAlpha(80)
                              : (picked
                                  ? Colors.amberAccent
                                  : const Color(0xFF1E293B)),
                          foregroundColor:
                              picked ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: done
                            ? null
                            : () {
                                setState(() {
                                  _pickedArId = v.id;
                                  _wrongPairNote = null;
                                });
                                _evaluateMatchSelection();
                              },
                        child: Text(
                          v.translationAr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        if (allDone)
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.tealAccent,
              foregroundColor: Colors.black,
            ),
            onPressed: () => setState(() => _prepareTrainingRound()),
            child: const Text(
              '🎉 أحسنت! جولة جديدة',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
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
                    fillColor: const Color(0xFF0A1124),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton.small(
                backgroundColor:
                    medicalOnly ? Colors.tealAccent : const Color(0xFF00D8FF),
                foregroundColor: Colors.black,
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
                label: const Text('للمراجعة ⏰'),
                selected: _dueOnlyFilter,
                onSelected: (v) => setState(() => _dueOnlyFilter = v),
              ),
              const SizedBox(width: 6),
              for (final lvl in ['ALL', 'A1', 'A2', 'B1', 'B2', 'C1']) ...[
                ChoiceChip(
                  label: Text(lvl == 'ALL' ? 'كل المستويات' : lvl),
                  selected: _levelFilter == lvl,
                  onSelected: (_) => setState(() => _levelFilter = lvl),
                ),
                const SizedBox(width: 6),
              ],
              for (final tp in ['ALL', 'Nomen', 'Verb', 'Adjektiv']) ...[
                ChoiceChip(
                  label: Text(tp == 'ALL' ? 'كل الأنواع' : tp),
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
                    return Card(
                      color: const Color(0xFF0A1124),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: medicalOnly
                              ? const Color.fromRGBO(100, 255, 218, 0.25)
                              : const Color.fromRGBO(0, 216, 255, 0.25),
                        ),
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        const Color.fromRGBO(103, 58, 183, 0.35),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${v.level} • ${v.type}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                                if (v.isDue) ...[
                                  const SizedBox(width: 6),
                                  const Text(
                                    '⏰ مستحق',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.amberAccent,
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  '🔁 ×${v.occurrences}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.amber,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                v.displayForm,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              v.translationAr.isEmpty ? '—' : v.translationAr,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.amberAccent,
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
                                    color: Colors.tealAccent,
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
                                  color: const Color(0xFF030712),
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
                                            textAlign: TextAlign.left,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ),
                                        if (v.hasAudio)
                                          IconButton(
                                            tooltip: 'سماع المثال بالصوت الأصلي',
                                            icon: Icon(
                                              isPlaying
                                                  ? Icons.stop_circle
                                                  : Icons.volume_up,
                                              color: isPlaying
                                                  ? Colors.redAccent
                                                  : Colors.tealAccent,
                                              size: 22,
                                            ),
                                            onPressed: () => _playAudioSegment(
                                              keyId: 'voc_${v.id}',
                                              path: v.audioPath,
                                              startMs: v.audioStartMs,
                                              endMs: v.audioEndMs,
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
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () => _deleteItem(v),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: Color(0xFF00D8FF),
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
                                      color: Colors.tealAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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
        backgroundColor: const Color(0xFF050B1A),
        title: Text(
          _storageOk ? 'THE SYSTEM • v6' : 'THE SYSTEM • وضع الذاكرة',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF00D8FF),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'إعدادات Gemini API',
            icon: Icon(
              Icons.settings,
              color: _apiKey.isNotEmpty ? Colors.tealAccent : Colors.white70,
            ),
            onPressed: _openApiSettingsDialog,
          ),
          IconButton(
            tooltip: 'نسخ نسخة احتياطية JSON',
            icon: const Icon(Icons.copy_all, color: Color(0xFF00D8FF)),
            onPressed: _exportJson,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_detectedClipJson != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: const Color(0xFF1E1B4B),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '✨ تم اكتشاف ملف JSON جاهز في الحافظة!',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.amberAccent,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.tealAccent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () {
                      final raw = _detectedClipJson!;
                      final res = _analyzeOrImport(
                        raw,
                        commit: true,
                        linkedAudioPath: _activeBridgeMedia?.audioPath ?? '',
                        linkedMediaTitle: _activeBridgeMedia?.title ?? '',
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('⚡ $res')),
                      );
                    },
                    child: const Text(
                      'استيراد الكل',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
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
      bottomNavigationBar: BottomNavigationBar(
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
        backgroundColor: const Color(0xFF050B1A),
        selectedItemColor: const Color(0xFF00D8FF),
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
    );
  }
}
