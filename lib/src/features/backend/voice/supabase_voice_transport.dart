import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseVoiceTransport {
  SupabaseVoiceTransport(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>> invoke(
    String function, {
    required Object body,
    Map<String, String>? headers,
  }) async {
    if (_client.auth.currentSession == null) {
      throw StateError('Voice requires an authenticated session');
    }
    final result = await _client.functions
        .invoke(function, body: body, headers: headers)
        .timeout(const Duration(seconds: 25));
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<bool> supports(String capability) async {
    try {
      final options = await invoke(
        'voice-capabilities',
        body: <String, Object>{},
      );
      return options[capability] == true;
    } catch (_) {
      return false;
    }
  }
}
