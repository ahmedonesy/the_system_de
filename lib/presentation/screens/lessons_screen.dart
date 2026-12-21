import 'dart:io';

import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../../core/theme/arise_theme.dart';
import '../../core/utils/time_formatter.dart';
import '../../data/local/database_service.dart';
import '../../data/local/media_storage_service.dart';
import '../../data/parsers/subtitle_parser.dart';
import '../../domain/models/ai_extraction.dart';
import '../../domain/models/media_lesson.dart';
import '../../domain/models/srs_card.dart';
import '../state/app_controller.dart';
import 'shadowing_studio_screen.dart';
import 'youtube_browser_screen.dart';

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  @override
  Widget build(BuildContext context) {
    final controller = AppController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final lessons = controller.lessons;
        return Scaffold(
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: InkWell(
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const YouTubeBrowserScreen(),
                      ),
                    );
                    await controller.refreshAll();
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        colors: [
                          AriseTheme.alertCrimson.withValues(alpha: 0.22),
                          AriseTheme.bgElevated,
                        ],
                      ),
                      border: Border.all(
                        color: AriseTheme.alertCrimson.withValues(alpha: 0.65),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.smart_display,
                          color: AriseTheme.alertCrimson,
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'YouTube Browser & Audio Downloader',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Browse YouTube, extract German SRT + download M4A audio offline',
                                style: TextStyle(
                                  color: AriseTheme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 16,
                          color: AriseTheme.alertCrimson,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: controller.refreshAll,
                  child: lessons.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: const [
                            SizedBox(height: 40),
                            Icon(
                              Icons.movie_filter_outlined,
                              size: 56,
                              color: AriseTheme.textSecondary,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No Shadowing Lessons Yet',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tap YouTube Browser above or + below to import video/audio + SRT.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AriseTheme.textSecondary),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                          itemCount: lessons.length,
                          itemBuilder: (context, idx) {
                            final lesson = lessons[idx];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: AriseTheme.neonCyan
                                      .withValues(alpha: 0.14),
                                  child: Icon(
                                    lesson.sourceType == MediaSourceType.video
                                        ? Icons.videocam
                                        : lesson.sourceType ==
                                                MediaSourceType.audio
                                            ? Icons.audiotrack
                                            : Icons.notes,
                                    color: AriseTheme.neonCyan,
                                  ),
                                ),
                                title: Text(
                                  lesson.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '${lesson.cefrLevel} • ${lesson.domainTag} • ${lesson.cueCount} cues'
                                    '${lesson.hasMedia ? ' • Offline Audio/Video Ready' : ' • Text Mode'}',
                                    style: const TextStyle(
                                      color: AriseTheme.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    if (value == 'open') {
                                      await _openStudio(lesson);
                                    } else if (value == 'delete' &&
                                        lesson.id != null) {
                                      await DatabaseService.instance
                                          .deleteLesson(lesson.id!);
                                      await controller.refreshAll();
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'open',
                                      child: Text('Open Shadowing Studio'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete Lesson'),
                                    ),
                                  ],
                                ),
                                onTap: () => _openStudio(lesson),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _showImportDialog,
            icon: const Icon(Icons.add),
            label: const Text('Local / URL'),
          ),
        );
      },
    );
  }

  Future<void> _openStudio(MediaLesson lesson) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShadowingStudioScreen(lesson: lesson),
      ),
    );
    await AppController.instance.refreshAll();
  }

  Future<void> _showImportDialog() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AriseTheme.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => const _ImportLessonSheet(),
    );
  }
}

class _ImportLessonSheet extends StatefulWidget {
  const _ImportLessonSheet();

  @override
  State<_ImportLessonSheet> createState() => _ImportLessonSheetState();
}

class _ImportLessonSheetState extends State<_ImportLessonSheet> {
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  final _srtPasteController = TextEditingController();

  String _domainTag = 'FSP Clinical';
  String _cefrLevel = 'C1';
  File? _pickedMediaFile;
  String? _pickedMediaName;
  String? _pickedSrtContent;
  String? _pickedSrtName;

  bool _isBusy = false;
  String _statusText = '';
  double? _downloadProgress;
  AiCancelToken? _cancelToken;

  @override
  void dispose() {
    _cancelToken?.cancel();
    _titleController.dispose();
    _urlController.dispose();
    _srtPasteController.dispose();
    super.dispose();
  }

  Future<void> _pickLocalMedia() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp4', 'mkv', 'webm', 'mov', 'mp3', 'm4a', 'wav'],
    );
    if (result == null || result.files.single.path == null) return;
    final file = File(result.files.single.path!);
    setState(() {
      _pickedMediaFile = file;
      _pickedMediaName = result.files.single.name;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text =
            p.basenameWithoutExtension(result.files.single.name);
      }
    });
  }

  Future<void> _pickSubtitleFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['srt', 'vtt', 'txt'],
    );
    if (result == null || result.files.single.path == null) return;
    final file = File(result.files.single.path!);
    final content = await file.readAsString();
    setState(() {
      _pickedSrtContent = content;
      _pickedSrtName = result.files.single.name;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text =
            p.basenameWithoutExtension(result.files.single.name);
      }
    });
  }

  Future<void> _saveLesson() async {
    final title = _titleController.text.trim().isEmpty
        ? 'German Shadowing Lesson'
        : _titleController.text.trim();

    setState(() {
      _isBusy = true;
      _statusText = 'Preparing local media & subtitles...';
      _downloadProgress = null;
    });

    try {
      String? localMediaPath;
      MediaSourceType sourceType = MediaSourceType.textOnly;
      final remoteUrl = _urlController.text.trim();

      if (_pickedMediaFile != null) {
        setState(() => _statusText = 'Copying media to offline vault...');
        localMediaPath = await MediaStorageService.instance
            .copyLocalFileToMedia(
                _pickedMediaFile!, _pickedMediaName ?? 'media.mp4');
        sourceType = _detectSourceType(localMediaPath);
      } else if (remoteUrl.isNotEmpty) {
        _cancelToken = AiCancelToken();
        final ext = p.extension(Uri.parse(remoteUrl).path);
        final targetName =
            '${DateTime.now().millisecondsSinceEpoch}_${_sanitize(title)}${ext.isEmpty ? '.mp4' : ext}';
        setState(() => _statusText = 'Downloading with resume/retry...');
        localMediaPath = await MediaStorageService.instance.downloadWithResume(
          url: remoteUrl,
          targetFilename: targetName,
          cancelToken: _cancelToken,
          onProgress: (received, total) {
            if (!mounted) return;
            setState(() {
              _downloadProgress =
                  total != null && total > 0 ? received / total : null;
              _statusText = total != null
                  ? 'Downloaded ${TimeFormatter.formatBytes(received)} / ${TimeFormatter.formatBytes(total)}'
                  : 'Downloaded ${TimeFormatter.formatBytes(received)}...';
            });
          },
        );
        sourceType = _detectSourceType(localMediaPath);
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final lessonId = await DatabaseService.instance.insertLesson(
        MediaLesson(
          title: title,
          sourceType: sourceType,
          localMediaPath: localMediaPath,
          remoteUrl: remoteUrl.isEmpty ? null : remoteUrl,
          domainTag: _domainTag,
          cefrLevel: _cefrLevel,
          createdAtMs: nowMs,
        ),
      );

      final subtitleRaw = _pickedSrtContent ?? _srtPasteController.text.trim();
      if (subtitleRaw.isNotEmpty) {
        final cues = SubtitleParser.parse(
          content: subtitleRaw,
          lessonId: lessonId,
          defaultCefr: _cefrLevel,
          defaultClinical: _domainTag.toLowerCase().contains('fsp'),
        );
        final cards = cues
            .map(
              (c) => SrsCard(
                frontDe: c.textDe,
                backTranslation: [
                  if (c.textAr.isNotEmpty) c.textAr,
                  if (c.textEn.isNotEmpty) c.textEn,
                ].join(' • '),
                cefrLevel: c.cefrLevel,
                domainTag: _domainTag,
                isClinical: c.isClinical,
                audioPath: localMediaPath,
                audioStartMs: c.startMs,
                audioEndMs: c.endMs,
                exampleDe: c.textDe,
                exampleAr: c.textAr,
                frequencyScore: c.isClinical ? 1.3 : 1.0,
                nextReviewAtMs: nowMs,
              ),
            )
            .toList();

        await DatabaseService.instance.insertCuesAndCards(
          cues: cues,
          cards: cards,
        );
      }

      await AppController.instance.refreshAll();
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _statusText = 'Error: $e';
      });
    }
  }

  MediaSourceType _detectSourceType(String path) {
    final ext = p.extension(path).toLowerCase();
    if (ext == '.mp3' || ext == '.m4a' || ext == '.wav' || ext == '.aac') {
      return MediaSourceType.audio;
    }
    return MediaSourceType.video;
  }

  String _sanitize(String raw) =>
      raw.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Import Local Lesson / Direct URL',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Lesson Title',
                hintText: 'e.g. FSP Innere Medizin Visite',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _domainTag,
                    decoration: const InputDecoration(labelText: 'Track'),
                    items: const [
                      DropdownMenuItem(
                          value: 'FSP Clinical', child: Text('FSP Clinical')),
                      DropdownMenuItem(
                          value: 'Goethe B2', child: Text('Goethe B2')),
                      DropdownMenuItem(
                          value: 'General C1', child: Text('General C1')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _domainTag = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _cefrLevel,
                    decoration: const InputDecoration(labelText: 'CEFR'),
                    items: const ['A2', 'B1', 'B2', 'C1']
                        .map((lvl) =>
                            DropdownMenuItem(value: lvl, child: Text(lvl)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _cefrLevel = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isBusy ? null : _pickLocalMedia,
                    icon: const Icon(Icons.video_file_outlined),
                    label: Text(
                      _pickedMediaName ?? 'Pick Video/Audio',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isBusy ? null : _pickSubtitleFile,
                    icon: const Icon(Icons.subtitles_outlined),
                    label: Text(
                      _pickedSrtName ?? 'Pick SRT/VTT',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'Or Direct MP4/M4A URL (HTTP Range Resume)',
                hintText: 'https://.../german_clip.m4a',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _srtPasteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Or Paste SRT / VTT Subtitles',
                hintText: '00:00:01,000 --> 00:00:04,500\nGuten Tag...',
              ),
            ),
            if (_statusText.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                _statusText,
                style: const TextStyle(
                  color: AriseTheme.neonCyan,
                  fontSize: 12,
                ),
              ),
              if (_downloadProgress != null) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(value: _downloadProgress),
              ],
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                if (_isBusy && _cancelToken != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _cancelToken?.cancel();
                        setState(() {
                          _isBusy = false;
                          _statusText = 'Cancelled.';
                        });
                      },
                      child: const Text('Cancel'),
                    ),
                  ),
                if (_isBusy && _cancelToken != null) const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _isBusy ? null : _saveLesson,
                    child: Text(_isBusy ? 'Importing...' : 'Create Lesson'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
