import '../../core/api/api_client.dart';

class PlaybackAccess {
  const PlaybackAccess({
    required this.sessionId,
    required this.accessType,
    required this.streamUrl,
    this.trialDurationSeconds,
  });

  final String sessionId;
  final String accessType;
  final String streamUrl;
  final int? trialDurationSeconds;

  factory PlaybackAccess.fromJson(Map<String, dynamic> json) {
    final session = json['session'] as Map<String, dynamic>;
    final streamUrl = json['stream_url'] as String?;
    if (streamUrl == null || streamUrl.isEmpty) {
      throw const ApiException('Aucun flux vidéo actif pour cette chaîne.');
    }
    return PlaybackAccess(
      sessionId: session['id'] as String,
      accessType: session['access_type'] as String,
      streamUrl: streamUrl,
      trialDurationSeconds: json['trial_duration_seconds'] as int?,
    );
  }
}

class PlaybackRepository {
  PlaybackRepository(this._api);

  final ApiClient _api;

  Future<PlaybackAccess> createSession({
    required String channelId,
    required String accessToken,
  }) async {
    final response = await _api.post(
      'playback/sessions',
      body: {'channel_id': channelId},
      bearerToken: accessToken,
    );
    return PlaybackAccess.fromJson(response as Map<String, dynamic>);
  }

  Future<PlaybackAccess> startSession({
    required String sessionId,
    required String accessToken,
  }) async {
    final response = await _api.post(
      'playback/sessions/$sessionId/start',
      body: const {},
      bearerToken: accessToken,
    );
    return PlaybackAccess.fromJson(response as Map<String, dynamic>);
  }

  Future<PlaybackAccess> heartbeat({
    required String sessionId,
    required String accessToken,
  }) async {
    final response = await _api.post(
      'playback/sessions/$sessionId/heartbeat',
      body: const {},
      bearerToken: accessToken,
    );
    return PlaybackAccess.fromJson(response as Map<String, dynamic>);
  }

  Future<void> endSession({
    required String sessionId,
    required String accessToken,
  }) async {
    await _api.post(
      'playback/sessions/$sessionId/end',
      body: const {},
      bearerToken: accessToken,
    );
  }
}
