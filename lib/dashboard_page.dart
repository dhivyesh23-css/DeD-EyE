import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'sleep_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _touchedBarIndex = -1;
  bool _logMinimized = false;
  bool _isLoadingData = true;

  final double _sleepScore = 0.78;
  final double _fitnessScore = 0.64;
  final double _codeScore = 0.91;

  final List<double> _weeklyScores = [72, 81, 76, 88, 92, 85, 90];

  // Dynamic Data Arrays (Last 7 days)
  List<int> _gitWeekly = [0, 0, 0, 0, 0, 0, 0];
  List<int> _leetWeekly = [0, 0, 0, 0, 0, 0, 0];

  // YOU MUST ADD YOUR GITHUB TOKEN HERE FOR THE GRAPHQL API TO WORK
  final String _githubToken = dotenv.env['GITHUB_TOKEN'] ?? '';

  late final List<LeagueGroup> _groups;
  late LeagueGroup _userGroup;

  @override
  void initState() {
    super.initState();

    _groups = [
      LeagueGroup(
        name: "ORION DIVISION",
        score: 4820,
        dailyScore: 1325,
        currentTeamScore: 28940,
        teamLeader: "Commander Vega",
        createdDate: "12 Jan 2024",
        leagueName: "ALTERS PRIME LEAGUE",
      ),
      LeagueGroup(
        name: "NOVA CLUSTER",
        score: 4610,
        dailyScore: 1210,
        currentTeamScore: 27480,
        teamLeader: "Captain Solis",
        createdDate: "03 Feb 2024",
        leagueName: "ALTERS PRIME LEAGUE",
      ),
      LeagueGroup(
        name: "ECLIPSE CORE",
        score: 4395,
        dailyScore: 1180,
        currentTeamScore: 26110,
        teamLeader: "Dr. Nyx",
        createdDate: "27 Mar 2024",
        leagueName: "ALTERS PRIME LEAGUE",
      ),
      LeagueGroup(
        name: "PHOENIX GRID",
        score: 4210,
        dailyScore: 1275,
        currentTeamScore: 24980,
        teamLeader: "Astra Prime",
        createdDate: "09 Apr 2024",
        leagueName: "ALTERS PRIME LEAGUE",
        isUserGroup: true,
      ),
      LeagueGroup(
        name: "QUANTUM VEIL",
        score: 3980,
        dailyScore: 1095,
        currentTeamScore: 23640,
        teamLeader: "Cipher-7",
        createdDate: "21 May 2024",
        leagueName: "ALTERS PRIME LEAGUE",
      ),
      LeagueGroup(
        name: "AETHER NODE",
        score: 3755,
        dailyScore: 990,
        currentTeamScore: 21970,
        teamLeader: "Helix Orion",
        createdDate: "08 Jun 2024",
        leagueName: "ALTERS PRIME LEAGUE",
      ),
    ];

    _userGroup = _groups.firstWhere((g) => g.isUserGroup);
    _fetchExternalData();
  }

  Future<void> _fetchExternalData() async {
    setState(() => _isLoadingData = true);
    final prefs = await SharedPreferences.getInstance();

    // Default to your hardcoded user if preferences are empty during testing
    final gitUser = prefs.getString('github_user') ?? 'DrunkenCloud';
    final leetUser = prefs.getString('leetcode_user') ?? 'DrunkenCloud';

    try {
      await Future.wait([_fetchGitHub(gitUser), _fetchLeetCode(leetUser)]);
    } catch (e) {
      debugPrint("Telemetry Error: $e");
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  Future<void> _fetchGitHub(String username) async {
    const String query = r'''
      query($username: String!) {
        user(login: $username) {
          contributionsCollection {
            contributionCalendar {
              weeks {
                contributionDays {
                  date
                  contributionCount
                }
              }
            }
          }
        }
      }
    ''';

    final response = await http.post(
      Uri.parse('https://api.github.com/graphql'),
      headers: {
        'Authorization': 'Bearer $_githubToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'query': query,
        'variables': {'username': username},
      }),
    );

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      if (jsonData['errors'] != null) return;

      final calendar =
          jsonData['data']['user']['contributionsCollection']['contributionCalendar'];
      final List weeks = calendar['weeks'];
      final List<Map> allDays = [];

      for (final week in weeks) {
        for (final day in week['contributionDays']) {
          allDays.add(day);
        }
      }

      if (allDays.length >= 7) {
        final last7 = allDays.sublist(allDays.length - 7);
        setState(() {
          _gitWeekly = last7
              .map<int>((d) => d['contributionCount'] as int)
              .toList();
        });
      }
    }
  }

  Future<void> _fetchLeetCode(String username) async {
    const query = """
      query userProfileCalendar(\$username: String!) {
        matchedUser(username: \$username) {
          userCalendar { submissionCalendar }
        }
      }
    """;

    final response = await http.post(
      Uri.parse("https://leetcode.com/graphql"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "query": query,
        "variables": {"username": username},
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)["data"]["matchedUser"];
      if (data == null) return;

      final Map<String, dynamic> calendar = jsonDecode(
        data["userCalendar"]["submissionCalendar"],
      );
      final now = DateTime.now();

      List<int> tempLeet = [0, 0, 0, 0, 0, 0, 0];

      for (int i = 0; i < 7; i++) {
        final targetDate = now.subtract(Duration(days: 6 - i));
        final targetTs =
            DateTime.utc(
              targetDate.year,
              targetDate.month,
              targetDate.day,
            ).millisecondsSinceEpoch ~/
            1000;

        if (calendar.containsKey(targetTs.toString())) {
          tempLeet[i] = calendar[targetTs.toString()];
        }
      }

      setState(() {
        _leetWeekly = tempLeet;
      });
    }
  }

  int get _userGroupRank => _groups.indexOf(_userGroup) + 1;

  int get _overallScore =>
      ((_sleepScore + _fitnessScore + _codeScore) / 3 * 100).round();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "ALTERS // IOT SUB-ROUTINE",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Colors.white54,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "SYSTEM INSPECTION",
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 32),
              _buildLiveTelemetryViewer(),
              const SizedBox(height: 32),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth > 1000) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: _buildLeftPanel()),
                        const SizedBox(width: 24),
                        Expanded(flex: 4, child: _buildMiddlePanel()),
                        const SizedBox(width: 24),
                        Expanded(flex: 3, child: _buildRightPanel()),
                      ],
                    );
                  } else if (constraints.maxWidth > 700) {
                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildLeftPanel()),
                            const SizedBox(width: 24),
                            Expanded(child: _buildRightPanel()),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _buildMiddlePanel(),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      _buildLeftPanel(),
                      const SizedBox(height: 24),
                      _buildMiddlePanel(),
                      const SizedBox(height: 24),
                      _buildRightPanel(),
                    ],
                  );
                },
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveTelemetryViewer() {
    return _AltersGlassPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.radar, color: Colors.cyanAccent, size: 20),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  "LOCAL TELEMETRY STREAM",
                  style: TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 2,
                  ),
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.greenAccent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                "LIVE",
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: ValueListenableBuilder<List<Map<String, dynamic>>>(
              valueListenable: SleepTrackerService().telemetryLogs,
              builder: (context, logs, _) {
                if (logs.isEmpty) {
                  return const Center(
                    child: Text(
                      "AWAITING SENSOR DATA...",
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 12,
                        letterSpacing: 2,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    final data = logs[index];
                    final event = data['event'] ?? 'DATA_LOG';
                    final details = data['details'] ?? 'NO_META_SET';
                    final ts = DateTime.parse(data['timestamp']);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          Text(
                            "${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}:${ts.second.toString().padLeft(2, '0')}",
                            style: const TextStyle(
                              color: Colors.white24,
                              fontSize: 10,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            "[$event]",
                            style: const TextStyle(
                              color: Colors.pinkAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              details,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftPanel() {
    final double currentScore =
        ((_sleepScore + _fitnessScore + _codeScore) / 3) * 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AltersGlassPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Tooltip(
                    message: "VIEW PROFILE",
                    textStyle: const TextStyle(
                      color: Colors.pinkAccent,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      border: Border.all(color: Colors.pinkAccent),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: InkWell(
                      onTap: () {},
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.pinkAccent.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.pinkAccent.withOpacity(0.5),
                          ),
                        ),
                        child: const Icon(
                          Icons.person,
                          color: Colors.pinkAccent,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "DHIVYESH",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        "LEAD TECHNICIAN",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.pinkAccent,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Divider(color: Colors.white10),
              const SizedBox(height: 18),
              const Text(
                "PERSONAL METRICS",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white54,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              _miniMeter(
                label: "SLEEP",
                value: _sleepScore,
                color: Colors.cyanAccent,
                icon: Icons.bedtime,
              ),
              const SizedBox(height: 14),
              _miniMeter(
                label: "FITNESS",
                value: _fitnessScore,
                color: Colors.amberAccent,
                icon: Icons.fitness_center,
              ),
              const SizedBox(height: 14),
              _miniMeter(
                label: "CODE COMPLETION",
                value: _codeScore,
                color: Colors.pinkAccent,
                icon: Icons.code,
              ),
              const SizedBox(height: 24),
              const Divider(color: Colors.white10),
              const SizedBox(height: 18),
              const Text(
                "DAILY SCORES",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white54,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _weeklyScores
                    .asMap()
                    .entries
                    .map(
                      (entry) =>
                          _scoreChip("D${entry.key + 1}", entry.value.toInt()),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
              const Text(
                "CURRENT SCORE",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white54,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Colors.white.withOpacity(0.04),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_graph,
                      color: Colors.cyanAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "${currentScore.toStringAsFixed(0)} / 100",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      currentScore >= 85
                          ? "EXCELLENT"
                          : currentScore >= 70
                          ? "STABLE"
                          : "NEEDS TUNING",
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _AltersGlassPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "EVENT LOG",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Tooltip(
                    message: _logMinimized
                        ? "EXPAND LOG"
                        : "MINIMIZE / FILTER LOG",
                    textStyle: const TextStyle(
                      color: Colors.cyanAccent,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      border: Border.all(color: Colors.cyanAccent),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _logMinimized = !_logMinimized;
                        });
                      },
                      borderRadius: BorderRadius.circular(20),
                      hoverColor: Colors.cyanAccent.withOpacity(0.2),
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: Icon(
                          _logMinimized ? Icons.expand_more : Icons.filter_list,
                          color: Colors.cyanAccent,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (!_logMinimized) ...[
                const SizedBox(height: 16),
                _logEntry(
                  "DAY 8",
                  "Code completion exceeded expected threshold.",
                  isPositive: true,
                ),
                _logEntry(
                  "",
                  "Sleep dipped after extended debug session.",
                  isPositive: false,
                ),
                _logEntry(
                  "DAY 7",
                  "Fitness recovery stable after morning routine.",
                  isPositive: true,
                ),
                _logEntry(
                  "",
                  "Weekly performance score trending upward.",
                  isPositive: true,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMiddlePanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AltersGlassPanel(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "PERSONAL BALANCE MATRIX",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white54,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "SLEEP, FITNESS, AND CODE ARE OPERATING IN SYNC.",
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: SizedBox(
                  height: 350,
                  child: RadarChart(
                    RadarChartData(
                      radarBackgroundColor: Colors.transparent,
                      borderData: FlBorderData(show: false),
                      radarBorderData: const BorderSide(
                        color: Colors.white10,
                        width: 1,
                      ),
                      tickCount: 4,
                      ticksTextStyle: const TextStyle(
                        color: Colors.transparent,
                        fontSize: 10,
                      ),
                      tickBorderData: const BorderSide(color: Colors.white10),
                      gridBorderData: const BorderSide(
                        color: Colors.white10,
                        width: 1,
                      ),
                      getTitle: (index, angle) {
                        switch (index) {
                          case 0:
                            return const RadarChartTitle(
                              text: 'SLEEP',
                              angle: 0,
                              positionPercentageOffset: 0.15,
                            );
                          case 1:
                            return const RadarChartTitle(
                              text: 'FITNESS',
                              angle: 0,
                              positionPercentageOffset: 0.15,
                            );
                          case 2:
                            return const RadarChartTitle(
                              text: 'CODE',
                              angle: 0,
                              positionPercentageOffset: 0.15,
                            );
                          case 3:
                            return const RadarChartTitle(
                              text: 'FOCUS',
                              angle: 0,
                              positionPercentageOffset: 0.15,
                            );
                          case 4:
                            return const RadarChartTitle(
                              text: 'RECOVERY',
                              angle: 0,
                              positionPercentageOffset: 0.15,
                            );
                          default:
                            return const RadarChartTitle(text: '');
                        }
                      },
                      titleTextStyle: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        letterSpacing: 2,
                        fontWeight: FontWeight.bold,
                      ),
                      dataSets: [
                        RadarDataSet(
                          fillColor: Colors.cyanAccent.withOpacity(0.15),
                          borderColor: Colors.cyanAccent.withOpacity(0.5),
                          entryRadius: 4,
                          dataEntries: const [
                            RadarEntry(value: 78),
                            RadarEntry(value: 64),
                            RadarEntry(value: 91),
                            RadarEntry(value: 84),
                            RadarEntry(value: 72),
                          ],
                        ),
                        RadarDataSet(
                          fillColor: Colors.pinkAccent.withOpacity(0.1),
                          borderColor: Colors.pinkAccent.withOpacity(0.3),
                          entryRadius: 2,
                          dataEntries: const [
                            RadarEntry(value: 65),
                            RadarEntry(value: 58),
                            RadarEntry(value: 80),
                            RadarEntry(value: 68),
                            RadarEntry(value: 60),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _AltersGlassPanel(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "GROUP DETAILS",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white54,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _userGroup.name,
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 24),
              _groupInfoRow(
                icon: Icons.groups_rounded,
                label: "GROUP NAME",
                value: _userGroup.name,
                accent: Colors.cyanAccent,
              ),
              const SizedBox(height: 12),
              _groupInfoRow(
                icon: Icons.person_rounded,
                label: "LEADER NAME",
                value: _userGroup.teamLeader,
                accent: Colors.pinkAccent,
              ),
              const SizedBox(height: 12),
              _groupInfoRow(
                icon: Icons.calendar_month_rounded,
                label: "DATE CREATED",
                value: _userGroup.createdDate,
                accent: Colors.greenAccent,
              ),
              const SizedBox(height: 12),
              _groupInfoRow(
                icon: Icons.shield_rounded,
                label: "LEAGUE NAME",
                value: _userGroup.leagueName,
                accent: Colors.amberAccent,
              ),
              const SizedBox(height: 18),
              const Divider(color: Colors.white10),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      label: "CURRENT GROUP SCORE",
                      value: _formatNumber(_userGroup.currentTeamScore),
                      accent: Colors.cyanAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      label: "OVERALL SCORE",
                      value: "$_overallScore / 100",
                      accent: Colors.pinkAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _statCard(
                label: "LEAGUE POSITION",
                value: "#$_userGroupRank of ${_groups.length}",
                accent: Colors.amberAccent,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRightPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AltersGlassPanel(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                "PERSONAL PERFORMANCE",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white54,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildCyberMeter(_sleepScore, "SLEEP", Colors.cyanAccent),
                  _buildCyberMeter(_codeScore, "CODE", Colors.pinkAccent),
                ],
              ),
              const SizedBox(height: 32),
              _buildCyberMeter(
                _fitnessScore,
                "FITNESS",
                Colors.amberAccent,
                size: 120,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // --- NEW LIVE EXTERNAL DATA CHART ---
        _AltersGlassPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "LIVE TELEMETRY (LAST 7 DAYS)",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white54,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_isLoadingData)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.cyanAccent,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(width: 10, height: 10, color: Colors.cyanAccent),
                  const SizedBox(width: 6),
                  const Text(
                    "GitHub",
                    style: TextStyle(fontSize: 10, color: Colors.white70),
                  ),
                  const SizedBox(width: 16),
                  Container(width: 10, height: 10, color: Colors.pinkAccent),
                  const SizedBox(width: 6),
                  const Text(
                    "LeetCode",
                    style: TextStyle(fontSize: 10, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    maxY:
                        20, // Adjust this scale if you usually do more than 20 daily commits
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        tooltipBgColor: Colors.black87,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          String label = rodIndex == 0 ? "Commits" : "Subs";
                          return BarTooltipItem(
                            '${rod.toY.round()} $label',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= 7)
                              return const SizedBox.shrink();
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              space: 8,
                              child: Text(
                                "-${6 - index}d",
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    gridData: const FlGridData(show: false),
                    barGroups: List.generate(
                      7,
                      (index) => BarChartGroupData(
                        x: index,
                        barsSpace: 4,
                        barRods: [
                          BarChartRodData(
                            toY: _gitWeekly[index].toDouble(),
                            color: Colors.cyanAccent,
                            width: 8,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          BarChartRodData(
                            toY: _leetWeekly[index].toDouble(),
                            color: Colors.pinkAccent,
                            width: 8,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCyberMeter(
    double percentage,
    String label,
    Color color, {
    double size = 80,
  }) {
    return Column(
      children: [
        Tooltip(
          message: "Analyze $label Core",
          textStyle: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
          decoration: BoxDecoration(
            color: Colors.black87,
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(4),
          ),
          child: InkWell(
            onTap: () {},
            borderRadius: BorderRadius.circular(size / 2),
            child: SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: CyberCircularMeter(
                  percentage: percentage,
                  color: color,
                ),
                child: Center(
                  child: Text(
                    "${(percentage * 100).toInt()}%",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: size * 0.25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  Widget _miniMeter({
    required String label,
    required double value,
    required Color color,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.12),
            border: Border.all(color: color.withOpacity(0.35)),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    "${(value * 100).toInt()}%",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: Colors.white.withOpacity(0.06),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    color.withOpacity(0.85),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _scoreChip(String day, int score) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white.withOpacity(0.04),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "$score",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _logEntry(String day, String log, {required bool isPositive}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Text(
              day,
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 10,
                letterSpacing: 1,
              ),
            ),
          ),
          Icon(
            isPositive ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            color: isPositive ? Colors.white70 : Colors.amber,
            size: 16,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              log,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.025),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent.withOpacity(0.95), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required Color accent,
    bool fullWidth = false,
  }) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.06),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int value) {
    final str = value.toString();
    final buffer = StringBuffer();
    int count = 0;

    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write(',');
      }
    }

    return buffer.toString().split('').reversed.join();
  }
}

class _AltersGlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const _AltersGlassPanel({required this.child, required this.padding});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: -5,
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class CyberCircularMeter extends CustomPainter {
  final double percentage;
  final Color color;

  CyberCircularMeter({required this.percentage, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 6.0;

    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, bgPaint);

    final dashPaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (int i = 0; i < 36; i++) {
      final angle = i * 10 * 3.14159 / 180;
      final startX = center.dx + (radius - 8) * 0.9 * (angle.cos);
      final startY = center.dy + (radius - 8) * 0.9 * (angle.sin);
      final endX = center.dx + radius * 0.9 * (angle.cos);
      final endY = center.dy + radius * 0.9 * (angle.sin);

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), dashPaint);
    }

    final sweepAngle = 2 * 3.14159 * percentage;
    final progressPaint = Paint()
      ..color = color.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2,
      sweepAngle,
      false,
      progressPaint,
    );

    final glowPaint = Paint()
      ..color = color.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth * 2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2,
      sweepAngle,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

extension MathCos on double {
  double get cos => const std().cos(this);
  double get sin => const std().sin(this);
}

class std {
  const std();

  double cos(double x) {
    double res = 1, sign = -1, fact = 1, pow = x * x;
    for (int i = 1; i < 5; i++) {
      fact *= (2 * i) * (2 * i - 1);
      res += sign * pow / fact;
      sign *= -1;
      pow *= x * x;
    }
    return res;
  }

  double sin(double x) {
    double res = x, sign = -1, fact = 1, pow = x * x * x;
    for (int i = 1; i < 5; i++) {
      fact *= (2 * i + 1) * (2 * i);
      res += sign * pow / fact;
      sign *= -1;
      pow *= x * x;
    }
    return res;
  }
}

class LeagueGroup {
  final String name;
  final int score;
  final int dailyScore;
  final int currentTeamScore;
  final String teamLeader;
  final String createdDate;
  final String leagueName;
  final bool isUserGroup;

  LeagueGroup({
    required this.name,
    required this.score,
    required this.dailyScore,
    required this.currentTeamScore,
    required this.teamLeader,
    required this.createdDate,
    required this.leagueName,
    this.isUserGroup = false,
  });
}
