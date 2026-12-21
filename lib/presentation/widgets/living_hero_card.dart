import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/arise_theme.dart';
import '../../domain/models/player_stats.dart';

class HeroEvolutionStage {
  const HeroEvolutionStage({
    required this.rank,
    required this.title,
    required this.minLevel,
    required this.assetPath,
    required this.auraColor,
  });

  final String rank;
  final String title;
  final int minLevel;
  final String assetPath;
  final Color auraColor;
}

const List<HeroEvolutionStage> kHeroStages = [
  HeroEvolutionStage(
    rank: 'E-Rank',
    title: 'E-Rank Initiate',
    minLevel: 1,
    assetPath: 'assets/images/ranks/rank_e.jpg',
    auraColor: Color(0xFF38BDF8),
  ),
  HeroEvolutionStage(
    rank: 'D/C-Rank',
    title: 'Awakened Striker',
    minLevel: 3,
    assetPath: 'assets/images/ranks/rank_dc.jpg',
    auraColor: AriseTheme.neonCyan,
  ),
  HeroEvolutionStage(
    rank: 'B-Rank',
    title: 'Shadow Assassin',
    minLevel: 15,
    assetPath: 'assets/images/ranks/rank_b.jpg',
    auraColor: Color(0xFF22D3EE),
  ),
  HeroEvolutionStage(
    rank: 'A-Rank',
    title: 'Arcane Necromancer',
    minLevel: 25,
    assetPath: 'assets/images/ranks/rank_a.jpg',
    auraColor: AriseTheme.arcaneViolet,
  ),
  HeroEvolutionStage(
    rank: 'S-Rank',
    title: 'Shadow Commander',
    minLevel: 35,
    assetPath: 'assets/images/ranks/rank_s.jpg',
    auraColor: AriseTheme.goldRank,
  ),
  HeroEvolutionStage(
    rank: 'Shadow Monarch',
    title: 'King of Kings',
    minLevel: 50,
    assetPath: 'assets/images/ranks/rank_monarch.jpg',
    auraColor: Color(0xFFC084FC),
  ),
];

HeroEvolutionStage stageForStats(PlayerStats stats) {
  var current = kHeroStages.first;
  for (final s in kHeroStages) {
    if (stats.level >= s.minLevel) current = s;
  }
  return current;
}

class LivingHeroCard extends StatefulWidget {
  const LivingHeroCard({
    super.key,
    required this.stats,
  });

  final PlayerStats stats;

  @override
  State<LivingHeroCard> createState() => _LivingHeroCardState();
}

class _LivingHeroCardState extends State<LivingHeroCard>
    with TickerProviderStateMixin {
  late final AnimationController _breathCtrl;
  late final AnimationController _particleCtrl;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    )..repeat();
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    _particleCtrl.dispose();
    super.dispose();
  }

  void _openEvolutionGallery() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AriseTheme.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          maxChildSize: 0.92,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AriseTheme.borderCyan,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'HUNTER EVOLUTION CODEX',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  color: AriseTheme.neonCyan,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Current: LV.${widget.stats.level} • ${widget.stats.rank}',
                style: const TextStyle(
                  color: AriseTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(14),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: kHeroStages.length,
                  itemBuilder: (context, idx) {
                    final stage = kHeroStages[idx];
                    final unlocked = widget.stats.level >= stage.minLevel;
                    return Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: unlocked
                              ? stage.auraColor
                              : AriseTheme.borderCyan,
                          width: unlocked ? 1.5 : 1,
                        ),
                        color: AriseTheme.bgElevated,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ColorFiltered(
                                  colorFilter: unlocked
                                      ? const ColorFilter.mode(
                                          Colors.transparent,
                                          BlendMode.dst,
                                        )
                                      : const ColorFilter.mode(
                                          Color(0xBB070B14),
                                          BlendMode.darken,
                                        ),
                                  child: Image.asset(
                                    stage.assetPath,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (!unlocked)
                                  const Center(
                                    child: Icon(
                                      Icons.lock_outline,
                                      color: AriseTheme.textSecondary,
                                      size: 28,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stage.rank,
                                  style: TextStyle(
                                    color: unlocked
                                        ? stage.auraColor
                                        : AriseTheme.textSecondary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${stage.title} • LV.${stage.minLevel}+',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AriseTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = stageForStats(widget.stats);
    final rankColor = AriseTheme.rankColor(widget.stats.rank);

    return InkWell(
      onTap: _openEvolutionGallery,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedBuilder(
        animation: Listenable.merge([_breathCtrl, _particleCtrl]),
        builder: (context, _) {
          final breath = Curves.easeInOut.transform(_breathCtrl.value);
          final glowAlpha = 0.28 + (breath * 0.24);

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: [
                  AriseTheme.bgElevated,
                  rankColor.withValues(alpha: 0.16),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: rankColor.withValues(alpha: 0.65),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: stage.auraColor.withValues(alpha: glowAlpha * 0.45),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 108,
                  height: 126,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.translate(
                        offset: Offset(0, (breath - 0.5) * -5.0),
                        child: Transform.scale(
                          scale: 1.0 + (breath * 0.03),
                          child: Container(
                            width: 100,
                            height: 118,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: stage.auraColor.withValues(alpha: 0.85),
                                width: 1.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: stage.auraColor
                                      .withValues(alpha: glowAlpha),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              stage.assetPath,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _ManaAuraPainter(
                              progress: _particleCtrl.value,
                              color: stage.auraColor,
                              intensity: (widget.stats.level / 50).clamp(0.35, 1.0),
                            ),
                          ),
                        ),
                      ),
                    ],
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
                              color: rankColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: rankColor),
                            ),
                            child: Text(
                              widget.stats.rank.toUpperCase(),
                              style: TextStyle(
                                color: rankColor,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'LV.${widget.stats.level}',
                            style: const TextStyle(
                              color: AriseTheme.neonCyan,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.stats.hunterTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: widget.stats.levelProgress,
                          minHeight: 7,
                          backgroundColor: AriseTheme.bgVoid,
                          valueColor: AlwaysStoppedAnimation<Color>(rankColor),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${widget.stats.xp} / ${widget.stats.nextLevelTargetXp} XP',
                        style: const TextStyle(
                          color: AriseTheme.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Streak ${widget.stats.streakDays}d • Tap for Evolution Codex',
                        style: TextStyle(
                          color: stage.auraColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ManaAuraPainter extends CustomPainter {
  const _ManaAuraPainter({
    required this.progress,
    required this.color,
    required this.intensity,
  });

  final double progress;
  final Color color;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final count = (10 * intensity).round().clamp(4, 14);
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < count; i++) {
      final seed = i * 1.618;
      final t = (progress + (i / count)) % 1.0;
      final x = size.width * (0.1 + 0.8 * ((sin(seed * 4.3 + t * 3.0) + 1) / 2));
      final y = size.height * (1.0 - t);
      final alpha = (sin(t * pi) * 0.75).clamp(0.0, 0.8);
      final radius = 1.4 + (i % 3) * 0.9;

      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_ManaAuraPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
