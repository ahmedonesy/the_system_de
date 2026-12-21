// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/arise_theme.dart';
import '../../data/ai/ai_pipeline_service.dart';
import '../../data/local/database_service.dart';
import '../../domain/models/ai_extraction.dart';
import '../../domain/models/elena_message.dart';
import '../../domain/models/srs_card.dart';
import '../state/app_controller.dart';

class ElenaScreen extends StatefulWidget {
  const ElenaScreen({
    super.key,
    this.initialPrompt,
    this.initialMode = ElenaDrillMode.contextExplain,
  });

  final String? initialPrompt;
  final ElenaDrillMode initialMode;

  @override
  State<ElenaScreen> createState() => _ElenaScreenState();
}

class _ElenaScreenState extends State<ElenaScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late ElenaDrillMode _mode;
  AiCancelToken? _activeCancelToken;
  bool _isLoading = false;
  AiExtractionResult? _lastExtraction;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      _inputController.text = widget.initialPrompt!;
    }
  }

  @override
  void dispose() {
    _activeCancelToken?.cancel();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isLoading) return;

    final controller = AppController.instance;
    final provider = controller.activeProvider;
    final model = controller.activeModel;

    _inputController.clear();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await controller.addElenaMessage(
      ElenaMessage(
        role: 'user',
        content: text,
        mode: _mode,
        createdAtMs: nowMs,
      ),
    );
    _scrollToBottom();

    final cancelToken = AiCancelToken();
    setState(() {
      _isLoading = true;
      _activeCancelToken = cancelToken;
    });

    try {
      final reply = await AiPipelineService.instance.askElena(
        mode: _mode,
        userInput: text,
        recentHistory: controller.elenaMessages,
        provider: provider,
        model: model,
        modelsByProvider: controller.providerModels,
        cancelToken: cancelToken,
      );

      await controller.addElenaMessage(
        ElenaMessage(
          role: 'assistant',
          content: reply,
          mode: _mode,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          providerName: '${provider.displayName} • $model',
        ),
      );
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _activeCancelToken = null;
        });
      }
    }
  }

  Future<void> _runExtractor() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isLoading) return;

    final controller = AppController.instance;
    final cancelToken = AiCancelToken();
    setState(() {
      _isLoading = true;
      _activeCancelToken = cancelToken;
    });

    try {
      final extraction = await AiPipelineService.instance.extractLinguistics(
        germanText: text,
        provider: controller.activeProvider,
        model: controller.activeModel,
        cancelToken: cancelToken,
      );

      if (!mounted) return;
      setState(() {
        _lastExtraction = extraction;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _activeCancelToken = null;
        });
      }
    }
  }

  Future<void> _saveExtractionToSrs(AiExtractionResult ex) async {
    await DatabaseService.instance.insertSrsCard(
      SrsCard(
        frontDe: ex.sourceText,
        backTranslation: '${ex.translationAr} • ${ex.translationEn}',
        cefrLevel: ex.cefrLevel,
        domainTag: ex.domainTag,
        isClinical: ex.isClinical,
        separableVerbs: ex.separableVerbs,
        verbPrepositions: ex.verbPrepositions,
        idioms: ex.redewendungen,
        synonymFamily: ex.synonymClusters,
        notes: ex.grammarSummary,
        frequencyScore: ex.isClinical ? 1.35 : 1.0,
        nextReviewAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await AppController.instance.refreshAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Extracted card added to SRS Quests.')),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final messages = controller.elenaMessages;
        final hasKey =
            controller.configuredProviders[controller.activeProvider] ?? false;

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: const BoxDecoration(
                color: AriseTheme.bgSurface,
                border: Border(
                  bottom: BorderSide(color: AriseTheme.borderCyan),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      DropdownButton<AiProviderType>(
                        value: controller.activeProvider,
                        underline: const SizedBox.shrink(),
                        items: AiProviderType.values
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(
                                  p.displayName,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (p) {
                          if (p != null) controller.setActiveProvider(p);
                        },
                      ),
                      const Spacer(),
                      if (!hasKey)
                        const Text(
                          'Key missing in Vault',
                          style: TextStyle(
                            color: AriseTheme.alertCrimson,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      IconButton(
                        tooltip: 'Clear chat history',
                        onPressed: controller.clearElenaHistory,
                        icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: ElenaDrillMode.values.map((m) {
                        final selected = m == _mode;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(m.title),
                            selected: selected,
                            onSelected: (_) => setState(() => _mode = m),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            if (_lastExtraction != null)
              _ExtractionCard(
                extraction: _lastExtraction!,
                onSaveSrs: () => _saveExtractionToSrs(_lastExtraction!),
                onClose: () => setState(() => _lastExtraction = null),
              ),
            Expanded(
              child: messages.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Elena • ${_mode.title}\n${_mode.subtitle}\n\nType a German sentence, FSP Anamnese attempt, or Goethe B2 essay prompt below.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AriseTheme.textSecondary),
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(14),
                      itemCount: messages.length,
                      itemBuilder: (context, idx) {
                        final m = messages[idx];
                        return Align(
                          alignment: m.isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.84,
                            ),
                            decoration: BoxDecoration(
                              color: m.isUser
                                  ? AriseTheme.neonCyan.withValues(alpha: 0.16)
                                  : AriseTheme.bgSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: m.isUser
                                    ? AriseTheme.neonCyan.withValues(alpha: 0.5)
                                    : AriseTheme.borderCyan,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.isUser
                                      ? 'You • ${m.mode.title}'
                                      : 'Elena${m.providerName.isNotEmpty ? ' • ${m.providerName}' : ''}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: m.isUser
                                        ? AriseTheme.neonCyan
                                        : AriseTheme.clinicalEmerald,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SelectableText(
                                  m.content,
                                  style: const TextStyle(height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (_isLoading)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Elena is processing...',
                        style: TextStyle(
                          color: AriseTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _activeCancelToken?.cancel(),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    IconButton.outlined(
                      tooltip: 'Structured Linguistic Extraction (JSON)',
                      onPressed: _isLoading ? null : _runExtractor,
                      icon: const Icon(Icons.auto_awesome),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'Ask Elena (${_mode.title})...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _isLoading ? null : _sendMessage,
                      icon: const Icon(Icons.send),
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
}

class _ExtractionCard extends StatelessWidget {
  const _ExtractionCard({
    required this.extraction,
    required this.onSaveSrs,
    required this.onClose,
  });

  final AiExtractionResult extraction;
  final VoidCallback onSaveSrs;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AriseTheme.bgElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AriseTheme.arcaneViolet),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'EXTRACTION • ${extraction.cefrLevel} • ${extraction.domainTag}',
                style: const TextStyle(
                  color: AriseTheme.arcaneViolet,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onSaveSrs,
                icon: const Icon(Icons.add_card, size: 16),
                label: const Text('Add SRS'),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          Text(
            '${extraction.translationAr} • ${extraction.translationEn}',
            style: const TextStyle(color: AriseTheme.neonCyan, fontSize: 12),
          ),
          if (extraction.grammarSummary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              extraction.grammarSummary,
              style: const TextStyle(fontSize: 12),
            ),
          ],
          if (extraction.separableVerbs.isNotEmpty)
            Text(
              'Separable: ${extraction.separableVerbs.join(', ')}',
              style: const TextStyle(
                fontSize: 11,
                color: AriseTheme.textSecondary,
              ),
            ),
          if (extraction.verbPrepositions.isNotEmpty)
            Text(
              'Rektion: ${extraction.verbPrepositions.join(', ')}',
              style: const TextStyle(
                fontSize: 11,
                color: AriseTheme.textSecondary,
              ),
            ),
          if (extraction.synonymClusters.isNotEmpty)
            Text(
              'Synonyms/Family: ${extraction.synonymClusters.join(', ')}',
              style: const TextStyle(
                fontSize: 11,
                color: AriseTheme.clinicalEmerald,
              ),
            ),
        ],
      ),
    );
  }
}
