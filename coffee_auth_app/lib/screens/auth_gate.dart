import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';
import 'home_screen.dart';

/// Customer-only app - no admin routing
/// AuthGate listens to FirebaseAuth.authStateChanges() and routes the user:
/// - null user → LoginScreen
/// - disabled user → sign out + LoginScreen with error message
/// - all logged-in users → HomeScreen (customer interface)
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  /// Error message to display on LoginScreen (e.g., "Account disabled")
  String? _loginErrorMessage;

  /// Tracks if we're currently processing user doc checks
  bool _isProcessing = false;

  /// Cached auth stream - must be created once to avoid StreamBuilder resets
  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    // userChanges() is more comprehensive - fires on login, logout, and token refresh
    _authStream = FirebaseAuth.instance.userChanges();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snapshot) {
        // While waiting for auth state, show a loading indicator
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingScreen();
        }

        final user = snapshot.data;

        // Not logged in → show login screen
        if (user == null) {
          return LoginScreen(
            key: const ValueKey('login_screen'),
            initialErrorMessage: _loginErrorMessage,
            onErrorMessageConsumed: () {
              // Clear the error after it's shown once
              if (_loginErrorMessage != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() => _loginErrorMessage = null);
                  }
                });
              }
            },
            onLoginSuccess: () {
              // Force rebuild when login succeeds
              if (mounted) {
                setState(() {});
              }
            },
          );
        }

        // User is logged in → check if disabled, otherwise go to HomeScreen
        return FutureBuilder<_UserCheckResult>(
          key: ValueKey(user.uid),
          future: _checkUserStatus(user),
          builder: (context, checkSnapshot) {
            if (checkSnapshot.connectionState == ConnectionState.waiting ||
                _isProcessing) {
              return _buildLoadingScreen();
            }

            final result = checkSnapshot.data;

            if (result == null) {
              // Unexpected error; show home as fallback
              return const HomeScreen();
            }

            if (result.isDisabled) {
              // User is disabled: sign out and show login with error
              _handleDisabledUser();
              return _buildLoadingScreen();
            }

            // All logged-in users (including admins) → HomeScreen (customer interface)
            return const HomeScreen();
          },
        );
      },
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Coffee icon or app logo placeholder
            Icon(
              Icons.coffee,
              size: 64,
              color: Colors.brown.shade400,
            ),
            const SizedBox(height: 24),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.brown.shade400),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.brown.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<_UserCheckResult> _checkUserStatus(User user) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!doc.exists) {
        // No user doc → treat as regular customer
        return _UserCheckResult(isAdmin: false, isDisabled: false);
      }

      final data = doc.data() ?? <String, dynamic>{};
      final isAdmin = data['isAdmin'] as bool? ?? false;
      final isDisabled = data['isDisabled'] as bool? ?? false;

      return _UserCheckResult(isAdmin: isAdmin, isDisabled: isDisabled);
    } catch (e) {
      debugPrint('AuthGate: Error checking user status: $e');
      // On error, allow through as regular customer
      return _UserCheckResult(isAdmin: false, isDisabled: false);
    }
  }

  void _handleDisabledUser() {
    if (_isProcessing) return;
    _isProcessing = true;

    FirebaseAuth.instance.signOut().then((_) {
      if (mounted) {
        setState(() {
          _loginErrorMessage =
              'Your account has been disabled. Please contact support.';
          _isProcessing = false;
        });
      }
    });
  }
}

/// Internal helper class for user status check result
class _UserCheckResult {
  final bool isAdmin;
  final bool isDisabled;

  _UserCheckResult({required this.isAdmin, required this.isDisabled});
}
