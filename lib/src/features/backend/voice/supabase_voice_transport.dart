import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/contracts/voice_contract.dart';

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
    try {
      final result = await _client.functions
          .invoke(function, body: body, headers: headers)
          .timeout(const Duration(seconds: 25));
      return Map<String, dynamic>.from(result.data as Map);
    } on FunctionException catch (error) {
      final details = error.details;
      final body = details is Map ? details['error'] : null;
      if (body is Map && body['code'] == DailyVoiceQuotaExceeded.code) {
        throw const DailyVoiceQuotaExceeded();
      }
      rethrow;
    }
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
