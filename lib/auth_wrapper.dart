import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_screen.dart';
import 'home_screen.dart';

/// Listens to FirebaseAuth.authStateChanges().
///
/// KEY FIX: We use a StatefulWidget so we can cache the profile Future in
/// [_profileFuture]. This prevents FutureBuilder from creating a brand-new
/// Future on every rebuild (which caused the infinite loading / flicker bug).
class AuthWrapper extends StatefulWidget {
  final VoidCallback onThemeToggle;
  const AuthWrapper({super.key, required this.onThemeToggle});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  // Cache: the UID we last fetched a profile for
  String? _cachedUid;
  // Cache: the Future itself — only recreated when the UID actually changes
  Future<DocumentSnapshot>? _profileFuture;

  Future<DocumentSnapshot> _fetchProfile(String uid) {
    // Only create a new Future if the UID changed
    if (_cachedUid != uid || _profileFuture == null) {
      _cachedUid = uid;
      _profileFuture = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
    }
    return _profileFuture!;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        // ── Still connecting ─────────────────────
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const _Splash();
        }

        // ── Signed out ───────────────────────────
        if (authSnap.data == null) {
          // Reset cache so next login fetches fresh data
          _cachedUid = null;
          _profileFuture = null;
          return AuthScreen(onThemeToggle: widget.onThemeToggle);
        }

        // ── Signed in — load profile once ────────
        final uid = authSnap.data!.uid;
        return FutureBuilder<DocumentSnapshot>(
          future: _fetchProfile(uid), // ← cached, not recreated on rebuild
          builder: (context, profileSnap) {
            if (profileSnap.connectionState == ConnectionState.waiting) {
              return const _Splash();
            }

            // Firestore doc found → go to HomeScreen
            if (profileSnap.hasData && profileSnap.data!.exists) {
              final data =
                  profileSnap.data!.data() as Map<String, dynamic>;
              return HomeScreen(
                username: data['username'] as String? ?? 'User',
                avatarUrl: data['avatarUrl'] as String? ??
                    'https://i.pravatar.cc/150?img=1',
                onThemeToggle: widget.onThemeToggle,
              );
            }

            // Auth token exists but Firestore doc is missing (edge case).
            // Sign out and let the stream update drive navigation.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              FirebaseAuth.instance.signOut();
            });
            return const _Splash();
          },
        );
      },
    );
  }
}

// ── Simple branded splash / loading screen ───
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 24),
            CircularProgressIndicator(
              color: Color(0xFF1877F2),
              strokeWidth: 2.5,
            ),
          ],
        ),
      ),
    );
  }
}
