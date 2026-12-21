// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/arise_theme.dart';
import '../../core/utils/time_formatter.dart';
import '../../domain/models/media_lesson.dart';
import '../state/app_controller.dart';
import 'shadowing_studio_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateTab,
  });

  final void Function(int tabIndex) onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final controller = AppController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final stats = controller.stats;
        final rankColor = AriseTheme.rankColor(stats.rank);
        final lessons = controller.lessons;
        final dueCount = controller.dueCards.length;

        return RefreshIndicator(
          onRefresh: controller.refreshAll,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildHunterStatusCard(context, stats, rankColor),
              const SizedBox(height: 14),
              _buildDailyQuestCard(context, stats, dueCount),
              const SizedBox(height: 14),
              _buildQuickActionsGrid(context, dueCount),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'ACTIVE DUNGEONS • LESSONS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: AriseTheme.textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateTab(1),
                    child: const Text('All Lessons'),
                  ),
                ],
              ),
              if (lessons.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No lessons yet. Import a video/SRT in Shadowing or paste pipe-delimited sentences in Vault.',
                      style: TextStyle(color: AriseTheme.textSecondary),
                    ),
                  ),
                )
              else
                ...lessons.take(4).map(
                      (lesson) => _LessonQuickCard(
                        lesson: lesson,
                        onOpen: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ShadowingStudioScreen(lesson: lesson),
                            ),
                          );
                          await controller.refreshAll();
                        },
                      ),
                    ),
              const SizedBox(height: 14),
              _buildStorageCard(controller),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHunterStatusCard(
    BuildContext context,
    dynamic stats,
    Color rankColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            AriseTheme.bgElevated,
            rankColor.withValues(alpha: 0.14),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: rankColor.withValues(alpha: 0.55), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: rankColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: rankColor),
                ),
                child: Text(
                  stats.rank.toUpperCase(),
                  style: TextStyle(
                    color: rankColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  stats.hunterTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                'LV.${stats.level}',
                style: const TextStyle(
                  color: AriseTheme.neonCyan,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: stats.levelProgress,
              minHeight: 8,
              backgroundColor: AriseTheme.bgVoid,
              valueColor: AlwaysStoppedAnimation<Color>(rankColor),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${stats.xp} / ${stats.nextLevelTargetXp} XP',
                style: const TextStyle(
                  color: AriseTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              Text(
                'Streak: ${stats.streakDays}d • Shadowed: ${stats.totalShadowedCues}',
                style: const TextStyle(
                  color: AriseTheme.neonCyan,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDailyQuestCard(
    BuildContext context,
    dynamic stats,
    int dueCount,
  ) {
    final completed = stats.dailyXp >= stats.dailyGoalXp;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  completed ? Icons.verified : Icons.bolt,
                  color: completed
                      ? AriseTheme.clinicalEmerald
                      : AriseTheme.neonCyan,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'DAILY QUEST: FSP & B2 ACQUISITION',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                Text(
                  '${stats.dailyXp}/${stats.dailyGoalXp} XP',
                  style: TextStyle(
                    color: completed
                        ? AriseTheme.clinicalEmerald
                        : AriseTheme.neonCyan,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: stats.dailyQuestProgress,
                minHeight: 7,
                backgroundColor: AriseTheme.bgVoid,
                valueColor: AlwaysStoppedAnimation<Color>(
                  completed ? AriseTheme.clinicalEmerald : AriseTheme.neonCyan,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$dueCount SRS reviews due • ${stats.totalReviews} total verified reviews',
              style: const TextStyle(
                color: AriseTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context, int dueCount) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: Icons.record_voice_over,
            title: 'Shadowing',
            subtitle: 'Video + Synced SRT',
            accent: AriseTheme.neonCyan,
            onTap: () => onNavigateTab(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionTile(
            icon: Icons.style,
            title: 'SRS ($dueCount)',
            subtitle: 'Error-weighted',
            accent: AriseTheme.arcaneViolet,
            onTap: () => onNavigateTab(2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionTile(
            icon: Icons.psychology,
            title: 'Elena AI',
            subtitle: 'FSP & Goethe B2',
            accent: AriseTheme.clinicalEmerald,
            onTap: () => onNavigateTab(3),
          ),
        ),
      ],
    );
  }

  Widget _buildStorageCard(AppController controller) {
    final quota = controller.quotaStatus;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.sd_storage_outlined, color: AriseTheme.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Offline Media Vault: ${TimeFormatter.formatBytes(quota.usedBytes)} / ${TimeFormatter.formatBytes(quota.quotaBytes)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: quota.usageRatio,
                      minHeight: 5,
                      backgroundColor: AriseTheme.bgVoid,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AriseTheme.bgSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: 22),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                color: AriseTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonQuickCard extends StatelessWidget {
  const _LessonQuickCard({
    required this.lesson,
    required this.onOpen,
  });

  final MediaLesson lesson;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onOpen,
        leading: CircleAvatar(
          backgroundColor: AriseTheme.neonCyan.withValues(alpha: 0.14),
          child: Icon(
            lesson.sourceType == MediaSourceType.video
                ? Icons.ondemand_video
                : lesson.sourceType == MediaSourceType.audio
                    ? Icons.headphones
                    : Icons.subtitles,
            color: AriseTheme.neonCyan,
          ),
        ),
        title: Text(
          lesson.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${lesson.cefrLevel} • ${lesson.domainTag} • ${lesson.cueCount} cues',
          style: const TextStyle(color: AriseTheme.textSecondary, fontSize: 12),
        ),
        trailing: const Icon(Icons.play_arrow_rounded, color: AriseTheme.neonCyan),
      ),
    );
  }
}
