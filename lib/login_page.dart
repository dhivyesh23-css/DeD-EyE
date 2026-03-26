import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final AuthService _auth = AuthService();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _githubController = TextEditingController();
  final TextEditingController _leetcodeController = TextEditingController();

  bool _isLogin = true; // Toggle between Login and Sign Up

  Future<void> _saveUsernamesLocally() async {
    final prefs = await SharedPreferences.getInstance();
    if (_githubController.text.isNotEmpty) {
      await prefs.setString('github_user', _githubController.text.trim());
    }
    if (_leetcodeController.text.isNotEmpty) {
      await prefs.setString('leetcode_user', _leetcodeController.text.trim());
    }
  }

  void _authenticate() async {
    await _saveUsernamesLocally();

    if (_isLogin) {
      await _auth.login(_emailController.text, _passwordController.text);
    } else {
      await _auth.register(_emailController.text, _passwordController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Glows
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFD83262).withOpacity(0.15),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD83262).withOpacity(0.2),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.cyanAccent.withOpacity(0.1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withOpacity(0.15),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    constraints: const BoxConstraints(maxWidth: 450),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.hexagon_outlined,
                          size: 60,
                          color: Color(0xFFD83262),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "DED-EYE",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isLogin ? "SYSTEM LOGIN" : "INITIALIZE NEW SQUAD",
                          style: const TextStyle(
                            color: Colors.cyanAccent,
                            fontSize: 12,
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 40),

                        _buildTextField(
                          _emailController,
                          "Email",
                          Icons.email_outlined,
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          _passwordController,
                          "Password",
                          Icons.lock_outline,
                          isObscure: true,
                        ),

                        // Show extra fields only on Sign Up to reduce friction, or show always if you prefer
                        if (!_isLogin) ...[
                          const SizedBox(height: 16),
                          _buildTextField(
                            _githubController,
                            "GitHub Username",
                            Icons.code,
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            _leetcodeController,
                            "LeetCode Username",
                            Icons.terminal,
                          ),
                        ],

                        const SizedBox(height: 32),

                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 55),
                            backgroundColor: const Color(0xFFD83262),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _authenticate,
                          child: Text(
                            _isLogin ? "LOGIN" : "SIGN UP",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        TextButton(
                          onPressed: () => setState(() => _isLogin = !_isLogin),
                          child: Text(
                            _isLogin
                                ? "Need an account? Sign Up"
                                : "Already in a squad? Login",
                            style: const TextStyle(
                              color: Colors.white60,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Divider(color: Colors.white10),
                        ),

                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.g_mobiledata,
                            size: 28,
                            color: Colors.white,
                          ),
                          label: const Text(
                            "SIGN IN WITH GOOGLE",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () async {
                            await _auth.signInWithGoogle();
                          },
                        ),
                        const SizedBox(height: 16),

                        TextButton.icon(
                          icon: const Icon(
                            Icons.sensor_door_outlined,
                            color: Colors.cyanAccent,
                            size: 18,
                          ),
                          label: const Text(
                            "GUEST MODE",
                            style: TextStyle(
                              color: Colors.cyanAccent,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const NavigationHub(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isObscure = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isObscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Colors.white38,
          fontSize: 12,
          letterSpacing: 1,
        ),
        prefixIcon: Icon(icon, color: Colors.white54, size: 20),
        filled: true,
        fillColor: Colors.black.withOpacity(0.2),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.cyanAccent),
        ),
      ),
    );
  }
}
