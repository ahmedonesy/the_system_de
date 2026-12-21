import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/arise_theme.dart';
import '../../data/ai/ai_pipeline_service.dart';
import '../../data/local/database_service.dart';
import '../../data/youtube/youtube_service.dart';
import '../../domain/models/ai_extraction.dart';
import '../../domain/models/media_lesson.dart';
import '../../domain/models/srs_card.dart';
import '../state/app_controller.dart';
import 'shadowing_studio_screen.dart';

class YouTubeBrowserScreen extends StatefulWidget {
  const YouTubeBrowserScreen({super.key});

  @override
  State<YouTubeBrowserScreen> createState() => _YouTubeBrowserScreenState();
}

class _YouTubeBrowserScreenState extends State<YouTubeBrowserScreen> {
  final TextEditingController _urlOrSearchCtrl = TextEditingController();

  WebViewController? _webCtrl;
  String _currentUrl = 'https://m.youtube.com/';
  String _currentTitle = '';
  String _capturedSrt = '';
  bool _autoTranslateAr = true;
  bool _isDownloading = false;
  String _statusText = '';
  double? _progress;
  AiCancelToken? _cancelToken;

  static const String _jsCaptionHook = r'''
    (function() {
      if (window.__ariseHookInstalled) return;
      window.__ariseHookInstalled = true;
      function postMsg(obj) {
        try {
          if (window.AriseChannel) {
            window.AriseChannel.postMessage(JSON.stringify(obj));
          }
        } catch (_) {}
      }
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
      function parseTimedText(raw) {
        if (!raw) return '';
        raw = raw.trim();
        const cues = [];
        if (raw.startsWith('{')) {
          try {
            const j = JSON.parse(raw);
            for (const ev of (j.events || [])) {
              if (!ev.segs) continue;
              const txt = ev.segs.map(s => s.utf8 || '').join('').replace(/\s+/g, ' ').trim();
              if (!txt) continue;
              const st = ev.tStartMs || 0;
              const dur = ev.dDurationMs || 2400;
              cues.push({ st, en: st + dur, txt });
            }
          } catch (_) {}
        } else {
          try {
            const doc = new DOMParser().parseFromString(raw, 'text/xml');
            const nodes = doc.getElementsByTagName('text');
            for (let i = 0; i < nodes.length; i++) {
              const t = (nodes[i].textContent || '').replace(/\s+/g, ' ').trim();
              if (!t) continue;
              const st = Math.round(parseFloat(nodes[i].getAttribute('start') || '0') * 1000);
              const dur = Math.round(parseFloat(nodes[i].getAttribute('dur') || '2.4') * 1000);
              cues.push({ st, en: st + dur, txt: t });
            }
          } catch (_) {}
        }
        for (let i = 0; i < cues.length - 1; i++) {
          if (cues[i + 1].st > cues[i].st && cues[i].en > cues[i + 1].st) {
            cues[i].en = cues[i + 1].st;
          }
        }
        return cues.map((c, idx) =>
          (idx + 1) + '\n' + fmtTime(c.st) + ' --> ' + fmtTime(c.en) + '\n' + c.txt
        ).join('\n\n');
      }

      const origFetch = window.fetch;
      window.fetch = async function(...args) {
        const res = await origFetch.apply(this, args);
        try {
          const url = typeof args[0] === 'string' ? args[0] : (args[0] && args[0].url) || '';
          if (url.includes('timedtext')) {
            const cloned = res.clone();
            const body = await cloned.text();
            const srt = parseTimedText(body);
            if (srt) {
              postMsg({ type: 'captions', url: location.href, title: document.title, srt });
            }
          }
        } catch (_) {}
        return res;
      };

      const origOpen = XMLHttpRequest.prototype.open;
      XMLHttpRequest.prototype.open = function(method, url) {
        this.__ariseUrl = url;
        return origOpen.apply(this, arguments);
      };
      const origSend = XMLHttpRequest.prototype.send;
      XMLHttpRequest.prototype.send = function() {
        this.addEventListener('load', function() {
          try {
            if (this.__ariseUrl && String(this.__ariseUrl).includes('timedtext')) {
              const srt = parseTimedText(this.responseText);
              if (srt) {
                postMsg({ type: 'captions', url: location.href, title: document.title, srt });
              }
            }
          } catch (_) {}
        });
        return origSend.apply(this, arguments);
      };
    })();
  ''';

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _urlOrSearchCtrl.dispose();
    super.dispose();
  }

  void _initWebView() {
    final ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AriseTheme.bgVoid)
      ..addJavaScriptChannel(
        'AriseChannel',
        onMessageReceived: (msg) {
          try {
            final data = jsonDecode(msg.message);
            if (data is Map && data['type'] == 'captions') {
              final srt = (data['srt'] ?? '').toString();
              if (srt.isNotEmpty && mounted) {
                setState(() {
                  _capturedSrt = srt;
                  _currentTitle = (data['title'] ?? _currentTitle).toString();
                });
              }
            }
          } catch (_) {}
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) async {
            if (!mounted) return;
            final title = await _webCtrl?.getTitle() ?? '';
            if (!mounted) return;
            setState(() {
              _currentUrl = url;
              _currentTitle = title.replaceAll(' - YouTube', '').trim();
              _urlOrSearchCtrl.text = url;
            });
            await _webCtrl?.runJavaScript(_jsCaptionHook);
          },
          onUrlChange: (change) {
            if (change.url != null && mounted) {
              setState(() {
                _currentUrl = change.url!;
                _urlOrSearchCtrl.text = change.url!;
                _capturedSrt = '';
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(_currentUrl));

    _webCtrl = ctrl;
  }

  Future<void> _navigateFromInput() async {
    final raw = _urlOrSearchCtrl.text.trim();
    if (raw.isEmpty) return;

    Uri target;
    final parsedId = YouTubeService.parseVideoId(raw);
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      target = Uri.parse(raw);
    } else if (parsedId != null) {
      target = Uri.parse('https://m.youtube.com/watch?v=${parsedId.value}');
    } else {
      target = Uri.https('m.youtube.com', '/results', {'search_query': raw});
    }

    await _webCtrl?.loadRequest(target);
  }

  Future<void> _downloadCurrentVideoAudio() async {
    if (_isDownloading) return;
    final urlToUse = YouTubeService.parseVideoId(_currentUrl) != null
        ? _currentUrl
        : _urlOrSearchCtrl.text.trim();

    if (YouTubeService.parseVideoId(urlToUse) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Open a YouTube video first (or paste a YouTube link above).'),
        ),
      );
      return;
    }

    final token = AiCancelToken();
    setState(() {
      _isDownloading = true;
      _cancelToken = token;
      _progress = null;
      _statusText = 'Starting YouTube audio extraction...';
    });

    try {
      final res = await YouTubeService.instance.downloadAudioAndCaptions(
        urlOrId: urlToUse,
        tempLessonId: 0,
        titleOverride: _currentTitle,
        webViewSrtFallback: _capturedSrt,
        cancelToken: token,
        onProgress: (status, prog) {
          if (!mounted) return;
          setState(() {
            _statusText = status;
            _progress = prog;
          });
        },
      );

      var finalCues = res.cues;
      final controller = AppController.instance;
      final hasAnyKey =
          controller.configuredProviders.values.any((v) => v == true);

      if (_autoTranslateAr && finalCues.isNotEmpty && hasAnyKey) {
        if (mounted) {
          setState(() {
            _progress = null;
            _statusText =
                'Translating ${finalCues.length} captions to Arabic via AI...';
          });
        }
        try {
          finalCues = await AiPipelineService.instance.translateCuesBatch(
            cues: finalCues,
            provider: controller.activeProvider,
            modelsByProvider: controller.providerModels,
            cancelToken: token,
          );
        } catch (_) {
          // Keep German cues even if translation hits quota
        }
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final lesson = MediaLesson(
        title: res.title,
        sourceType: MediaSourceType.audio,
        localMediaPath: res.audioPath,
        remoteUrl: 'https://www.youtube.com/watch?v=${res.videoId}',
        durationMs: res.durationMs,
        domainTag: 'YouTube DE',
        cefrLevel: 'B2',
        createdAtMs: nowMs,
      );

      final lessonId = await DatabaseService.instance.insertLesson(lesson);
      final fixedCues = finalCues
          .map((c) => c.copyWith(lessonId: lessonId))
          .toList();

      final cards = fixedCues
          .map(
            (c) => SrsCard(
              frontDe: c.textDe,
              backTranslation: c.textAr.isNotEmpty ? c.textAr : 'YouTube Cue',
              cefrLevel: c.cefrLevel,
              domainTag: 'YouTube DE',
              audioPath: res.audioPath,
              audioStartMs: c.startMs,
              audioEndMs: c.endMs,
              exampleDe: c.textDe,
              exampleAr: c.textAr,
              frequencyScore: 1.1,
              nextReviewAtMs: nowMs,
            ),
          )
          .toList();

      await DatabaseService.instance.insertCuesAndCards(
        cues: fixedCues,
        cards: cards,
      );
      await controller.refreshAll();

      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _statusText = '';
      });

      final savedLesson = lesson.copyWith(
        id: lessonId,
        cueCount: fixedCues.length,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Downloaded M4A audio + ${fixedCues.length} synced cues!',
          ),
        ),
      );

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ShadowingStudioScreen(lesson: savedLesson),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _statusText = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasVideoUrl = YouTubeService.parseVideoId(_currentUrl) != null ||
        YouTubeService.parseVideoId(_urlOrSearchCtrl.text) != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('YouTube Shadowing Browser'),
        actions: [
          IconButton(
            tooltip: 'Back',
            onPressed: () async {
              if (await _webCtrl?.canGoBack() == true) {
                await _webCtrl?.goBack();
              }
            },
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          ),
          IconButton(
            tooltip: 'Reload',
            onPressed: () => _webCtrl?.reload(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            color: AriseTheme.bgSurface,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _urlOrSearchCtrl,
                        textInputAction: TextInputAction.go,
                        onSubmitted: (_) => _navigateFromInput(),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Search YouTube or paste video link...',
                          prefixIcon: Icon(Icons.search, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      onPressed: _navigateFromInput,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilterChip(
                      label: const Text('Auto AR Subtitles'),
                      selected: _autoTranslateAr,
                      onSelected: (v) => setState(() => _autoTranslateAr = v),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed:
                            _isDownloading ? null : _downloadCurrentVideoAudio,
                        icon: Icon(
                          hasVideoUrl
                              ? Icons.download_for_offline
                              : Icons.ondemand_video,
                        ),
                        label: Text(
                          _isDownloading
                              ? 'Downloading...'
                              : 'Download Audio + Subtitles',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_isDownloading) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _statusText,
                              style: const TextStyle(
                                color: AriseTheme.neonCyan,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(value: _progress),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _cancelToken?.cancel(),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _webCtrl == null
                ? const Center(child: CircularProgressIndicator())
                : WebViewWidget(controller: _webCtrl!),
          ),
        ],
      ),
    );
  }
}
