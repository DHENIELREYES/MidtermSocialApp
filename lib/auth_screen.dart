import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_screen.dart';

// ── 20 preset avatar URLs ────────────────────
const List<String> kAvatarOptions = [
  "https://i.pravatar.cc/150?img=1",
  "https://i.pravatar.cc/150?img=2",
  "https://i.pravatar.cc/150?img=3",
  "https://i.pravatar.cc/150?img=4",
  "https://i.pravatar.cc/150?img=11",
  "https://i.pravatar.cc/150?img=12",
  "https://i.pravatar.cc/150?img=13",
  "https://i.pravatar.cc/150?img=14",
  "https://i.pravatar.cc/150?img=15",
  "https://i.pravatar.cc/150?img=16",
  "https://i.pravatar.cc/150?img=17",
  "https://i.pravatar.cc/150?img=18",
  "https://i.pravatar.cc/150?img=33",
  "https://i.pravatar.cc/150?img=34",
  "https://i.pravatar.cc/150?img=35",
  "https://i.pravatar.cc/150?img=36",
  "https://i.pravatar.cc/150?img=47",
  "https://i.pravatar.cc/150?img=48",
  "https://i.pravatar.cc/150?img=49",
  "https://i.pravatar.cc/150?img=50",
];

class AuthScreen extends StatefulWidget {
  final VoidCallback onThemeToggle;
  const AuthScreen({super.key, required this.onThemeToggle});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _loading = false;
  String _errorMsg = '';
  String _selectedAvatar = kAvatarOptions[0];

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();

  // ── FIREBASE SIGN UP ─────────────────────────
  Future<void> _signUp() async {
    if (_usernameCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Please enter your full name.');
      return;
    }
    setState(() { _loading = true; _errorMsg = ''; });
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
      );

      // Save profile to Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(cred.user!.uid)
          .set({
        'uid': cred.user!.uid,
        'username': _usernameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'avatarUrl': _selectedAvatar,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      // AuthWrapper will automatically navigate after auth state changes
    } on FirebaseAuthException catch (e) {
      setState(() => _errorMsg = _friendlyError(e.code));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── FIREBASE SIGN IN ─────────────────────────
  Future<void> _signIn() async {
    setState(() { _loading = true; _errorMsg = ''; });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
      );
      // AuthWrapper handles navigation automatically
    } on FirebaseAuthException catch (e) {
      setState(() => _errorMsg = _friendlyError(e.code));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'email-already-in-use': return 'That email is already registered.';
      case 'invalid-email':        return 'Please enter a valid email address.';
      case 'weak-password':        return 'Password must be at least 6 characters.';
      case 'user-not-found':       return 'No account found with that email.';
      case 'wrong-password':       return 'Incorrect password. Please try again.';
      case 'too-many-requests':    return 'Too many attempts. Please wait and try again.';
      default:                     return 'Something went wrong. Please try again.';
    }
  }

  void _showAvatarPicker(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AvatarPickerSheet(
        selected: _selectedAvatar,
        isDark: isDark,
        onSelect: (url) {
          setState(() => _selectedAvatar = url);
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            children: [
              Image.asset(
                'assets/images/1000316055.png', // The path to your image
                width: 80,                     // Replaces 'size'
                height: 80,
              ),
              const SizedBox(height: 8),
              const SizedBox(height: 8),
              Text(
                _isLogin ? "Log in to PeaceBook" : "Create your account",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 28),

              // ── AVATAR PICKER (signup only) ──────────
              if (!_isLogin) ...[
                GestureDetector(
                  onTap: () => _showAvatarPicker(context, isDark),
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 52,
                        backgroundColor: const Color(0xFF1877F2),
                        child: CircleAvatar(
                          radius: 49,
                          backgroundImage: NetworkImage(_selectedAvatar),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFF1877F2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.edit,
                            color: Colors.white, size: 16),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _showAvatarPicker(context, isDark),
                  child: const Text(
                    "Choose avatar",
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF1877F2),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _buildInput(_usernameCtrl, "Full Name",
                    Icons.person_outline, isDark),
                const SizedBox(height: 15),
              ],

              _buildInput(_emailCtrl, "Email", Icons.email_outlined, isDark),
              const SizedBox(height: 15),
              _buildInput(_passwordCtrl, "Password", Icons.lock_outline,
                  isDark, isPassword: true),
              const SizedBox(height: 10),

              // Error message
              if (_errorMsg.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
                  ),
                  child: Text(
                    _errorMsg,
                    style: const TextStyle(
                        color: Colors.redAccent, fontSize: 13),
                  ),
                ),

              const SizedBox(height: 20),

              // Submit button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading
                      ? null
                      : (_isLogin ? _signIn : _signUp),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1877F2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : Text(
                          _isLogin ? "Log In" : "Sign Up",
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),

              const SizedBox(height: 10),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _isLogin = !_isLogin;
                          _errorMsg = '';
                          _selectedAvatar = kAvatarOptions[0];
                        }),
                child: Text(
                  _isLogin
                      ? "Don't have an account? Create one"
                      : "Already have an account? Log In",
                  style: const TextStyle(color: Color(0xFF1877F2)),
                ),
              ),

              const Divider(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isDark ? "Switch to Light Mode" : "Switch to Dark Mode",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black45,
                        fontSize: 13),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode,
                        color: const Color(0xFF1877F2)),
                    onPressed: widget.onThemeToggle,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput(TextEditingController ctrl, String hint, IconData icon,
      bool isDark, {bool isPassword = false}) {
    return TextField(
      controller: ctrl,
      obscureText: isPassword,
      keyboardType: hint == 'Email'
          ? TextInputType.emailAddress
          : TextInputType.text,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        hintText: hint,
        filled: true,
        fillColor: isDark ? const Color(0xFF3A3B3C) : Colors.grey[100],
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Avatar Picker Bottom Sheet
// ─────────────────────────────────────────────
class _AvatarPickerSheet extends StatefulWidget {
  final String selected;
  final bool isDark;
  final void Function(String url) onSelect;

  const _AvatarPickerSheet({
    required this.selected,
    required this.isDark,
    required this.onSelect,
  });

  @override
  State<_AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<_AvatarPickerSheet> {
  late String _current;

  @override
  void initState() {
    super.initState();
    _current = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = widget.isDark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.4),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 16),
          const Text("Choose Your Avatar",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text("Tap an avatar to preview, then confirm",
              style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white54 : Colors.black45)),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: CircleAvatar(
              key: ValueKey(_current),
              radius: 44,
              backgroundColor: const Color(0xFF1877F2),
              child: CircleAvatar(
                radius: 41,
                backgroundImage: NetworkImage(_current),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: kAvatarOptions.length,
              itemBuilder: (context, i) {
                final url = kAvatarOptions[i];
                final isSelected = url == _current;
                return GestureDetector(
                  onTap: () => setState(() => _current = url),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF1877F2)
                            : (isDark ? Colors.white12 : Colors.grey.shade300),
                        width: isSelected ? 3 : 1.5,
                      ),
                      boxShadow: isSelected
                          ? [BoxShadow(
                              color: const Color(0xFF1877F2).withOpacity(0.35),
                              blurRadius: 8, spreadRadius: 1)]
                          : [],
                    ),
                    child: CircleAvatar(
                        backgroundImage: NetworkImage(url)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => widget.onSelect(_current),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              backgroundColor: const Color(0xFF1877F2),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("Confirm Avatar",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
