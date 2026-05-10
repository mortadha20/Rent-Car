import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../../core/services/auth_service.dart';
import '../home/home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
  }

  // Vérifier si la biométrie est disponible sur l'appareil
  Future<void> _checkBiometricAvailability() async {
    final available = await _authService.isBiometricEnabled();
    setState(() {
      _biometricAvailable = available;
    });
  }

  // Connexion avec Google
  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    final bool success = await _authService.signInWithGoogle();

    if (success && mounted) {
      // Vérifier si l'utilisateur veut activer la biométrie
      final bool alreadyEnabled = await _authService.isBiometricEnabled();

      if (!alreadyEnabled) {
        _showBiometricActivationDialog();
      } else {
        _navigateToHome();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('google_signin_failed'.tr())),
      );
    }

    setState(() => _isLoading = false);
  }

  // Dialogue pour proposer l'activation de la biométrie
  void _showBiometricActivationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('enable_biometric'.tr()),
        content: Text('biometric_question'.tr()),
        actions: [
          TextButton(
            onPressed: () {
              _authService.setBiometricEnabled(false);
              _navigateToHome();
            },
            child: Text('no_thanks'.tr()),
          ),
          ElevatedButton(
            onPressed: () async {
              final success = await _authService.authenticateWithBiometrics();
              if (success) {
                await _authService.setBiometricEnabled(true);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('biometric_activated'.tr())),
                  );
                }
              } else {
                await _authService.setBiometricEnabled(false);
              }
              _navigateToHome();
            },
            child: Text('yes_activate'.tr()),
          ),
        ],
      ),
    );
  }

  void _navigateToHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  // Connexion directe avec biométrie (si déjà activée)
  Future<void> _signInWithBiometrics() async {
    setState(() => _isLoading = true);

    final bool success = await _authService.authenticateWithBiometrics();

    if (success && mounted) {
      _navigateToHome();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('biometric_failed'.tr())),
      );
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo / Titre
              Icon(Icons.directions_car, size: 100, color: Colors.blue),
              const SizedBox(height: 20),
              Text(
                'welcome'.tr(),
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'login_to_continue'.tr(),
                style: const TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 50),

              // Bouton Google
              ElevatedButton.icon(
                icon: const Icon(Icons.g_mobiledata, size: 28),
                label: Text('google_signin'.tr()),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black87,
                  elevation: 2,
                ),
                onPressed: _isLoading ? null : _signInWithGoogle,
              ),

              const SizedBox(height: 20),

              // Bouton Biométrie (visible seulement si déjà activée)
              if (_biometricAvailable)
                ElevatedButton.icon(
                  icon: const Icon(Icons.fingerprint, size: 28),
                  label: Text('biometric_login'.tr()),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _isLoading ? null : _signInWithBiometrics,
                ),

              const SizedBox(height: 30),

              if (_isLoading)
                const Center(child: CircularProgressIndicator()),

              const Spacer(),

              // Message en bas
              Text(
                'secure_login'.tr(),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}