import 'dart:ui';
import 'dart:math' as math;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'game_screen.dart';
import 'dashboard_page.dart';
import 'payment_page.dart';
import 'firebase_options.dart';
import 'login_page.dart';
import 'sleep_service.dart'; // Ensure this file exists in your lib folder
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const HackathonApp());
}

class HackathonApp extends StatelessWidget {
  const HackathonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF07070A),
        primaryColor: const Color(0xFFD83262),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().user,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF07070A),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFD83262)),
            ),
          );
        }
        if (snapshot.hasData) {
          return const NavigationHub();
        } else {
          return const LoginPage();
        }
      },
    );
  }
}

class NavigationHub extends StatefulWidget {
  const NavigationHub({super.key});

  @override
  State<NavigationHub> createState() => _NavigationHubState();
}

class _NavigationHubState extends State<NavigationHub> {
  int _selectedIndex = 0;
  final SleepTrackerService _sleepService = SleepTrackerService();

  @override
  void initState() {
    super.initState();
    _sleepService.initScreenTracking();
    _checkInitialAlarm();
  }

  Future<void> _checkInitialAlarm() async {
    final alarm = await _sleepService.getNextAlarm();
    if (alarm != null) {
      debugPrint("System Alarm Detected: $alarm");
    }
  }

  final List<Widget> _pages = [
    const _HomeProtocolTab(),
    const DashboardPage(),
    const PaymentPage(),
    const GameScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFF07070A),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF07070A).withOpacity(0.8),
                    Colors.transparent,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.hexagon_outlined,
              color: Color(0xFFD83262),
              size: 24,
            ),
            const SizedBox(width: 12),
            const Text(
              "DeD-EyE",
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
                color: Colors.white,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(
                Icons.power_settings_new,
                color: Colors.redAccent,
              ),
              onPressed: () async {
                await AuthService().logout();
              },
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Positioned(
            top: -150,
            left: -150,
            child: Container(
              width: 450,
              height: 450,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFD83262).withOpacity(0.08),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD83262).withOpacity(0.15),
                    blurRadius: 150,
                    spreadRadius: 80,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            right: -80,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.cyanAccent.withOpacity(0.05),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withOpacity(0.08),
                    blurRadius: 120,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),
          _pages[_selectedIndex],
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
          ),
        ),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: BottomNavigationBar(
              backgroundColor: const Color(0xFF07070A).withOpacity(0.6),
              elevation: 0,
              currentIndex: _selectedIndex,
              onTap: _onItemTapped,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: const Color(0xFFD83262),
              unselectedItemColor: Colors.white38,
              showSelectedLabels: true,
              showUnselectedLabels: true,
              selectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                fontSize: 10,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
                fontSize: 9,
              ),
              items: const [
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Icon(Icons.settings),
                  ),
                  label: "HUB",
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Icon(Icons.analytics_outlined),
                  ),
                  label: "DATA",
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  label: "GATEWAY",
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Icon(Icons.view_in_ar_outlined),
                  ),
                  label: "SIM",
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
}

class _HomeProtocolTab extends StatefulWidget {
  const _HomeProtocolTab();

  @override
  State<_HomeProtocolTab> createState() => _HomeProtocolTabState();
}

class _HomeProtocolTabState extends State<_HomeProtocolTab> {
  int _selectedCategoryIndex = 0;

  final List<String> _categories = ["DAILY TASKS", "GROUP INFO", "SETTINGS"];

  // --- MOCK DATA FOR GROUP INFO ---
  final List<Map<String, dynamic>> _mockMembers = [
    {
      "name": "DHIVYESH",
      "role": "LEAD TECHNICIAN",
      "overall": 88,
      "code": 92,
      "fitness": 75,
      "sleep": 84,
      "tasks": [
        {"task": "Solve LeetCode Hard", "done": true},
        {"task": "Commit Engine Updates", "done": true},
        {"task": "10k Steps Check-in", "done": false},
      ],
    },
    {
      "name": "ALEX_0X",
      "role": "SYSTEM SCOUT",
      "overall": 72,
      "code": 65,
      "fitness": 96,
      "sleep": 60,
      "tasks": [
        {"task": "Morning Gym Session", "done": true},
        {"task": "Review PRs", "done": false},
        {"task": "Device Off by 1AM", "done": false},
      ],
    },
    {
      "name": "SARAH_SYS",
      "role": "NAVIGATOR",
      "overall": 94,
      "code": 90,
      "fitness": 88,
      "sleep": 98,
      "tasks": [
        {"task": "8 Hrs Sleep Logged", "done": true},
        {"task": "Deploy Firebase Rules", "done": true},
        {"task": "Yoga / Stretch", "done": true},
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          bool isMobile = constraints.maxWidth < 600;
          if (isMobile) {
            return Column(
              children: [
                SizedBox(
                  height: 60,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final isSelected = _selectedCategoryIndex == index;
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedCategoryIndex = index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: isSelected
                                    ? const Color(0xFFD83262)
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                          child: Text(
                            _categories[index],
                            style: TextStyle(
                              color: isSelected
                                  ? const Color(0xFFD83262)
                                  : Colors.white60,
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.w900
                                  : FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ), // Adjusted padding for mobile
                    child: _buildRightPanelContent(),
                  ),
                ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.only(top: 40, left: 40),
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final isSelected = _selectedCategoryIndex == index;
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedCategoryIndex = index),
                        hoverColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        splashColor: Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16.0),
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              color: isSelected
                                  ? const Color(0xFFD83262)
                                  : Colors.white60,
                              fontSize: isSelected ? 12 : 11,
                              fontWeight: isSelected
                                  ? FontWeight.w900
                                  : FontWeight.bold,
                              letterSpacing: 2,
                            ),
                            child: Text(_categories[index]),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: Container(
                  padding: const EdgeInsets.only(top: 40, right: 40, left: 20),
                  child: _buildRightPanelContent(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Text(
            title,
            style: const TextStyle(
              color: Color(0xFFD83262),
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
        ),
        Container(
          height: 1,
          color: const Color(0xFFD83262).withOpacity(0.5),
          margin: const EdgeInsets.only(bottom: 16),
        ),
      ],
    );
  }

  Widget _buildRightPanelContent() {
    if (_selectedCategoryIndex == 0) {
      // DAILY TASKS
      return ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          _buildSectionHeader("FITNESS PROTOCOL"),
          const _InteractiveTodoRow(
            task: "Complete 45 Min Workout",
            isCompleted: true,
          ),
          const _InteractiveTodoRow(
            task: "Hit 10,000 Steps",
            isCompleted: false,
          ),
          const SizedBox(height: 32),
          _buildSectionHeader("CODING SPRINT"),
          const _InteractiveTodoRow(
            task: "Solve LeetCode Daily Challenge",
            isCompleted: false,
          ),
          const _InteractiveTodoRow(
            task: "Review Flutter Codebase",
            isCompleted: true,
          ),
          const SizedBox(height: 32),
          _buildSectionHeader("SLEEP TRACKING"),
          const _InteractiveTodoRow(
            task: "Maintain 8 Hours Deep Sleep",
            isCompleted: false,
          ),
          const _InteractiveTodoRow(
            task: "Device Away 30 Mins Before Bed",
            isCompleted: false,
          ),
        ],
      );
    } else if (_selectedCategoryIndex == 1) {
      // GROUP INFO - NEW LARGE TILES
      return ListView.separated(
        physics: const BouncingScrollPhysics(),
        itemCount: _mockMembers.length,
        separatorBuilder: (context, index) => const SizedBox(height: 24),
        itemBuilder: (context, index) {
          final member = _mockMembers[index];
          return _buildMemberCard(member);
        },
      );
    } else if (_selectedCategoryIndex == 2) {
      // SETTINGS
      return ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          _buildSectionHeader("SYSTEM CONFIGURATION"),
          const _GlassToggleRow(title: "BIOMETRIC ENCRYPTION", isEnabled: true),
          const _GlassToggleRow(title: "AUTO-SYNC TELEMETRY", isEnabled: true),
          const _GlassToggleRow(title: "SLEEP CYCLE TRACKING", isEnabled: true),
          const _GlassToggleRow(title: "EXTERNAL API ACCESS", isEnabled: false),
        ],
      );
    }
    return Center(
      child: Text(
        "NO DATA AVAILABLE",
        style: TextStyle(
          color: Colors.white.withOpacity(0.2),
          fontSize: 24,
          fontWeight: FontWeight.w900,
          letterSpacing: 4,
        ),
      ),
    );
  }

  Widget _buildMemberCard(Map<String, dynamic> member) {
    return Container(
      padding: const EdgeInsets.all(
        16,
      ), // Reduced from 24 to fix pixel overflow
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            spreadRadius: -5,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER ROW: Avatar, Name, Role + Group Score
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.cyanAccent.withOpacity(0.6),
                    width: 2,
                  ),
                  gradient: RadialGradient(
                    colors: [
                      Colors.cyanAccent.withOpacity(0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: const Icon(Icons.person, color: Colors.cyanAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member["name"],
                      style: const TextStyle(
                        fontSize:
                            16, // Slightly reduced to fit small screens better
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      member["role"],
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFD83262).withOpacity(0.9),
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              // Group Score Indicator Top Right
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD83262).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFD83262).withOpacity(0.5),
                  ),
                ),
                child: Column(
                  children: const [
                    Text(
                      "GROUP PTS",
                      style: TextStyle(
                        fontSize: 8,
                        color: Colors.white70,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "28,940",
                      style: TextStyle(
                        fontSize: 12, // Slightly reduced
                        color: Color(0xFFD83262),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 20),

          // BODY ROW: Tasks (Left) + Circular Scores (Right)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day to Day Tasks
              Expanded(
                flex:
                    6, // Increased flex to give text more horizontal breathing room
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "DAILY DIRECTIVES",
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white54,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...member["tasks"].map<Widget>((task) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment
                              .start, // Align to top for longer texts
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2.0),
                              child: Icon(
                                task["done"]
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: task["done"]
                                    ? Colors.cyanAccent
                                    : Colors.white24,
                                size: 14,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                task["task"],
                                style: TextStyle(
                                  color: task["done"]
                                      ? Colors.white70
                                      : Colors.white,
                                  fontSize: 11,
                                  height: 1.3,
                                  fontWeight: task["done"]
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                                  decoration: task["done"]
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
              const SizedBox(width: 12), // Reduced spacing to prevent squeeze
              // Telemetry Rings (Scores)
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    // Main Overall Score
                    SizedBox(
                      height: 80, // Scaled down slightly to fit narrow boxes
                      width: 80,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(80, 80),
                            painter: _RingPainter(
                              percentage: member["overall"] / 100,
                              color: Colors.cyanAccent,
                              strokeWidth:
                                  6, // Slightly thinner for smaller size
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "${member["overall"]}%",
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const Text(
                                "OVERALL",
                                style: TextStyle(
                                  fontSize: 7,
                                  color: Colors.cyanAccent,
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Mini Scores: Code, Fitness, Sleep
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildMiniRing(
                          "CODE",
                          member["code"],
                          const Color(0xFFD83262),
                        ),
                        _buildMiniRing(
                          "FIT",
                          member["fitness"],
                          Colors.amberAccent,
                        ),
                        _buildMiniRing(
                          "SLEEP",
                          member["sleep"],
                          Colors.deepPurpleAccent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniRing(String label, int score, Color color) {
    return Column(
      children: [
        SizedBox(
          height: 35, // Slightly reduced to ensure it fits in a 3-column row
          width: 35,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(35, 35),
                painter: _RingPainter(
                  percentage: score / 100,
                  color: color,
                  strokeWidth: 3,
                ),
              ),
              Text(
                "$score",
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 7,
            color: Colors.white54,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

// Custom Painter WITHOUT the glow effect
class _RingPainter extends CustomPainter {
  final double percentage;
  final Color color;
  final double strokeWidth;

  _RingPainter({
    required this.percentage,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background track
    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    // Foreground progress
    final sweepAngle = 2 * math.pi * percentage;
    final progressPaint = Paint()
      ..color = color.withOpacity(0.9)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );

    // Glow paint has been entirely removed here as requested.
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ... Rest of your existing classes below

class _InteractiveTodoRow extends StatefulWidget {
  final String task;
  final bool isCompleted;

  const _InteractiveTodoRow({required this.task, required this.isCompleted});

  @override
  State<_InteractiveTodoRow> createState() => _InteractiveTodoRowState();
}

class _InteractiveTodoRowState extends State<_InteractiveTodoRow> {
  bool _isHovering = false;
  late bool _isDone;

  @override
  void initState() {
    super.initState();
    _isDone = widget.isCompleted;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: () => setState(() => _isDone = !_isDone),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: _isDone
                ? const Color(0xFFD83262).withOpacity(0.2)
                : (_isHovering
                      ? Colors.white.withOpacity(0.08)
                      : Colors.white.withOpacity(0.03)),
            border: Border(
              left: BorderSide(
                color: _isDone
                    ? const Color(0xFFD83262)
                    : (_isHovering ? Colors.white : Colors.transparent),
                width: 4,
              ),
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: _isDone ? const Color(0xFFD83262) : Colors.transparent,
                  border: Border.all(
                    color: _isDone ? const Color(0xFFD83262) : Colors.white38,
                    width: 2,
                  ),
                ),
                child: _isDone
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 20),
              Expanded(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    color: _isDone ? Colors.white54 : Colors.white,
                    fontSize: 12,
                    fontWeight: _isDone ? FontWeight.normal : FontWeight.bold,
                    letterSpacing: 1.2,
                    decoration: _isDone
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: const Color(0xFFD83262),
                    decorationThickness: 2,
                  ),
                  child: Text(widget.task),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassToggleRow extends StatefulWidget {
  final String title;
  final bool isEnabled;

  const _GlassToggleRow({required this.title, required this.isEnabled});

  @override
  State<_GlassToggleRow> createState() => _GlassToggleRowState();
}

class _GlassToggleRowState extends State<_GlassToggleRow> {
  bool _isHovering = false;
  late bool _active;

  @override
  void initState() {
    super.initState();
    _active = widget.isEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: () => setState(() => _active = !_active),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: _isHovering
                ? Colors.white.withOpacity(0.08)
                : Colors.white.withOpacity(0.03),
            border: Border(
              left: BorderSide(
                color: _isHovering ? Colors.cyanAccent : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: TextStyle(
                  color: _isHovering ? Colors.white : Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 44,
                height: 24,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: _active
                      ? Colors.cyanAccent.withOpacity(0.2)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _active ? Colors.cyanAccent : Colors.white30,
                  ),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  alignment: _active
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _active ? Colors.cyanAccent : Colors.white54,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InteractiveGridModule extends StatefulWidget {
  final String title;
  final String status;
  final Color color;

  const _InteractiveGridModule({
    required this.title,
    required this.status,
    required this.color,
  });

  @override
  State<_InteractiveGridModule> createState() => _InteractiveGridModuleState();
}

class _InteractiveGridModuleState extends State<_InteractiveGridModule> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _isHovering
              ? widget.color.withOpacity(0.1)
              : Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isHovering ? widget.color : Colors.white.withOpacity(0.1),
            width: _isHovering ? 2 : 1,
          ),
          boxShadow: _isHovering
              ? [
                  BoxShadow(
                    color: widget.color.withOpacity(0.2),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  Icons.dns_outlined,
                  color: _isHovering ? widget.color : Colors.white54,
                  size: 28,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: widget.color.withOpacity(0.5)),
                  ),
                  child: Text(
                    widget.status,
                    style: TextStyle(
                      color: widget.color,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              widget.title,
              style: TextStyle(
                color: _isHovering ? Colors.white : Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get user => _auth.authStateChanges();

  Future<UserCredential?> register(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      return null;
    }
  }

  Future<UserCredential?> login(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      return null;
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn.instance;
      await googleSignIn.initialize();
      final GoogleSignInAccount? googleUser = await googleSignIn.authenticate();
      if (googleUser == null) return null;
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final clientAuth = await googleUser.authorizationClient.authorizeScopes([
        'email',
        'profile',
      ]);
      final credential = GoogleAuthProvider.credential(
        accessToken: clientAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      return await FirebaseAuth.instance.signInWithCredential(credential);
    } catch (e) {
      return null;
    }
  }

  Future<void> logout() async => await _auth.signOut();
}

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> addDedEndUser(String uid, Map<String, dynamic> data) async {
    await _db.collection('ded_end_users').doc(uid).set(data);
  }

  Stream<QuerySnapshot> get dedEndData {
    return _db.collection('ded_end_data').snapshots();
  }

  Future<void> pushTelemetry(Map<String, dynamic> telemetryData) async {
    await _db.collection('ded_end_telemetry').add(telemetryData);
  }
}
