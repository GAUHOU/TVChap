import '../../core/api/api_client.dart';

Map<String, dynamic> _guestPayload(String? guestId) => guestId == null
    ? <String, dynamic>{}
    : <String, dynamic>{'guest_id': guestId};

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
    String? accessToken,
    String? guestId,
  }) async {
    final response = await _api.post(
      'playback/sessions',
      body: {'channel_id': channelId, ..._guestPayload(guestId)},
      bearerToken: accessToken,
    );
    return PlaybackAccess.fromJson(response as Map<String, dynamic>);
  }

  Future<PlaybackAccess> startSession({
    required String sessionId,
    String? accessToken,
    String? guestId,
  }) async {
    final response = await _api.post(
      'playback/sessions/$sessionId/start',
      body: _guestPayload(guestId),
      bearerToken: accessToken,
    );
    return PlaybackAccess.fromJson(response as Map<String, dynamic>);
  }

  Future<PlaybackAccess> heartbeat({
    required String sessionId,
    String? accessToken,
    String? guestId,
  }) async {
    final response = await _api.post(
      'playback/sessions/$sessionId/heartbeat',
      body: _guestPayload(guestId),
      bearerToken: accessToken,
    );
    return PlaybackAccess.fromJson(response as Map<String, dynamic>);
  }

  Future<void> endSession({
    required String sessionId,
    String? accessToken,
    String? guestId,
  }) async {
    await _api.post(
      'playback/sessions/$sessionId/end',
      body: _guestPayload(guestId),
      bearerToken: accessToken,
    );
  }
}
