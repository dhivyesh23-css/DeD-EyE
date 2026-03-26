import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  LeagueGroup? selectedGroup;
  List<LeagueGroup> _currentGroups = [];

  int get selectedRank {
    if (selectedGroup == null || _currentGroups.isEmpty) return 1;
    return _currentGroups.indexOf(selectedGroup!) + 1;
  }

  double get progressToNextRank {
    final rank = selectedRank;
    if (rank <= 1) return 1.0;

    final current = selectedGroup!.score;
    final above = _currentGroups[rank - 2].score;

    final gap = above - current;
    if (gap <= 0) return 1.0;

    final visual = 1 - (gap / 1200);
    return visual.clamp(0.08, 0.95);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('groups').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  "ERROR LOADING TELEMETRY",
                  style: TextStyle(
                    color: Color(0xFFD83262),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFFD83262)),
              );
            }

            final String currentUserId =
                FirebaseAuth.instance.currentUser?.uid ?? "";

            // 1. Map Firestore documents to LeagueGroup objects
            List<LeagueGroup> fetchedGroups = snapshot.data!.docs.map((doc) {
              return LeagueGroup.fromFirestore(doc, currentUserId);
            }).toList();

            // 2. Sort groups by score descending (Leaderboard logic)
            fetchedGroups.sort((a, b) => b.score.compareTo(a.score));
            _currentGroups = fetchedGroups;

            if (_currentGroups.isEmpty) {
              return const Center(
                child: Text(
                  "NO SQUADS FOUND",
                  style: TextStyle(
                    color: Colors.white54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }

            // 3. Maintain the selected group state
            if (selectedGroup != null) {
              try {
                // Keep the currently selected group active if data updates
                selectedGroup = _currentGroups.firstWhere(
                  (g) => g.name == selectedGroup!.name,
                );
              } catch (_) {
                // Fallback if the group was deleted
                selectedGroup = _currentGroups.firstWhere(
                  (g) => g.isUserGroup,
                  orElse: () => _currentGroups.first,
                );
              }
            } else {
              // Initial load: Select the user's group, or the #1 group if they don't have one
              selectedGroup = _currentGroups.firstWhere(
                (g) => g.isUserGroup,
                orElse: () => _currentGroups.first,
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 900;

                return Padding(
                  padding: EdgeInsets.all(isMobile ? 10 : 24),
                  child: isMobile
                      ? ScrollConfiguration(
                          behavior: const NoGlowScrollBehavior(),
                          child: Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: _buildMobileTopPanel(
                                  selectedGroup!,
                                  selectedRank,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: _buildLeagueTerminal(
                                  _currentGroups,
                                  isMobile: true,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: _buildLeftTelemetryDesktop(
                                selectedGroup!,
                                selectedRank,
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 6,
                              child: _buildLeagueTerminal(
                                _currentGroups,
                                isMobile: false,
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
    );
  }

  Widget _buildMobileTopPanel(LeagueGroup activeGroup, int activeRank) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.025),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "LEAGUE TELEMETRY",
            style: TextStyle(
              color: Color(0xFFD83262),
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.5,
            ),
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _buildSelectedTeamProfile(
              key: ValueKey(activeGroup.name),
              group: activeGroup,
              rank: activeRank,
              compact: true,
            ),
          ),
          const SizedBox(height: 10),
          _buildProgressPanel(activeGroup, activeRank, compact: true),
        ],
      ),
    );
  }

  Widget _buildLeftTelemetryDesktop(LeagueGroup activeGroup, int activeRank) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "LEAGUE TELEMETRY",
            style: TextStyle(
              color: Color(0xFFD83262),
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _buildMiniStatCard(
                  "DAILY",
                  _formatNumber(activeGroup.dailyScore),
                  Colors.cyanAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMiniStatCard(
                  "RANK",
                  "#$activeRank",
                  Colors.amberAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildMiniStatCard(
            "CURRENT TEAM SCORE",
            _formatNumber(activeGroup.currentTeamScore),
            const Color(0xFFD83262),
            fullWidth: true,
          ),
          const SizedBox(height: 22),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _buildSelectedTeamProfile(
              key: ValueKey(activeGroup.name),
              group: activeGroup,
              rank: activeRank,
            ),
          ),
          const SizedBox(height: 22),
          _buildProgressPanel(activeGroup, activeRank),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard(
    String label,
    String value,
    Color accent, {
    bool fullWidth = false,
    bool compact = false,
  }) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 10 : 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(compact ? 12 : 14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.06),
            blurRadius: compact ? 10 : 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white54,
              fontSize: compact ? 8 : 10,
              fontWeight: FontWeight.w800,
              letterSpacing: compact ? 1.3 : 1.8,
            ),
          ),
          SizedBox(height: compact ? 6 : 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: compact ? 14 : 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedTeamProfile({
    required Key key,
    required LeagueGroup group,
    required int rank,
    bool compact = false,
  }) {
    if (compact) {
      return Container(
        key: key,
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: group.isUserGroup
                ? Colors.cyanAccent.withOpacity(0.35)
                : const Color(0xFFD83262).withOpacity(0.35),
            width: 1.0,
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFD83262).withOpacity(0.08),
              Colors.white.withOpacity(0.02),
              Colors.cyanAccent.withOpacity(0.04),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: group.isUserGroup
                  ? Colors.cyanAccent.withOpacity(0.08)
                  : const Color(0xFFD83262).withOpacity(0.08),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: group.isUserGroup
                      ? Colors.cyanAccent.withOpacity(0.7)
                      : const Color(0xFFD83262).withOpacity(0.6),
                  width: 1.1,
                ),
                gradient: RadialGradient(
                  colors: [
                    group.isUserGroup
                        ? Colors.cyanAccent.withOpacity(0.18)
                        : const Color(0xFFD83262).withOpacity(0.18),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Icon(
                group.isUserGroup
                    ? Icons.shield_rounded
                    : Icons.hexagon_rounded,
                color: group.isUserGroup
                    ? Colors.cyanAccent
                    : const Color(0xFFD83262),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.isUserGroup ? "YOUR SQUAD" : "RIVAL PROFILE",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: group.isUserGroup
                                ? Colors.cyanAccent
                                : Colors.white60,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),
                        child: Text(
                          "${group.score} PTS",
                          style: const TextStyle(
                            color: Color(0xFFD83262),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          "RANK #$rank",
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            group.teamLeader,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            group.createdDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.greenAccent.withOpacity(0.9),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // DESKTOP VERSION
    return Container(
      key: key,
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 16 : 20),
        border: Border.all(
          color: group.isUserGroup
              ? Colors.cyanAccent.withOpacity(0.35)
              : const Color(0xFFD83262).withOpacity(0.35),
          width: compact ? 1.1 : 1.4,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFD83262).withOpacity(0.08),
            Colors.white.withOpacity(0.02),
            Colors.cyanAccent.withOpacity(0.04),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: group.isUserGroup
                ? Colors.cyanAccent.withOpacity(0.10)
                : const Color(0xFFD83262).withOpacity(0.10),
            blurRadius: compact ? 16 : 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 36 : 46,
                height: compact ? 36 : 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: group.isUserGroup
                        ? Colors.cyanAccent.withOpacity(0.7)
                        : const Color(0xFFD83262).withOpacity(0.6),
                    width: 1.2,
                  ),
                  gradient: RadialGradient(
                    colors: [
                      group.isUserGroup
                          ? Colors.cyanAccent.withOpacity(0.18)
                          : const Color(0xFFD83262).withOpacity(0.18),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Icon(
                  group.isUserGroup
                      ? Icons.shield_rounded
                      : Icons.hexagon_rounded,
                  color: group.isUserGroup
                      ? Colors.cyanAccent
                      : const Color(0xFFD83262),
                  size: compact ? 18 : 22,
                ),
              ),
              SizedBox(width: compact ? 8 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.isUserGroup ? "YOUR SQUAD" : "RIVAL PROFILE",
                      style: TextStyle(
                        color: group.isUserGroup
                            ? Colors.cyanAccent
                            : Colors.white60,
                        fontSize: compact ? 8 : 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: compact ? 1.4 : 2,
                      ),
                    ),
                    SizedBox(height: compact ? 2 : 4),
                    Text(
                      "RANK #$rank",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: compact ? 9 : 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 10,
                  vertical: compact ? 6 : 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(compact ? 10 : 12),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Text(
                  "${group.score} PTS",
                  style: TextStyle(
                    color: const Color(0xFFD83262),
                    fontSize: compact ? 9 : 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 10 : 16),
          Text(
            group.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 15 : 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
              height: 1.1,
            ),
          ),
          SizedBox(height: compact ? 10 : 16),
          _buildInfoPill(
            icon: Icons.person_rounded,
            label: "TEAM LEADER",
            value: group.teamLeader,
            accent: Colors.white,
            compact: compact,
          ),
          SizedBox(height: compact ? 8 : 12),
          _buildInfoPill(
            icon: Icons.calendar_month_rounded,
            label: "CREATED",
            value: group.createdDate,
            accent: Colors.greenAccent,
            compact: compact,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPill({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
    bool compact = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 9 : 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.025),
        borderRadius: BorderRadius.circular(compact ? 12 : 14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent.withOpacity(0.9), size: compact ? 15 : 18),
          SizedBox(width: compact ? 8 : 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: compact ? 7 : 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: compact ? 1.1 : 1.5,
                  ),
                ),
                SizedBox(height: compact ? 3 : 4),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: compact ? 10 : 13,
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

  Widget _buildProgressPanel(
    LeagueGroup group,
    int rank, {
    bool compact = false,
  }) {
    final bool isTopRank = rank == 1;
    final int gapToNext = isTopRank
        ? 0
        : _currentGroups[rank - 2].score - group.score;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(compact ? 14 : 16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "ASCENSION PROGRESS",
            style: TextStyle(
              color: Colors.white54,
              fontSize: compact ? 8 : 10,
              fontWeight: FontWeight.w800,
              letterSpacing: compact ? 1.3 : 1.8,
            ),
          ),
          SizedBox(height: compact ? 8 : 10),
          Text(
            isTopRank
                ? "TOP POSITION SECURED"
                : "${_formatNumber(gapToNext)} PTS TO NEXT RANK",
            style: TextStyle(
              color: isTopRank ? Colors.amberAccent : Colors.cyanAccent,
              fontSize: compact ? 11 : 14,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
            ),
          ),
          SizedBox(height: compact ? 8 : 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: isTopRank ? 1.0 : progressToNextRank,
              minHeight: compact ? 7 : 10,
              backgroundColor: Colors.white.withOpacity(0.06),
              valueColor: AlwaysStoppedAnimation<Color>(
                isTopRank ? Colors.amberAccent : Colors.cyanAccent,
              ),
            ),
          ),
          SizedBox(height: compact ? 8 : 10),
          Text(
            isTopRank
                ? "Maintain dominance across the league grid."
                : "Push higher daily output to overtake the next division.",
            maxLines: compact ? 2 : null,
            overflow: compact ? TextOverflow.ellipsis : TextOverflow.visible,
            style: TextStyle(
              color: Colors.white60,
              fontSize: compact ? 9 : 11,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeagueTerminal(
    List<LeagueGroup> groupsList, {
    required bool isMobile,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isMobile ? 20 : 24),
        border: Border.all(
          color: const Color(0xFFD83262).withOpacity(0.4),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD83262).withOpacity(0.18),
            blurRadius: isMobile ? 24 : 40,
            spreadRadius: isMobile ? 3 : 8,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isMobile ? 18 : 22),
        child: Stack(
          children: [
            Container(color: const Color(0xFF07070A).withOpacity(0.6)),
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.75),
                    ],
                    radius: 0.95,
                    stops: const [0.55, 1.0],
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: CustomPaint(
                painter: ScanlinePainter(),
                child: Container(),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isMobile ? 14 : 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "LEAGUES // RANKING GRID",
                          style: TextStyle(
                            color: const Color(0xFFD83262),
                            fontSize: isMobile ? 13 : 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: isMobile ? 1.5 : 2.5,
                          ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 8 : 12,
                          vertical: isMobile ? 6 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),
                        child: Text(
                          "${groupsList.length} GROUPS",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: isMobile ? 9 : 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isMobile ? 14 : 20),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 10 : 16,
                      vertical: isMobile ? 10 : 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.06)),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: isMobile ? 50 : 60,
                          child: Text(
                            "RANK",
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: isMobile ? 9 : 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.3,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            "GROUP",
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: isMobile ? 9 : 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.3,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: isMobile ? 90 : 120,
                          child: Text(
                            "SCORE",
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: isMobile ? 9 : 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: isMobile ? 10 : 14),
                  Expanded(
                    child: ListView.separated(
                      physics: const ClampingScrollPhysics(),
                      itemCount: groupsList.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final group = groupsList[index];
                        final rank = index + 1;
                        return _buildLeagueRow(rank, group, isMobile: isMobile);
                      },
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

  Widget _buildLeagueRow(
    int rank,
    LeagueGroup group, {
    required bool isMobile,
  }) {
    final bool isTop3 = rank <= 3;
    final bool isSelected = selectedGroup == group;

    Color rankColor;
    switch (rank) {
      case 1:
        rankColor = Colors.amberAccent;
        break;
      case 2:
        rankColor = Colors.cyanAccent;
        break;
      case 3:
        rankColor = const Color(0xFFD83262);
        break;
      default:
        rankColor = Colors.white54;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        setState(() {
          selectedGroup = group;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 10 : 16,
          vertical: isMobile ? 12 : 16,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFD83262).withOpacity(0.14)
              : group.isUserGroup
              ? const Color(0xFFD83262).withOpacity(0.08)
              : Colors.white.withOpacity(0.025),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Colors.cyanAccent.withOpacity(0.9)
                : group.isUserGroup
                ? const Color(0xFFD83262).withOpacity(0.6)
                : Colors.white.withOpacity(0.06),
            width: isSelected ? 2 : (group.isUserGroup ? 1.6 : 1),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.cyanAccent.withOpacity(0.12),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
                ]
              : group.isUserGroup
              ? [
                  BoxShadow(
                    color: const Color(0xFFD83262).withOpacity(0.14),
                    blurRadius: 20,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            SizedBox(
              width: isMobile ? 50 : 60,
              child: Row(
                children: [
                  Text(
                    "#$rank",
                    style: TextStyle(
                      color: rankColor,
                      fontSize: isMobile ? 13 : 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  if (isTop3) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.star_rounded,
                      color: rankColor,
                      size: isMobile ? 12 : 14,
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: Text(
                group.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected
                      ? Colors.cyanAccent
                      : group.isUserGroup
                      ? Colors.white
                      : Colors.white.withOpacity(0.92),
                  fontSize: isMobile ? 12 : 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            SizedBox(
              width: isMobile ? 90 : 120,
              child: Text(
                "${group.score} PTS",
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: isSelected
                      ? Colors.cyanAccent
                      : group.isUserGroup
                      ? const Color(0xFFD83262)
                      : Colors.cyanAccent,
                  fontSize: isMobile ? 12 : 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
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

class ScanlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.12)
      ..strokeWidth = 1.0;

    for (double i = 0; i < size.height; i += 4) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LeagueGroup {
  final String name;
  final int score;
  final int dailyScore;
  final int currentTeamScore;
  final String teamLeader;
  final String createdDate;
  final bool isUserGroup;

  LeagueGroup({
    required this.name,
    required this.score,
    required this.dailyScore,
    required this.currentTeamScore,
    required this.teamLeader,
    required this.createdDate,
    this.isUserGroup = false,
  });

  // Factory method mapping Python script/Firestore layout to Dart UI Object
  factory LeagueGroup.fromFirestore(
    DocumentSnapshot doc,
    String currentUserId,
  ) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final scores = data['group_scores']?['overall'] ?? {};

    // Parse the Python ISO date into your UI string format: "12 Jan 2024"
    String dateStr = data['created_at'] ?? "";
    if (dateStr.isNotEmpty) {
      try {
        final dt = DateTime.parse(dateStr);
        const months = [
          "Jan",
          "Feb",
          "Mar",
          "Apr",
          "May",
          "Jun",
          "Jul",
          "Aug",
          "Sep",
          "Oct",
          "Nov",
          "Dec",
        ];
        dateStr =
            "${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}";
      } catch (_) {
        dateStr = "Unknown Date";
      }
    }

    // Check if the current authenticated user's UID is in the group's members list
    final List<String> members = List<String>.from(data['members'] ?? []);
    final bool isUser =
        currentUserId.isNotEmpty && members.contains(currentUserId);

    return LeagueGroup(
      name: data['name'] ?? "UNKNOWN SQUAD",
      score: scores['long_term'] ?? 0,
      dailyScore: scores['daily'] ?? 0,
      currentTeamScore:
          scores['long_term'] ??
          0, // Using long_term logic for overall standing
      teamLeader:
          data['owner'] ??
          "Captain Unknown", // Or map to a specific owner name if joined
      createdDate: dateStr,
      isUserGroup: isUser,
    );
  }
}

class NoGlowScrollBehavior extends ScrollBehavior {
  const NoGlowScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
