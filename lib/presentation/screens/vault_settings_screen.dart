import 'dart:io';

import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/arise_theme.dart';
import '../../core/utils/time_formatter.dart';
import '../../data/local/backup_service.dart';
import '../../data/local/database_service.dart';
import '../../data/local/media_storage_service.dart';
import '../../data/local/vault_service.dart';
import '../../data/parsers/pipe_importer.dart';
import '../../domain/models/ai_extraction.dart';
import '../../domain/models/media_lesson.dart';
import '../state/app_controller.dart';

class VaultSettingsScreen extends StatefulWidget {
  const VaultSettingsScreen({super.key});

  @override
  State<VaultSettingsScreen> createState() => _VaultSettingsScreenState();
}

class _VaultSettingsScreenState extends State<VaultSettingsScreen> {
  final _pipeController = TextEditingController();
  final _batchTitleController = TextEditingController(
    text: 'Pipe Batch: FSP & Goethe B2',
  );

  final Map<AiProviderType, TextEditingController> _keyControllers = {
    for (final p in AiProviderType.values) p: TextEditingController(),
  };
  final Map<AiProviderType, TextEditingController> _modelControllers = {
    for (final p in AiProviderType.values) p: TextEditingController(),
  };

  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadVaultFields();
  }

  @override
  void dispose() {
    _pipeController.dispose();
    _batchTitleController.dispose();
    for (final c in _keyControllers.values) {
      c.dispose();
    }
    for (final c in _modelControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadVaultFields() async {
    final controller = AppController.instance;
    for (final p in AiProviderType.values) {
      final key = await VaultService.instance.getApiKey(p);
      if (key != null && mounted) {
        _keyControllers[p]!.text = key;
      }
      if (mounted) {
        _modelControllers[p]!.text =
            controller.providerModels[p] ?? p.defaultModel;
      }
    }
  }

  Future<void> _importPipeText(String raw) async {
    if (raw.trim().isEmpty) return;
    setState(() => _isBusy = true);
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final title = _batchTitleController.text.trim().isEmpty
          ? 'Pipe Batch Import'
          : _batchTitleController.text.trim();

      final lessonId = await DatabaseService.instance.insertLesson(
        MediaLesson(
          title: title,
          sourceType: MediaSourceType.textOnly,
          domainTag: 'Batch Pipe',
          cefrLevel: 'B2',
          createdAtMs: nowMs,
        ),
      );

      final parsed = PipeImporter.parse(
        content: raw,
        lessonId: lessonId,
        nowMs: nowMs,
      );

      await DatabaseService.instance.insertCuesAndCards(
        cues: parsed.cues,
        cards: parsed.cards,
      );

      await AppController.instance.refreshAll();
      _pipeController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${parsed.cues.length} cues & SRS cards (${parsed.skippedLines} skipped).',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pickPipeTxtFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'csv'],
    );
    if (res == null || res.files.single.path == null) return;
    final content = await File(res.files.single.path!).readAsString();
    await _importPipeText(content);
  }

  Future<void> _exportZip() async {
    setState(() => _isBusy = true);
    try {
      final zipFile = await BackupService.instance.exportBackupZip();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(zipFile.path)],
          text: 'ARISE • THE SYSTEM DE Full Offline Backup',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _restoreZip() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (res == null || res.files.single.path == null) return;
    setState(() => _isBusy = true);
    try {
      await BackupService.instance
          .restoreBackupZip(File(res.files.single.path!));
      await AppController.instance.refreshAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restore failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final quota = controller.quotaStatus;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionHeader('PIPE-DELIMITED BATCH INGESTION (|)'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _batchTitleController,
                      decoration: const InputDecoration(
                        labelText: 'Target Batch Title',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _pipeController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Paste lines: DE | AR | EN | CEFR | TAG',
                        hintText:
                            'Haben Sie Vorerkrankungen? | هل لديك أمراض سابقة؟ | Do you have pre-existing conditions? | B2 | FSP Clinical',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isBusy ? null : _pickPipeTxtFile,
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Pick .txt File'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isBusy
                                ? null
                                : () => _importPipeText(_pipeController.text),
                            icon: const Icon(Icons.bolt),
                            label: const Text('Ingest Batch'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            _sectionHeader('MULTI-PROVIDER AI KEY VAULT'),
            ...AiProviderType.values.map((provider) {
              final configured =
                  controller.configuredProviders[provider] ?? false;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            provider.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          Icon(
                            configured
                                ? Icons.verified_user
                                : Icons.lock_outline,
                            size: 18,
                            color: configured
                                ? AriseTheme.clinicalEmerald
                                : AriseTheme.textSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _keyControllers[provider],
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'API Key (Encrypted Android Keystore)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _modelControllers[provider],
                        decoration: InputDecoration(
                          labelText: 'Model ID (default: ${provider.defaultModel})',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: () async {
                            await controller.saveApiKey(
                              provider,
                              _keyControllers[provider]!.text,
                            );
                            await controller.setProviderModel(
                              provider,
                              _modelControllers[provider]!.text,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${provider.displayName} vaulted securely.',
                                ),
                              ),
                            );
                          },
                          child: const Text('Save to Vault'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            _sectionHeader('ZIP BACKUP & OFFLINE STORAGE QUOTA'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Local Media & Recordings: ${TimeFormatter.formatBytes(quota.usedBytes)} / ${TimeFormatter.formatBytes(quota.quotaBytes)} (${quota.fileCount} files)',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isBusy ? null : _exportZip,
                            icon: const Icon(Icons.archive_outlined),
                            label: const Text('Export ZIP'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isBusy ? null : _restoreZip,
                            icon: const Icon(Icons.unarchive_outlined),
                            label: const Text('Restore ZIP'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () async {
                              await DatabaseService.instance.clearAiCache();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('AI response cache cleared.'),
                                ),
                              );
                            },
                            child: const Text('Clear AI Cache'),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: () async {
                              await MediaStorageService.instance
                                  .clearAllMedia();
                              await controller.refreshAll();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Downloaded media cleared.'),
                                ),
                              );
                            },
                            child: const Text(
                              'Purge Media Files',
                              style: TextStyle(color: AriseTheme.alertCrimson),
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
      },
    );
  }

  Widget _sectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: AriseTheme.textSecondary,
        ),
      ),
    );
  }
}
