// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/arise_theme.dart';
import '../../data/audio/precision_audio_player.dart';
import '../../data/local/database_service.dart';
import '../../domain/models/srs_card.dart';
import '../state/app_controller.dart';

class SrsReviewScreen extends StatefulWidget {
  const SrsReviewScreen({super.key});

  @override
  State<SrsReviewScreen> createState() => _SrsReviewScreenState();
}

class _SrsReviewScreenState extends State<SrsReviewScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  bool _vocabMode = false;
  bool _revealed = false;
  int _sessionXp = 0;
  int _sessionCount = 0;
  List<SrsCard> _allVocab = [];
  bool _loadingVocab = false;
  int? _playingCardId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadVocab([String query = '']) async {
    setState(() => _loadingVocab = true);
    final list = await DatabaseService.instance.getAllCards(
      limit: 300,
      query: query,
    );
    if (!mounted) return;
    setState(() {
      _allVocab = list;
      _loadingVocab = false;
    });
  }

  Future<void> _playCardExample(SrsCard card) async {
    if (!card.hasAudioExample) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No audio clip linked yet. Import from YouTube or attach audio.'),
        ),
      );
      return;
    }

    if (_playingCardId == card.id &&
        PrecisionAudioPlayer.instance.isPlayingSegment) {
      await PrecisionAudioPlayer.instance.stop();
      if (mounted) setState(() => _playingCardId = null);
      return;
    }

    setState(() => _playingCardId = card.id);
    try {
      await PrecisionAudioPlayer.instance.playSegment(
        audioPath: card.audioPath!,
        startMs: card.audioStartMs,
        endMs: card.audioEndMs,
        segmentKey: 'card_${card.id}',
        onCompleted: () {
          if (mounted) setState(() => _playingCardId = null);
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _playingCardId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Audio error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Center(
                        child: Text('SRS Quests (${controller.dueCards.length})'),
                      ),
                      selected: !_vocabMode,
                      onSelected: (_) => setState(() => _vocabMode = false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: Center(
                        child: Text('Vocab & Examples (${controller.totalCards})'),
                      ),
                      selected: _vocabMode,
                      onSelected: (_) {
                        setState(() => _vocabMode = true);
                        _loadVocab(_searchCtrl.text);
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _vocabMode
                  ? _buildVocabVault()
                  : _buildSrsQueue(controller),
            ),
          ],
        );
      },
    );
  }

  Widget _buildVocabVault() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            onChanged: _loadVocab,
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'Search German word, Arabic meaning, or sentence...',
              prefixIcon: Icon(Icons.search, size: 18),
            ),
          ),
        ),
        Expanded(
          child: _loadingVocab
              ? const Center(child: CircularProgressIndicator())
              : _allVocab.isEmpty
                  ? const Center(
                      child: Text(
                        'No vocabulary items match your search.',
                        style: TextStyle(color: AriseTheme.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: _allVocab.length,
                      itemBuilder: (context, idx) {
                        final card = _allVocab[idx];
                        final isPlaying = _playingCardId == card.id;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    card.frontDe,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                _BadgeChip(
                                  label: card.cefrLevel,
                                  color: AriseTheme.neonCyan,
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  card.backTranslation,
                                  style: const TextStyle(
                                    color: AriseTheme.neonCyan,
                                    fontSize: 13,
                                  ),
                                ),
                                if (card.exampleDe.isNotEmpty &&
                                    card.exampleDe != card.frontDe) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '“${card.exampleDe}”',
                                    style: const TextStyle(
                                      color: AriseTheme.textSecondary,
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            trailing: IconButton.filledTonal(
                              tooltip: card.hasAudioExample
                                  ? 'Hear Exact Sentence Audio'
                                  : 'No Audio Linked',
                              onPressed: card.hasAudioExample
                                  ? () => _playCardExample(card)
                                  : null,
                              icon: Icon(
                                isPlaying ? Icons.stop : Icons.volume_up,
                                color: card.hasAudioExample
                                    ? AriseTheme.clinicalEmerald
                                    : AriseTheme.textSecondary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildSrsQueue(AppController controller) {
    final queue = controller.dueCards;

    if (queue.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.task_alt,
                size: 64,
                color: AriseTheme.clinicalEmerald,
              ),
              const SizedBox(height: 16),
              const Text(
                'All SRS Quests Cleared!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Total cards in deck: ${controller.totalCards}\nSession XP earned: +$_sessionXp XP',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AriseTheme.textSecondary),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: controller.refreshAll,
                icon: const Icon(Icons.refresh),
                label: const Text('Check Queue'),
              ),
            ],
          ),
        ),
      );
    }

    final card = queue.first;
    final isPlaying = _playingCardId == card.id;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'QUEUE: ${queue.length} DUE • $_sessionCount DONE',
                style: const TextStyle(
                  color: AriseTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
              Text(
                '+$_sessionXp XP',
                style: const TextStyle(
                  color: AriseTheme.neonCyan,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Card(
              child: InkWell(
                onTap: () => setState(() => _revealed = !_revealed),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _BadgeChip(
                                    label: card.cefrLevel,
                                    color: AriseTheme.neonCyan,
                                  ),
                                  _BadgeChip(
                                    label: card.domainTag,
                                    color: card.isClinical
                                        ? AriseTheme.clinicalEmerald
                                        : AriseTheme.arcaneViolet,
                                  ),
                                  if (card.errorWeight > 1.2)
                                    _BadgeChip(
                                      label:
                                          'Priority ${card.errorWeight.toStringAsFixed(1)}x',
                                      color: AriseTheme.alertCrimson,
                                    ),
                                ],
                              ),
                            ),
                            if (card.hasAudioExample)
                              IconButton.filledTonal(
                                tooltip: 'Hear Sentence Audio Example',
                                onPressed: () => _playCardExample(card),
                                icon: Icon(
                                  isPlaying ? Icons.stop : Icons.volume_up,
                                  color: AriseTheme.clinicalEmerald,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          card.frontDe,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                        if (card.exampleDe.isNotEmpty &&
                            card.exampleDe != card.frontDe) ...[
                          const SizedBox(height: 10),
                          Text(
                            '“${card.exampleDe}”',
                            style: const TextStyle(
                              color: AriseTheme.textSecondary,
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        if (!_revealed)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AriseTheme.bgElevated,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.touch_app,
                                  size: 18,
                                  color: AriseTheme.neonCyan,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Tap card to reveal translation & grammar',
                                  style: TextStyle(
                                    color: AriseTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          const Divider(color: AriseTheme.borderCyan),
                          const SizedBox(height: 12),
                          Text(
                            card.backTranslation,
                            style: const TextStyle(
                              fontSize: 16,
                              color: AriseTheme.neonCyan,
                              height: 1.45,
                            ),
                          ),
                          if (card.exampleAr.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              card.exampleAr,
                              style: const TextStyle(
                                color: AriseTheme.clinicalEmerald,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          if (card.notes.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              card.notes,
                              style: const TextStyle(
                                color: AriseTheme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          _LinguisticTags(card: card),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!_revealed)
            FilledButton(
              onPressed: () => setState(() => _revealed = true),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Reveal Answer'),
              ),
            )
          else
            Row(
              children: [
                _RateButton(
                  label: 'Again',
                  sub: 'Re-queue',
                  color: AriseTheme.alertCrimson,
                  onTap: () => _rate(card, SrsRating.again),
                ),
                const SizedBox(width: 8),
                _RateButton(
                  label: 'Hard',
                  sub: '${(card.intervalDays * 1.2).ceil().clamp(1, 365)}d',
                  color: AriseTheme.goldRank,
                  onTap: () => _rate(card, SrsRating.hard),
                ),
                const SizedBox(width: 8),
                _RateButton(
                  label: 'Good',
                  sub: card.repetitions == 0
                      ? '1d'
                      : '${(card.intervalDays * card.easeFactor).round().clamp(1, 365)}d',
                  color: AriseTheme.neonCyan,
                  onTap: () => _rate(card, SrsRating.good),
                ),
                const SizedBox(width: 8),
                _RateButton(
                  label: 'Easy',
                  sub: '+XP',
                  color: AriseTheme.clinicalEmerald,
                  onTap: () => _rate(card, SrsRating.easy),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _rate(SrsCard card, SrsRating rating) async {
    await PrecisionAudioPlayer.instance.stop();
    final outcome = await AppController.instance.submitSrsReview(
      card: card,
      rating: rating,
    );
    if (!mounted) return;
    setState(() {
      _revealed = false;
      _playingCardId = null;
      _sessionCount += 1;
      _sessionXp += outcome.xpAwarded;
    });
  }
}

class _LinguisticTags extends StatelessWidget {
  const _LinguisticTags({required this.card});

  final SrsCard card;

  @override
  Widget build(BuildContext context) {
    final items = <(String, List<String>, Color)>[
      ('Separable', card.separableVerbs, AriseTheme.neonCyan),
      ('Rektion', card.verbPrepositions, AriseTheme.arcaneViolet),
      ('Redewendung', card.idioms, AriseTheme.goldRank),
      ('Family', card.synonymFamily, AriseTheme.clinicalEmerald),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in items)
          if (group.$2.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in group.$2)
                  _BadgeChip(label: '${group.$1}: $item', color: group.$3),
              ],
            ),
          ],
      ],
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RateButton extends StatelessWidget {
  const _RateButton({
    required this.label,
    required this.sub,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.65)),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              Text(
                sub,
                style: const TextStyle(
                  color: AriseTheme.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
