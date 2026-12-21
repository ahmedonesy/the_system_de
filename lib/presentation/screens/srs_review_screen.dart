// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/arise_theme.dart';
import '../../domain/models/srs_card.dart';
import '../state/app_controller.dart';

class SrsReviewScreen extends StatefulWidget {
  const SrsReviewScreen({super.key});

  @override
  State<SrsReviewScreen> createState() => _SrsReviewScreenState();
}

class _SrsReviewScreenState extends State<SrsReviewScreen> {
  bool _revealed = false;
  int _sessionXp = 0;
  int _sessionCount = 0;

  @override
  Widget build(BuildContext context) {
    final controller = AppController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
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
              const SizedBox(height: 12),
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
                            Wrap(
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
                                        'High Priority (${card.errorWeight.toStringAsFixed(1)}x)',
                                    color: AriseTheme.alertCrimson,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            Text(
                              card.frontDe,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                height: 1.4,
                              ),
                            ),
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
      },
    );
  }

  Future<void> _rate(SrsCard card, SrsRating rating) async {
    final outcome = await AppController.instance.submitSrsReview(
      card: card,
      rating: rating,
    );
    if (!mounted) return;
    setState(() {
      _revealed = false;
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
