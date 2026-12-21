import '../models/player_stats.dart';
import '../models/srs_card.dart';

class SrsReviewOutcome {
  const SrsReviewOutcome({
    required this.updatedCard,
    required this.xpAwarded,
    required this.requeueImmediately,
  });

  final SrsCard updatedCard;
  final int xpAwarded;
  final bool requeueImmediately;
}

class SrsEngine {
  SrsEngine._();

  /// Computes a priority score for sorting due cards.
  /// Higher score = shown earlier in the queue.
  static double computePriority(SrsCard card, int nowMs) {
    final overdueHours =
        ((nowMs - card.nextReviewAtMs) / (1000 * 60 * 60)).clamp(0.0, 720.0);
    final clinicalBonus = card.isClinical ? 1.25 : 1.0;
    return (1.0 + overdueHours * 0.05) *
        card.errorWeight *
        card.frequencyScore *
        clinicalBonus;
  }

  static SrsReviewOutcome reviewCard({
    required SrsCard card,
    required SrsRating rating,
    required int nowMs,
  }) {
    var ease = card.easeFactor;
    var reps = card.repetitions;
    var interval = card.intervalDays;
    var lapses = card.lapses;
    var errorWeight = card.errorWeight;
    var freq = card.frequencyScore;
    var requeue = false;
    var nextReviewMs = nowMs;
    var xp = 0;

    switch (rating) {
      case SrsRating.again:
        reps = 0;
        interval = 0;
        lapses += 1;
        ease = (ease - 0.25).clamp(1.3, 3.0);
        errorWeight = (errorWeight + 0.65).clamp(1.0, 5.0);
        freq = (freq + 0.2).clamp(0.5, 3.0);
        nextReviewMs = nowMs + const Duration(minutes: 1).inMilliseconds;
        requeue = true;
        xp = 5;
      case SrsRating.hard:
        if (reps == 0) {
          interval = 1;
        } else {
          interval = (interval * 1.2).ceil().clamp(1, 365);
        }
        reps += 1;
        ease = (ease - 0.12).clamp(1.3, 3.0);
        errorWeight = (errorWeight + 0.15).clamp(1.0, 5.0);
        nextReviewMs = nowMs + Duration(days: interval).inMilliseconds;
        xp = 12;
      case SrsRating.good:
        if (reps == 0) {
          interval = 1;
        } else if (reps == 1) {
          interval = 6;
        } else {
          interval = (interval * ease).round().clamp(1, 365);
        }
        reps += 1;
        errorWeight = (errorWeight * 0.85).clamp(1.0, 5.0);
        nextReviewMs = nowMs + Duration(days: interval).inMilliseconds;
        xp = 20;
      case SrsRating.easy:
        if (reps == 0) {
          interval = 4;
        } else if (reps == 1) {
          interval = 10;
        } else {
          interval = (interval * ease * 1.35).round().clamp(2, 730);
        }
        reps += 1;
        ease = (ease + 0.12).clamp(1.3, 3.2);
        errorWeight = (errorWeight * 0.7).clamp(1.0, 5.0);
        nextReviewMs = nowMs + Duration(days: interval).inMilliseconds;
        xp = 28;
    }

    if (card.isClinical) {
      xp += 5;
    }

    return SrsReviewOutcome(
      updatedCard: card.copyWith(
        easeFactor: ease,
        intervalDays: interval,
        repetitions: reps,
        lapses: lapses,
        errorWeight: errorWeight,
        frequencyScore: freq,
        nextReviewAtMs: nextReviewMs,
        lastReviewedAtMs: nowMs,
      ),
      xpAwarded: xp,
      requeueImmediately: requeue,
    );
  }

  static PlayerStats applyXp({
    required PlayerStats current,
    required int xpDelta,
    required DateTime now,
    bool incrementShadowed = false,
    bool incrementReviewed = false,
  }) {
    final todayIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    var newStreak = current.streakDays;
    var newDailyXp = current.dailyXp;

    if (current.lastActiveDateIso.isEmpty) {
      newStreak = 1;
      newDailyXp = xpDelta;
    } else if (current.lastActiveDateIso == todayIso) {
      newDailyXp += xpDelta;
      if (newStreak == 0) newStreak = 1;
    } else {
      final prev = DateTime.tryParse(current.lastActiveDateIso);
      final todayDate = DateTime(now.year, now.month, now.day);
      if (prev != null && todayDate.difference(prev).inDays == 1) {
        newStreak += 1;
      } else {
        newStreak = 1;
      }
      newDailyXp = xpDelta;
    }

    return current.copyWith(
      xp: current.xp + xpDelta,
      streakDays: newStreak,
      dailyXp: newDailyXp,
      lastActiveDateIso: todayIso,
      totalShadowedCues:
          current.totalShadowedCues + (incrementShadowed ? 1 : 0),
      totalReviews: current.totalReviews + (incrementReviewed ? 1 : 0),
    );
  }
}
