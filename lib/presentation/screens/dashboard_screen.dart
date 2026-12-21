// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/arise_theme.dart';
import '../../core/utils/time_formatter.dart';
import '../../data/ai/ai_provider_client.dart';
import '../../domain/models/ai_extraction.dart';
import '../../domain/models/media_lesson.dart';
import '../state/app_controller.dart';
import '../widgets/living_hero_card.dart';
import 'shadowing_studio_screen.dart';
import 'youtube_browser_screen.dart';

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
        final lessons = controller.lessons;
        final dueCount = controller.dueCards.length;
        final hasAnyAiKey =
            controller.configuredProviders.values.any((v) => v == true);

        return RefreshIndicator(
          onRefresh: controller.refreshAll,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              LivingHeroCard(stats: stats),
              const SizedBox(height: 12),
              if (!hasAnyAiKey) ...[
                _QuickApiSetupBanner(
                  onOpenSetup: () => _showQuickApiDialog(context),
                ),
                const SizedBox(height: 12),
              ],
              _buildDailyQuestCard(context, stats, dueCount),
              const SizedBox(height: 12),
              _buildQuickActionsGrid(context, dueCount),
              const SizedBox(height: 16),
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
                      'No lessons yet. Open YouTube Browser to download audio + subtitles!',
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
              const SizedBox(height: 12),
              _buildStorageCard(controller),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showQuickApiDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _QuickApiVaultDialog(),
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
        padding: const EdgeInsets.all(14),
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
                      fontSize: 12,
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
            const SizedBox(height: 8),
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
            const SizedBox(height: 8),
            Text(
              '$dueCount SRS quests due • ${stats.totalShadowedCues} shadowed cues',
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
            icon: Icons.smart_display,
            title: 'YouTube',
            subtitle: 'Browser + Audio',
            accent: AriseTheme.alertCrimson,
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const YouTubeBrowserScreen(),
                ),
              );
              await AppController.instance.refreshAll();
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ActionTile(
            icon: Icons.style,
            title: 'SRS ($dueCount)',
            subtitle: 'Audio Examples',
            accent: AriseTheme.arcaneViolet,
            onTap: () => onNavigateTab(2),
          ),
        ),
        const SizedBox(width: 8),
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

class _QuickApiSetupBanner extends StatelessWidget {
  const _QuickApiSetupBanner({required this.onOpenSetup});

  final VoidCallback onOpenSetup;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AriseTheme.arcaneViolet.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AriseTheme.arcaneViolet.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          const Icon(Icons.vpn_key_outlined, color: AriseTheme.arcaneViolet),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Connect AI Key (Encrypted On-Device)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
                Text(
                  'Add Gemini, Groq, or OpenRouter key once to unlock Elena & auto-translation.',
                  style: TextStyle(color: AriseTheme.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onOpenSetup,
            child: const Text('Setup'),
          ),
        ],
      ),
    );
  }
}

class _QuickApiVaultDialog extends StatefulWidget {
  const _QuickApiVaultDialog();

  @override
  State<_QuickApiVaultDialog> createState() => _QuickApiVaultDialogState();
}

class _QuickApiVaultDialogState extends State<_QuickApiVaultDialog> {
  final _keyCtrl = TextEditingController();
  AiProviderType _provider = AiProviderType.gemini;
  bool _testing = false;
  String _status = '';

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    final key = _keyCtrl.text.trim();
    if (key.isEmpty) return;
    setState(() {
      _testing = true;
      _status = 'Saving & testing connection...';
    });

    final ctrl = AppController.instance;
    await ctrl.saveApiKey(_provider, key);
    await ctrl.setActiveProvider(_provider);

    try {
      await AiProviderClient.instance.generateText(
        provider: _provider,
        model: ctrl.providerModels[_provider] ?? _provider.defaultModel,
        systemPrompt: 'Reply with OK',
        userPrompt: 'Ping',
        useCache: false,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_provider.displayName} connected & verified!')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _status = 'Saved locally, test failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AriseTheme.bgSurface,
      title: const Text('Quick API Key Vault'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<AiProviderType>(
            initialValue: _provider,
            decoration: const InputDecoration(labelText: 'AI Provider'),
            items: AiProviderType.values
                .map(
                  (p) => DropdownMenuItem(value: p, child: Text(p.displayName)),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _provider = v);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _keyCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Paste API Key (Never leaves device)',
            ),
          ),
          if (_status.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _status,
              style: const TextStyle(fontSize: 11, color: AriseTheme.neonCyan),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _testing ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _testing ? null : _saveAndTest,
          child: Text(_testing ? 'Testing...' : 'Save & Test'),
        ),
      ],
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
