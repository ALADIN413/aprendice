import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  Map<String, double> _skillLevels = {};
  int _totalSessions = 0;
  double _avgScore = 0.0;
  int _streak = 0;
  Map<int, int> _weeklyMinutes = {};
  List<Map<String, dynamic>> _recentActivity = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final deviceService = ref.read(deviceServiceProvider);
      final db = ref.read(databaseServiceProvider);
      final deviceId = await deviceService.getOrCreateDeviceId();
      final profile = await db.getDeviceProfile(deviceId);
      final records = await db.getProgressForDevice(deviceId);

      if (!mounted) return;

      final skillLevels = profile?.skillLevels ?? {};
      final totalSessions = records.length;
      final avgScore = totalSessions > 0
          ? records.map((r) => r.score).reduce((a, b) => a + b) / totalSessions
          : 0.0;

      // Compute streak from consecutive days with activity
      int streak = 0;
      if (records.isNotEmpty) {
        final dates = records
            .map((r) => DateTime(r.recordedAt.year, r.recordedAt.month, r.recordedAt.day))
            .toSet()
          ..toList().sort((a, b) => b.compareTo(a));
        final sortedDates = dates.toList()..sort((a, b) => b.compareTo(a));
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        var checkDate = today;
        for (final date in sortedDates) {
          if (date == checkDate) {
            streak++;
            checkDate = checkDate.subtract(const Duration(days: 1));
          } else if (date == checkDate.subtract(const Duration(days: 1))) {
            checkDate = date;
            streak++;
          } else {
            break;
          }
        }
      }

      // Weekly activity (last 7 days)
      final weeklyMinutes = <int, int>{};
      final now = DateTime.now();
      for (int i = 6; i >= 0; i--) {
        final day = now.subtract(Duration(days: i));
        final dayStart = DateTime(day.year, day.month, day.day);
        final dayEnd = dayStart.add(const Duration(days: 1));
        final dayRecords = records.where((r) =>
            r.recordedAt.isAfter(dayStart) && r.recordedAt.isBefore(dayEnd));
        weeklyMinutes[6 - i] = dayRecords.length * 2; // ~2 min per exercise
      }

      // Recent activity (last 10 records)
      final sortedRecords = records.toList()
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      final recent = sortedRecords.take(10).map((r) => {
        'skill': r.skillType.name,
        'score': r.score,
        'date': r.recordedAt,
      }).toList();

      setState(() {
        _skillLevels = skillLevels;
        _totalSessions = totalSessions;
        _avgScore = avgScore;
        _streak = streak;
        _weeklyMinutes = weeklyMinutes;
        _recentActivity = recent;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Progress'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStreakCard(),
            const SizedBox(height: 20),
            _buildStatsGrid(),
            const SizedBox(height: 20),
            _buildSkillRadar(),
            const SizedBox(height: 20),
            _buildWeeklyChart(),
            const SizedBox(height: 20),
            _buildRecentActivity(),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Text('\ud83d\udd25', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_streak day streak',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _streak > 0 ? 'Keep it going!' : 'Start your learning journey!',
                  style: TextStyle(
                    color: Colors.white.withAlpha(200),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    final accuracy = _totalSessions > 0 ? '${_avgScore.toStringAsFixed(0)}%' : '0%';
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _buildStatTile('Practice Sessions', '$_totalSessions', Icons.timer, AppColors.primary),
        _buildStatTile('Avg Score', accuracy, Icons.trending_up, AppColors.accent),
        _buildStatTile('Skills Tracked', '${_skillLevels.length}', Icons.menu_book, AppColors.secondary),
        _buildStatTile('Streak', '$_streak days', Icons.local_fire_department, AppColors.warning),
      ],
    );
  }

  Widget _buildStatTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillRadar() {
    final skills = ['listening', 'speaking', 'reading', 'writing'];
    final values = skills.map((s) => (_skillLevels[s] ?? 0.0) / 5.0).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Skill Levels',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 220,
              child: RadarChart(
                RadarChartData(
                  radarTouchData: RadarTouchData(enabled: false),
                  gridBorderData: BorderSide(color: Colors.grey.shade300),
                  tickBorderData: BorderSide(color: Colors.grey.shade300),
                  radarBorderData: const BorderSide(color: Colors.transparent),
                  titlePositionPercentageOffset: 0.1,
                  titleTextStyle: const TextStyle(
                    color: AppColors.textPrimaryLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  tickCount: 5,
                  dataSets: [
                    RadarDataSet(
                      fillColor: AppColors.primary.withAlpha(30),
                      borderColor: AppColors.primary,
                      borderWidth: 2,
                      entryRadius: 4,
                      dataEntries: values
                          .map((v) => RadarEntry(value: v.clamp(0.0, 1.0)))
                          .toList(),
                    ),
                  ],
                  radarBackgroundColor: Colors.transparent,
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Activity',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 150,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 60,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                          return Text(
                            days[value.toInt()],
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondaryLight,
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(7, (index) {
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: (_weeklyMinutes[index] ?? 0).toDouble(),
                          color: AppColors.primary.withAlpha(80),
                          width: 16,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent Activity',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            if (_recentActivity.isEmpty)
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.history,
                      size: 48,
                      color: AppColors.textSecondaryLight.withAlpha(100),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No activity yet',
                      style: TextStyle(
                        color: AppColors.textSecondaryLight,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Complete lessons to see your history',
                      style: TextStyle(
                        color: AppColors.textSecondaryLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._recentActivity.map((activity) {
                final skill = activity['skill'] as String;
                final score = activity['score'] as int;
                final date = activity['date'] as DateTime;
                final skillIcon = _getSkillIcon(skill);
                final skillColor = _getSkillColor(skill);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: skillColor.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(skillIcon, color: skillColor, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${skill[0].toUpperCase()}${skill.substring(1)} Practice',
                              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                            ),
                            Text(
                              _formatDate(date),
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '$score%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: score >= 70 ? AppColors.success : AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  IconData _getSkillIcon(String skill) {
    switch (skill) {
      case 'listening': return Icons.hearing;
      case 'speaking': return Icons.record_voice_over;
      case 'reading': return Icons.menu_book;
      case 'writing': return Icons.edit;
      default: return Icons.school;
    }
  }

  Color _getSkillColor(String skill) {
    switch (skill) {
      case 'listening': return AppColors.primary;
      case 'speaking': return AppColors.secondary;
      case 'reading': return AppColors.accent;
      case 'writing': return AppColors.warning;
      default: return AppColors.primary;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.month}/${date.day}';
  }
}
