import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

typedef VocabList = List<VocabItem>;
typedef MediaList = List<MediaSourceItem>;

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
    this.occurrences = 1,
    this.reps = 0,
    this.intervalDays = 0,
    this.nextReviewMs = 0,
  });

  bool get isDue =>
      nextReviewMs == 0 ||
      nextReviewMs <= DateTime.now().millisecondsSinceEpoch;

  bool get isMastered => reps >= 3 && intervalDays >= 6;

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

  Map<String, dynamic> toJson() => {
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
        'occurrences': occurrences,
        'reps': reps,
        'interval_days': intervalDays,
        'next_review_ms': nextReviewMs,
      };

  factory VocabItem.fromJson(Map<String, dynamic> j) => VocabItem(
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
  int createdAtMs;

  MediaSourceItem({
    required this.id,
    required this.title,
    required this.url,
    required this.srtText,
    required this.createdAtMs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'srt_text': srtText,
        'created_at_ms': createdAtMs,
      };

  factory MediaSourceItem.fromJson(Map<String, dynamic> j) => MediaSourceItem(
        id: j['id']?.toString() ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: (j['title'] ?? 'مقطع ألماني').toString(),
        url: (j['url'] ?? '').toString(),
        srtText: (j['srt_text'] ?? '').toString(),
        createdAtMs: int.tryParse('${j['created_at_ms'] ?? 0}') ?? 0,
      );
}

class LocalStore {
  static File? _cachedFile;
  static File? _cachedMetaFile;
  static File? _cachedMediaFile;
  static const String _fileName = 'the_system_vocab_v1.json';
  static const String _metaFileName = 'the_system_meta_v1.json';
  static const String _mediaFileName = 'the_system_media_v1.json';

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
      candidates.add('/data/user/0/com.ahmedonesy.the_system_v5/files');
      candidates.add('/data/data/com.ahmedonesy.the_system_v5/files');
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
        return dirPath;
      } catch (_) {}
    }
    return null;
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
          .map((e) => VocabItem.fromJson(Map<String, dynamic>.from(e)))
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

  static Future<int> loadXp() async {
    try {
      await _getWritableDir();
      final f = _cachedMetaFile;
      if (f == null || !await f.exists()) return 0;
      final raw = jsonDecode(await f.readAsString());
      if (raw is Map) {
        return int.tryParse('${raw['xp'] ?? 0}') ?? 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> saveXp(int xp) async {
    try {
      await _getWritableDir();
      final f = _cachedMetaFile;
      if (f == null) return;
      await f.writeAsString(jsonEncode({'xp': xp}), flush: true);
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
          .map((e) => MediaSourceItem.fromJson(Map<String, dynamic>.from(e)))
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
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0; // Start on Roadmap / Skill Tree
  VocabList _vocab = [];
  MediaList _mediaList = [];
  String _searchQuery = '';
  String _medSearch = '';
  String _levelFilter = 'ALL';
  String _typeFilter = 'ALL';
  bool _dueOnlyFilter = false;
  bool _storageOk = true;
  int _xp = 0;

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

  // YouTube WebView state (lazy & safe)
  int _mediaSubTab = 0; // 0: Embedded YouTube, 1: Saved Clips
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
    _loadData();
  }

  void _ensureWebViewInit({String initialUrl = 'https://m.youtube.com'}) {
    if (_webCtrl != null) return;
    try {
      final ctrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF030712))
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

  void _handleWebChannelMessage(String raw) {
    if (!mounted) return;
    setState(() => _webExtracting = false);
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final err = decoded['error']?.toString();
      if (err != null && err.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('⚠️ $err')),
        );
        return;
      }
      final title = (decoded['title'] ?? 'مقطع يوتيوب').toString().trim();
      final url = (decoded['url'] ?? '').toString().trim();
      final text = (decoded['text'] ?? '').toString().trim();
      if (text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ لم يتم العثور على نص ترجمة لهذا الفيديو.'),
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
      });
      LocalStore.saveMedia(_mediaList);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ تم سحب الترجمة وحفظها في المقاطع!'),
        ),
      );
      _openShadowingReader(item);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ تعذّر قراءة البيانات من الصفحة.')),
      );
    }
  }

  Future<void> _extractCaptionsFromWebView() async {
    final ctrl = _webCtrl;
    if (ctrl == null) return;
    setState(() => _webExtracting = true);
    const js = r'''
      (async function() {
        try {
          const url = window.location.href;
          const title = (document.title || 'YouTube').replace(' - YouTube', '').trim();
          let tracks = null;
          if (window.ytInitialPlayerResponse &&
              window.ytInitialPlayerResponse.captions &&
              window.ytInitialPlayerResponse.captions.playerCaptionsTracklistRenderer) {
            tracks = window.ytInitialPlayerResponse.captions.playerCaptionsTracklistRenderer.captionTracks;
          }
          if (!tracks || !tracks.length) {
            const html = document.documentElement.innerHTML;
            const m = html.match(/"captionTracks":(\[.*?\])/);
            if (m && m[1]) {
              tracks = JSON.parse(m[1]);
            }
          }
          if (!tracks || !tracks.length) {
            SystemChannel.postMessage(JSON.stringify({
              error: 'افتح فيديو يحتوي على ترجمة (CC) أولاً، أو الصق النص يدوياً في المقاطع المحفوظة.'
            }));
            return;
          }
          let chosen = tracks.find(t => (t.languageCode || '').toLowerCase().startsWith('de')) || tracks[0];
          const capUrl = (chosen.baseUrl || '').replace(/\\u0026/g, '&');
          if (!capUrl) {
            SystemChannel.postMessage(JSON.stringify({ error: 'تعذّر إيجاد رابط الترجمة.' }));
            return;
          }
          const resp = await fetch(capUrl);
          const xml = await resp.text();
          const parser = new DOMParser();
          const doc = parser.parseFromString(xml, 'text/xml');
          const nodes = doc.getElementsByTagName('text');
          const lines = [];
          for (let i = 0; i < nodes.length; i++) {
            const t = (nodes[i].textContent || '').replace(/\s+/g, ' ').trim();
            if (t) lines.push(t);
          }
          if (!lines.length) {
            SystemChannel.postMessage(JSON.stringify({ error: 'ملف الترجمة فارغ.' }));
            return;
          }
          SystemChannel.postMessage(JSON.stringify({
            title: title,
            url: url,
            text: lines.join('\n')
          }));
        } catch (e) {
          SystemChannel.postMessage(JSON.stringify({
            error: 'تعذّر السحب التلقائي من هذه الصفحة. يمكنك لصق النص يدوياً.'
          }));
        }
      })();
    ''';
    try {
      await ctrl.runJavaScript(js);
    } catch (_) {
      if (mounted) {
        setState(() => _webExtracting = false);
      }
    }
  }

  Future<void> _loadData() async {
    final loaded = await LocalStore.load();
    final xp = await LocalStore.loadXp();
    final media = await LocalStore.loadMedia();
    if (!mounted) return;
    setState(() {
      _vocab = loaded;
      _xp = xp;
      _mediaList = media;
    });
    _prepareTrainingRound();
  }

  Future<void> _saveData() async {
    final ok = await LocalStore.save(_vocab);
    await LocalStore.saveXp(_xp);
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
    LocalStore.saveXp(_xp);
  }

  String _detectDomain(Map<String, dynamic> item) {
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

  Future<void> _exportJson() async {
    final payload = jsonEncode({
      'vocabulary': _vocab.map((e) => e.toJson()).toList(),
    });
    await Clipboard.setData(ClipboardData(text: payload));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ تم نسخ ${_vocab.length} كلمة بصيغة JSON'),
      ),
    );
  }

  void _openImportDialog({
    bool defaultMedical = false,
    VocabItem? editTarget,
    String? prefillWord,
    String? prefillExample,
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
                          hintText: '{ "vocabulary": [ ... ] }',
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
  }) {
    try {
      final cleaned = _extractJsonPayload(raw);
      if (cleaned.isEmpty) return '❌ الحقل فارغ، الصق JSON أولاً';
      final decoded = jsonDecode(cleaned);
      final List items;
      if (decoded is List) {
        items = decoded;
      } else if (decoded is Map && decoded['vocabulary'] is List) {
        items = decoded['vocabulary'] as List;
      } else {
        items = [];
      }
      final VocabList baseList = replaceExisting ? [] : _vocab;
      final existingMap = {for (var v in baseList) v.lemma: v};

      int newGen = 0, newMed = 0, exist = 0;
      final Map<String, int> typeCounts = {};
      final VocabList toAdd = [];

      for (final it in items) {
        if (it is! Map) continue;
        final mapIt = Map<String, dynamic>.from(it);
        final lm = (mapIt['lemma'] ?? mapIt['display_form'] ?? '')
            .toString()
            .toLowerCase()
            .trim();
        if (lm.isEmpty) continue;
        final existingItem = existingMap[lm];
        if (existingItem != null) {
          exist++;
          if (commit) existingItem.occurrences++;
        } else {
          final dom = _detectDomain(mapIt);
          final tp = (mapIt['type'] ?? 'Nomen').toString();
          if (dom == 'medical') {
            newMed++;
          } else {
            newGen++;
            typeCounts[tp] = (typeCounts[tp] ?? 0) + 1;
          }
          if (commit) {
            final entry = VocabItem.fromJson(mapIt..['domain'] = dom);
            toAdd.add(entry);
            existingMap[lm] = entry;
          }
        }
      }

      if (commit) {
        setState(() {
          if (replaceExisting) {
            _vocab = toAdd;
          } else {
            _vocab.insertAll(0, toAdd);
          }
        });
        _saveData();
        _prepareTrainingRound();
      }
      final breakdown =
          typeCounts.entries.map((e) => '${e.key}: +${e.value}').join(' • ');
      return 'جديد عام: +$newGen | طبي: +$newMed | مكرر: $exist${breakdown.isNotEmpty ? '\n$breakdown' : ''}';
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
                    '▶️ إضافة مقطع / نص SRT يدوياً',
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
                      labelText: 'رابط يوتيوب (اختياري)',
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
                      labelText: 'نص الترجمة الألمانية (SRT أو VTT أو نص عادي)',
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
                            ? 'مقطع ألماني'
                            : titleCtrl.text.trim(),
                        url: urlCtrl.text.trim(),
                        srtText: srtCtrl.text.trim(),
                        createdAtMs: DateTime.now().millisecondsSinceEpoch,
                      );
                      setState(() => _mediaList.insert(0, item));
                      LocalStore.saveMedia(_mediaList);
                      Navigator.pop(ctx);
                    },
                    child: const Text(
                      '✅ حفظ المقطع',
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

  List<String> _parseSentences(String raw) {
    return raw
        .split('\n')
        .map((l) => l.trim())
        .where((l) =>
            l.isNotEmpty &&
            l.toUpperCase() != 'WEBVTT' &&
            !RegExp(r'^\d+$').hasMatch(l) &&
            !l.contains('-->'))
        .toList();
  }

  void _openShadowingReader(MediaSourceItem media) {
    final sentences = _parseSentences(media.srtText);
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
        builder: (ctx, setModalState) => SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.85,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '🎧 Shadowing & X-Ray • ${media.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00D8FF),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white70),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Text(
                      'اضغط على أي كلمة ألمانية لإضافتها فوراً إلى البنك مع الجملة كمثال:',
                      style: TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                    const SizedBox(height: 10),
                    if (sentences.isEmpty)
                      const Expanded(
                        child: Center(
                          child: Text(
                            'لا يوجد نص ترجمة في هذا المقطع.',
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
                            Text(
                              'جملة ${activeIdx + 1} / ${sentences.length}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.amberAccent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: sentences[activeIdx]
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
                                          v.lemma == cleanWord.toLowerCase() ||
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
                                              prefillExample:
                                                  sentences[activeIdx],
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
                                        borderRadius: BorderRadius.circular(8),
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
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                OutlinedButton(
                                  onPressed: activeIdx > 0
                                      ? () => setModalState(() => activeIdx--)
                                      : null,
                                  child: const Text('السابق'),
                                ),
                                OutlinedButton(
                                  onPressed: activeIdx < sentences.length - 1
                                      ? () => setModalState(() => activeIdx++)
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
                          itemCount: sentences.length,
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
                                sentences[idx],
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
        ),
      ),
    );
  }

  void _extractJsonFromSrt(MediaSourceItem media) {
    final cleanedLines = _parseSentences(media.srtText).join(' ');
    final wordRx = RegExp(r'[A-Za-zÄÖÜäöüß]{4,}');
    final Set<String> seen = {};
    final List entries = [];

    for (final m in wordRx.allMatches(cleanedLines)) {
      final w = m.group(0);
      if (w == null) continue;
      final low = w.toLowerCase();
      if (seen.contains(low)) continue;
      seen.add(low);
      final isNoun = RegExp(r'^[A-ZÄÖÜ]').hasMatch(w);
      entries.add({
        'lemma': low,
        'display_form': w,
        'type': isNoun ? 'Nomen' : 'Wort',
        'level': 'B1',
        'translation_ar': '',
        'example_de': '',
        'example_ar': '',
      });
      if (entries.length >= 25) break;
    }

    final jsonOut = const JsonEncoder.withIndent('  ')
        .convert({'vocabulary': entries});
    Clipboard.setData(ClipboardData(text: jsonOut));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '📋 تم استخراج ${entries.length} كلمة ونسخها بصيغة JSON — افتح + ثم لصق',
        ),
      ),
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
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('▶️ متصفح يوتيوب'),
                  selected: _mediaSubTab == 0,
                  onSelected: (_) {
                    setState(() {
                      _mediaSubTab = 0;
                      _ensureWebViewInit();
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: Text('📚 المحفوظة (${_mediaList.length})'),
                  selected: _mediaSubTab == 1,
                  onSelected: (_) => setState(() => _mediaSubTab = 1),
                ),
              ),
              const SizedBox(width: 8),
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
                          ? 'جارٍ السحب...'
                          : '⚡ سحب النص لـ Shadowing',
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
        ] else
          Expanded(
            child: _mediaList.isEmpty
                ? const Center(
                    child: Text(
                      '▶️ لا توجد مقاطع محفوظة بعد\nتصفّح يوتيوب واضغط سحب النص، أو اضغط + للصق SRT يدوياً',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _mediaList.length,
                    itemBuilder: (_, i) {
                      final m = _mediaList[i];
                      return Card(
                        color: const Color(0xFF0A1124),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(
                            color: Color.fromRGBO(0, 216, 255, 0.25),
                          ),
                        ),
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                m.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              if (m.url.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        m.url,
                                        textDirection: TextDirection.ltr,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF00D8FF),
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          _mediaSubTab = 0;
                                          _ensureWebViewInit(initialUrl: m.url);
                                          _webCtrl
                                              ?.loadRequest(Uri.parse(m.url));
                                        });
                                      },
                                      child: const Text('تشغيل'),
                                    ),
                                  ],
                                ),
                              ],
                              if (m.srtText.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF030712),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    m.srtText,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    textDirection: TextDirection.ltr,
                                    textAlign: TextAlign.left,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF00D8FF),
                                          foregroundColor: Colors.black,
                                        ),
                                        onPressed: () =>
                                            _openShadowingReader(m),
                                        child: const Text(
                                          '🎧 قارئ Shadowing',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _extractJsonFromSrt(m),
                                        child: const Text(
                                          '⚡ استخراج JSON',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: Colors.redAccent,
                                  ),
                                  onPressed: () {
                                    setState(() => _mediaList.remove(m));
                                    LocalStore.saveMedia(_mediaList);
                                  },
                                ),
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
                                    Text(
                                      v.exampleDe,
                                      textDirection: TextDirection.ltr,
                                      textAlign: TextAlign.left,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white70,
                                      ),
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
          _storageOk ? 'THE SYSTEM • v5' : 'THE SYSTEM • وضع الذاكرة',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF00D8FF),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'نسخ نسخة احتياطية JSON',
            icon: const Icon(Icons.copy_all, color: Color(0xFF00D8FF)),
            onPressed: _exportJson,
          ),
        ],
      ),
      body: pages[_tabIndex],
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
