import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../profile/providers/xp_provider.dart';
import '../../providers/progress_provider.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(progressProvider);
    final xpAsync = ref.watch(xpProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF08111C),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF101C2B),
              Color(0xFF08111C),
              Color(0xFF0D1420),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: progressAsync.when(
                  data: (data) => xpAsync.when(
                    data: (xpData) => _buildContent(context, data, xpData),
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => _buildError(e),
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => _buildError(e),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      child: Row(
        children: [
          Material(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => context.go(AppRoutes.home),
              borderRadius: BorderRadius.circular(16),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Progress Arena',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Your reading streak, XP, and milestones',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProgressData data,
    Map<String, int> xpData,
  ) {
    final level = xpData['level'] ?? 1;
    final xp = xpData['xp'] ?? 0;
    final xpGoal = ((level * 100).clamp(1, 1000000)).toInt();
    final xpProgress = (xp / xpGoal).clamp(0.0, 1.0).toDouble();
    final streakDays = data.streak.values.where((active) => active).length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fadeSlide(
            child: _XpHeroCard(
              level: level,
              xp: xp,
              xpGoal: xpGoal,
              xpProgress: xpProgress,
              streakDays: streakDays,
            ),
          ),
          const SizedBox(height: 18),
          _fadeSlide(
            delay: 40,
            child: _statsGrid(data),
          ),
          const SizedBox(height: 24),
          _fadeSlide(
            delay: 90,
            child: _sectionTitle(
              title: 'Momentum',
              subtitle: 'A quick view of how your learning is trending',
            ),
          ),
          const SizedBox(height: 14),
          _fadeScale(
            child: _buildChartCard(data),
          ),
          const SizedBox(height: 24),
          _fadeSlide(
            delay: 120,
            child: _sectionTitle(
              title: 'Achievements',
              subtitle: 'Badges unlocked by consistency and quiz mastery',
            ),
          ),
          const SizedBox(height: 14),
          _fadeScale(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                _AchievementBadge(
                  label: 'First Read',
                  icon: Icons.star_rounded,
                  unlocked: data.pagesRead >= 1,
                  accent: const Color(0xFFFFD166),
                ),
                _AchievementBadge(
                  label: 'Quiz Master',
                  icon: Icons.psychology_alt_rounded,
                  unlocked: data.quizzesDone >= 5,
                  accent: const Color(0xFF7BDFF2),
                ),
                _AchievementBadge(
                  label: 'Bookworm',
                  icon: Icons.menu_book_rounded,
                  unlocked: data.pagesRead >= 50,
                  accent: const Color(0xFF8D99FF),
                ),
                _AchievementBadge(
                  label: 'Perfect Score',
                  icon: Icons.workspace_premium_rounded,
                  unlocked: data.quizzesDone > 0 &&
                      data.correctAnswers == data.quizzesDone,
                  accent: const Color(0xFFFF8FAB),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _fadeSlide(
            delay: 150,
            child: _sectionTitle(
              title: 'Streak',
              subtitle: 'Keep the fire alive with daily reading sessions',
            ),
          ),
          const SizedBox(height: 14),
          _fadeScale(
            child: _buildStreak(data),
          ),
        ],
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Error: $error',
          style: const TextStyle(color: Colors.redAccent),
        ),
      ),
    );
  }

  Widget _sectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _statsGrid(ProgressData data) {
    return Column(
      children: [
        Row(
          children: [
            _StatCard(
              label: 'Pages Read',
              value: '${data.pagesRead}',
              icon: Icons.auto_stories_rounded,
              color: const Color(0xFF61C0FF),
            ),
            const SizedBox(width: 12),
            _StatCard(
              label: 'Quizzes Done',
              value: '${data.quizzesDone}',
              icon: Icons.quiz_rounded,
              color: const Color(0xFFFF7AA2),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatCard(
              label: 'Accuracy',
              value:
                  data.quizzesDone > 0 ? '${data.accuracy.toStringAsFixed(1)}%' : '0%',
              icon: Icons.gps_fixed_rounded,
              color: const Color(0xFF6EE7B7),
            ),
            const SizedBox(width: 12),
            _StatCard(
              label: 'Books Started',
              value: '${data.booksStarted}',
              icon: Icons.library_books_rounded,
              color: const Color(0xFFFFB86B),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChartCard(ProgressData data) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.show_chart_rounded, color: Color(0xFF61C0FF)),
                  SizedBox(width: 10),
                  Text(
                    'Performance Curve',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 220,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: Colors.white.withValues(alpha: 0.08),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          getTitlesWidget: (value, _) {
                            const labels = ['Pages', 'Quizzes', 'Accuracy'];
                            final index = value.toInt();
                            if (index < 0 || index >= labels.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                labels[index],
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => const Color(0xFF182235),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF61C0FF),
                            Color(0xFF8D99FF),
                            Color(0xFFFF7AA2),
                          ],
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFF61C0FF).withValues(alpha: 0.28),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        spots: [
                          FlSpot(0, data.pagesRead.toDouble()),
                          FlSpot(1, data.quizzesDone.toDouble()),
                          FlSpot(2, data.accuracy),
                        ],
                        barWidth: 4,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, barData, index) {
                            return FlDotCirclePainter(
                              radius: 5,
                              color: Colors.white,
                              strokeWidth: 3,
                              strokeColor: const Color(0xFF61C0FF),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreak(ProgressData data) {
    final entries = data.streak.entries.toList().reversed.toList();
    final streakCount = entries.where((entry) => entry.value).length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFF7A18),
            Color(0xFFEF4444),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF7A18).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reading Flame',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$streakCount active days in the last 7 days',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: entries.map<Widget>((e) {
              final active = e.value;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                width: 40,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: active
                      ? Colors.white.withValues(alpha: 0.18)
                      : Colors.black.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: active
                        ? Colors.white.withValues(alpha: 0.28)
                        : Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: active ? Colors.white : Colors.white54,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _getDayLabel(e.key),
                      style: TextStyle(
                        color: active ? Colors.white : Colors.white70,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _XpHeroCard extends StatelessWidget {
  final int level;
  final int xp;
  final int xpGoal;
  final double xpProgress;
  final int streakDays;

  const _XpHeroCard({
    required this.level,
    required this.xp,
    required this.xpGoal,
    required this.xpProgress,
    required this.streakDays,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF162338),
                Color(0xFF101A2A),
                Color(0xFF192B44),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF61C0FF).withValues(alpha: 0.14),
                blurRadius: 26,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF61C0FF),
                          Color(0xFF8D99FF),
                        ],
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$level',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Level Progress',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Read daily, finish quizzes, and keep climbing.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Streak',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$streakDays',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$xp XP earned',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$xpGoal XP to level up',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: xpProgress),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 12,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF61C0FF),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${(xpProgress * 100).round()}% to Level ${level + 1}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 18),
            Text(
              value,
              style: const TextStyle(
                fontSize: 26,
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool unlocked;
  final Color accent;

  const _AchievementBadge({
    required this.label,
    required this.icon,
    required this.unlocked,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: unlocked ? 1 : 0.38,
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: unlocked
              ? accent.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: unlocked
                ? accent.withValues(alpha: 0.36)
                : Colors.white.withValues(alpha: 0.08),
          ),
          boxShadow: unlocked
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: unlocked
                    ? accent.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: unlocked ? accent : Colors.white70),
            ),
            const SizedBox(height: 14),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              unlocked ? 'Unlocked' : 'Keep going',
              style: TextStyle(
                color: unlocked ? accent : Colors.white54,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _getDayLabel(String key) {
  try {
    final date = DateTime.parse(key);
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return days[date.weekday - 1];
  } catch (_) {
    return '';
  }
}

Widget _fadeSlide({required Widget child, int delay = 0}) {
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 420 + delay),
    curve: Curves.easeOutCubic,
    builder: (context, value, _) {
      return Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - value)),
          child: child,
        ),
      );
    },
  );
}

Widget _fadeScale({required Widget child}) {
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.94, end: 1),
    duration: const Duration(milliseconds: 360),
    curve: Curves.easeOutBack,
    builder: (context, value, _) {
      return Transform.scale(
        scale: value,
        child: Opacity(
          opacity: value.clamp(0.0, 1.0).toDouble(),
          child: child,
        ),
      );
    },
  );
}
