import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/constants/api_constants.dart';

/// The profile a social provider hands back, in the shape the
/// `customerSocialLogin` mutation expects.
class SocialAuthProfile {
  final String email;
  final String firstName;
  final String lastName;
  final String providerUserId;
  final String? idToken;
  final String signUpType;

  const SocialAuthProfile({
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.providerUserId,
    this.idToken,
    this.signUpType = 'google',
  });
}

/// Wraps the google_sign_in plugin behind one call.
///
/// In mock mode ([useMockData]) the real Google flow is skipped and a canned
/// profile is returned, so the end-to-end journey works without OAuth
/// configuration. Against a real backend the plugin runs for real — which
/// requires the OAuth client (SHA-1 + google-services.json) to be set up in
/// the Google Cloud console.
class GoogleAuthService {
  bool _initialized = false;

  /// Runs the Google sign-in flow. Returns null when the user cancels.
  Future<SocialAuthProfile?> signIn() async {
    if (useMockData) {
      debugPrint('🔐 GoogleAuth — mock mode, returning canned Google profile');
      return const SocialAuthProfile(
        email: 'demo.google.user@gmail.com',
        firstName: 'Demo',
        lastName: 'Google User',
        providerUserId: 'mock-google-uid-1001',
        idToken: 'mock-google-id-token',
      );
    }

    try {
      if (!_initialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId:
              googleServerClientId.isEmpty ? null : googleServerClientId,
        );
        _initialized = true;
      }

      final account = await GoogleSignIn.instance.authenticate();
      final displayName = (account.displayName ?? '').trim();
      final nameParts = displayName.split(RegExp(r'\s+'));
      final firstName = nameParts.isNotEmpty && nameParts.first.isNotEmpty
          ? nameParts.first
          : account.email.split('@').first;
      final lastName =
          nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

      return SocialAuthProfile(
        email: account.email,
        firstName: firstName,
        lastName: lastName,
        providerUserId: account.id,
        idToken: account.authentication.idToken,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        debugPrint('🔐 GoogleAuth — user canceled');
        return null;
      }
      debugPrint('🔐 GoogleAuth — failed: ${e.code} ${e.description}');
      rethrow;
    }
  }
}
