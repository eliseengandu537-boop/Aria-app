import 'dart:convert';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/gmail/v1.dart' as gmail;

/// Connects the user's Gmail account via OAuth and sends emails via the Gmail API.
///
/// SETUP REQUIRED (one-time, outside the app):
/// 1. In Firebase Console → Project settings → Android app → add SHA-1
///    fingerprint of your debug keystore. Re-download google-services.json.
/// 2. In Google Cloud Console for project `remindly-911`, enable "Gmail API":
///    https://console.cloud.google.com/apis/library/gmail.googleapis.com
/// 3. Configure the OAuth consent screen (External, Testing mode is fine while
///    you're the only tester). Add the `gmail.send` scope.
/// 4. Add your own Gmail address as a test user on the consent screen.
class EmailService extends ChangeNotifier {
  EmailService._();
  static final EmailService instance = EmailService._();

  static const _scopes = [gmail.GmailApi.gmailSendScope];

  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: _scopes);

  GoogleSignInAccount? _account;
  gmail.GmailApi? _api;
  bool _signingIn = false;
  String? _lastError;

  bool get isSignedIn => _account != null;
  bool get isSigningIn => _signingIn;
  String? get lastError => _lastError;
  String get accountEmail => _account?.email ?? '';

  Future<void> tryRestoreSignIn() async {
    try {
      _account = await _googleSignIn.signInSilently();
      await _buildApi();
    } catch (e) {
      _lastError = '$e';
    }
    notifyListeners();
  }

  Future<bool> signIn() async {
    _signingIn = true;
    _lastError = null;
    notifyListeners();
    try {
      _account = await _googleSignIn.signIn();
      if (_account == null) {
        _lastError = 'Sign-in cancelled.';
        return false;
      }
      await _buildApi();
      return true;
    } catch (e) {
      _lastError = '$e';
      return false;
    } finally {
      _signingIn = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _account = null;
    _api = null;
    notifyListeners();
  }

  Future<void> _buildApi() async {
    final client = await _googleSignIn.authenticatedClient();
    if (client == null) {
      _api = null;
      return;
    }
    _api = gmail.GmailApi(client);
  }

  /// Sends a plain-text email from the signed-in Gmail account.
  Future<bool> sendEmail({
    required String to,
    required String subject,
    required String body,
  }) async {
    // If we lost the API reference (e.g. cold start), try silent sign-in.
    if (_api == null) {
      await tryRestoreSignIn();
    }
    final api = _api;
    if (api == null) {
      _lastError = 'Not signed in to Gmail. Connect Gmail in Settings.';
      notifyListeners();
      return false;
    }
    try {
      final raw = _buildRawMessage(
        from: _account!.email,
        to: to,
        subject: subject,
        body: body,
      );
      final message = gmail.Message(raw: raw);
      await api.users.messages.send(message, 'me');
      return true;
    } catch (e) {
      _lastError = '$e';
      notifyListeners();
      return false;
    }
  }

  String _buildRawMessage({
    required String from,
    required String to,
    required String subject,
    required String body,
  }) {
    final lines = [
      'From: $from',
      'To: $to',
      'Subject: $subject',
      'MIME-Version: 1.0',
      'Content-Type: text/plain; charset=UTF-8',
      '',
      body,
    ];
    final raw = lines.join('\r\n');
    return base64Url.encode(utf8.encode(raw)).replaceAll('=', '');
  }
}
