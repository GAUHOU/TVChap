import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/api/api_client.dart';
import '../../core/ui/tvchap_colors.dart';
import '../../core/ui/tvchap_icons.dart';
import '../../core/ui/tvchap_skeleton.dart';
import '../auth/auth_state.dart';
import '../auth/login_screen.dart';
import '../catalog/catalog_models.dart';
import 'playback_repository.dart';

const _playerBlue = Color(0xFF173C75);
const _playerRed = Color(0xFFE21F35);

class TvPlayerScreen extends StatefulWidget {
  const TvPlayerScreen({
    super.key,
    required this.channel,
    required this.api,
    required this.isFavorite,
    required this.onFavoriteChanged,
    required this.onOpenSubscriptions,
  });

  final Channel channel;
  final ApiClient api;
  final bool isFavorite;
  final Future<bool> Function(bool isFavorite) onFavoriteChanged;
  final VoidCallback onOpenSubscriptions;

  @override
  State<TvPlayerScreen> createState() => _TvPlayerScreenState();
}

class _TvPlayerScreenState extends State<TvPlayerScreen> {
  late final PlaybackRepository _playback = PlaybackRepository(widget.api);
  VideoPlayerController? _controller;
  Timer? _trialTimer;
  Timer? _controlsTimer;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  String? _sessionId;
  String? _accessToken;
  String? _guestId;
  String? _error;
  String _accessType = '';
  String _quality = 'Automatique';
  int? _secondsRemaining;
  int _reconnectAttempts = 0;
  double _volume = .75;
  bool _loading = true;
  bool _reconnecting = false;
  bool _isPlaying = true;
  bool _showControls = true;
  bool _showQualityPanel = false;
  bool _dataSaver = false;
  bool _isFavorite = false;
  bool _favoriteSaving = false;
  bool _trialEnded = false;

  static const _qualities = <String>[
    'Automatique',
    '1080p  HD',
    '720p  HD',
    '480p',
    '360p',
    '240p',
    '144p',
  ];

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.isFavorite;
    _accessToken = AuthState.instance.accessToken;
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle.light.copyWith(
        statusBarColor: tvchapPrimary,
        systemNavigationBarColor: tvchapPrimary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    _scheduleControlsHide();
    _openPlayback();
  }

  Future<void> _openPlayback() async {
    try {
      await AuthState.instance.restoreSession();
      final restoredToken = AuthState.instance.accessToken;
      final token =
          AuthState.instance.hasAuthenticatedBefore &&
              restoredToken != null &&
              restoredToken.isNotEmpty
          ? restoredToken
          : null;
      final guestId = await AuthState.instance.ensureGuestId();
      _accessToken = token;
      _guestId = guestId;

      PlaybackAccess created;
      if (token == null) {
        created = await _playback.createSession(
          channelId: widget.channel.id,
          guestId: guestId,
        );
      } else {
        try {
          created = await _playback.createSession(
            channelId: widget.channel.id,
            accessToken: token,
            guestId: guestId,
          );
        } on ApiException catch (error) {
          if (error.statusCode != 401) rethrow;
          final renewed = await _renewPlaybackToken();
          _accessToken = renewed;
          created = await _playback.createSession(
            channelId: widget.channel.id,
            accessToken: renewed,
            guestId: guestId,
          );
        }
      }
      _sessionId = created.sessionId;

      // Prépare le décodeur pendant que l'API valide le démarrage de session.
      // Le temps réseau du backend est ainsi masqué par l'initialisation HLS.
      final streamInitialization = _initializeStream(created.streamUrl);

      PlaybackAccess started;
      final currentToken = _accessToken;
      if (currentToken == null) {
        started = await _playback.startSession(
          sessionId: created.sessionId,
          guestId: guestId,
        );
      } else {
        try {
          started = await _playback.startSession(
            sessionId: created.sessionId,
            accessToken: currentToken,
            guestId: guestId,
          );
        } on ApiException catch (error) {
          if (error.statusCode != 401) rethrow;
          final renewed = await _renewPlaybackToken();
          _accessToken = renewed;
          started = await _playback.startSession(
            sessionId: created.sessionId,
            accessToken: renewed,
            guestId: guestId,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _accessType = started.accessType;
        _secondsRemaining = started.trialDurationSeconds;
        _trialEnded =
            started.accessType == 'trial' &&
            (started.trialDurationSeconds ?? 0) <= 0;
        _error = null;
      });
      if (started.accessType == 'trial' &&
          (started.trialDurationSeconds ?? 0) > 0) {
        _startTrialCountdown(started.trialDurationSeconds!);
      }
      _startHeartbeat();
      await streamInitialization;
    } on ApiException catch (error) {
      await _controller?.pause();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.statusCode == 401
            ? 'Votre session a expiré. Reconnectez-vous puis réessayez.'
            : error.message;
      });
    } on Object {
      await _controller?.pause();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'La chaîne n’a pas pu démarrer. Réessayez.';
      });
    }
  }

  Future<String> _renewPlaybackToken() async {
    final token = await AuthState.instance.refreshAccessToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Votre session a expiré. Reconnectez-vous puis réessayez.',
        statusCode: 401,
      );
    }
    return token;
  }

  Future<void> _initializeStream(String url) async {
    final previous = _controller;
    previous?.removeListener(_onVideoChanged);
    _controller = null;
    await previous?.dispose();
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;
    controller.addListener(_onVideoChanged);
    try {
      await controller.initialize();
      await controller.setVolume(_volume);
      await controller.play();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _reconnecting = false;
        _error = null;
        _isPlaying = true;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Le flux vidéo est momentanément indisponible.';
      });
      _scheduleReconnect();
    }
  }

  void _onVideoChanged() {
    final controller = _controller;
    if (controller == null || !controller.value.hasError || _reconnecting) {
      return;
    }
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (!mounted || _reconnectAttempts >= 5 || _reconnecting) return;
    _reconnecting = true;
    _reconnectAttempts++;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: 2 + _reconnectAttempts), () {
      if (!mounted) return;
      final url = _controller?.dataSource;
      if (url == null || url.isEmpty) {
        _reconnecting = false;
        return;
      }
      setState(() {
        _loading = true;
        _error = null;
      });
      _initializeStream(url);
    });
    setState(() {});
  }

  void _startTrialCountdown(int seconds) {
    _secondsRemaining = seconds;
    _trialTimer?.cancel();
    if (seconds <= 0) {
      setState(() => _trialEnded = true);
      return;
    }
    _trialTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if ((_secondsRemaining ?? 0) <= 1) {
        timer.cancel();
        setState(() {
          _secondsRemaining = 0;
          _trialEnded = true;
        });
        return;
      }
      setState(() => _secondsRemaining = _secondsRemaining! - 1);
    });
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) async {
      final token = _accessToken;
      final guestId = _guestId;
      final id = _sessionId;
      if ((token == null && guestId == null) || id == null || !mounted) return;
      try {
        final access = await _playback.heartbeat(
          sessionId: id,
          accessToken: token,
          guestId: guestId,
        );
        if (access.trialDurationSeconds != null && mounted) {
          setState(() => _secondsRemaining = access.trialDurationSeconds);
        }
      } on ApiException catch (error) {
        if (!mounted) return;
        if (error.message.toLowerCase().contains('expired')) {
          setState(() {
            _trialEnded = true;
          });
        }
      }
    });
  }

  Future<void> _togglePlayback() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }
    if (controller.value.isPlaying) {
      await controller.pause();
      setState(() => _isPlaying = false);
    } else {
      await controller.play();
      setState(() => _isPlaying = true);
    }
  }

  Future<void> _changeVolume(double value) async {
    setState(() => _volume = value);
    await _controller?.setVolume(value);
  }

  double _progressValue() {
    final value = _controller?.value;
    final duration = value?.duration.inMilliseconds ?? 0;
    if (duration <= 0) return .42;
    return (value!.position.inMilliseconds / duration)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  Future<void> _seek(double value) async {
    final controller = _controller;
    final duration = controller?.value.duration;
    if (controller == null || duration == null || duration == Duration.zero) {
      return;
    }
    await controller.seekTo(
      Duration(milliseconds: (duration.inMilliseconds * value).round()),
    );
  }

  Future<void> _endSession() async {
    final token = _accessToken;
    final guestId = _guestId;
    final id = _sessionId;
    if ((token == null && guestId == null) || id == null) return;
    try {
      await _playback.endSession(
        sessionId: id,
        accessToken: token,
        guestId: guestId,
      );
    } on Object {
      // L’écran peut être fermé même si le réseau est coupé.
    }
  }

  void _scheduleControlsHide() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      setState(() {
        _showControls = false;
        _showQualityPanel = false;
      });
    });
  }

  void _toggleControlsFromTap() {
    _controlsTimer?.cancel();
    if (_showControls) {
      setState(() {
        _showControls = false;
        _showQualityPanel = false;
      });
      return;
    }
    setState(() => _showControls = true);
    _scheduleControlsHide();
  }

  @override
  void dispose() {
    _trialTimer?.cancel();
    _controlsTimer?.cancel();
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    _controller?.removeListener(_onVideoChanged);
    _controller?.dispose();
    _endSession();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle.light.copyWith(
        statusBarColor: tvchapPrimary,
        systemNavigationBarColor: tvchapPrimary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(
      child: OrientationBuilder(
        builder: (context, orientation) => orientation == Orientation.landscape
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(child: _buildVideoArea()),
                  if (_showControls)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _buildChannelFooter(),
                    ),
                ],
              )
            : ColoredBox(color: _playerBlue, child: _buildPortraitLayout()),
      ),
    ),
  );

  Widget _buildPortraitLayout() => Column(
    children: [
      _buildPortraitAppBar(),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
          children: [
            _buildPortraitVideo(),
            const SizedBox(height: 14),
            _buildPortraitChannelDetails(),
            if (_accessType == 'trial' && _secondsRemaining != null) ...[
              const SizedBox(height: 12),
              _buildPortraitTrialCard(),
            ],
            const SizedBox(height: 14),
            _buildPortraitQualitySection(),
          ],
        ),
      ),
      _buildPortraitFooter(),
    ],
  );

  Widget _buildPortraitAppBar() => Container(
    height: 54,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: const BoxDecoration(
      color: Color(0xFF101723),
      border: Border(bottom: BorderSide(color: Colors.white12)),
    ),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Retour',
          onPressed: () => Navigator.maybePop(context),
          icon: const TvChapIcon(
            TvChapIcons.arrowBack,
            color: Colors.white,
            size: 22,
          ),
        ),
        Expanded(
          child: const Text(
            'Lecteur vidéo',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    ),
  );

  Widget _buildPortraitVideo() => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _toggleControlsFromTap,
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _videoSurface(),
            if (_showControls)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x65000000),
                      Colors.transparent,
                      Color(0xA8000000),
                    ],
                    stops: [0, .5, 1],
                  ),
                ),
              ),
            if (_showControls)
              Positioned(left: 10, top: 10, child: _liveBadge()),
            if (_showControls) _buildTransportControls(),
            if (_loading) _buildLoadingOverlay(),
            if (_error != null && !_reconnecting && !_loading)
              _buildErrorOverlay(),
            if (_trialEnded) _buildTrialEndedOverlay(),
          ],
        ),
      ),
    ),
  );

  Widget _buildPortraitChannelDetails() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF101723),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: Colors.white12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _channelLogo(widget.channel, size: 48),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.channel.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '${widget.channel.country.name} • ${widget.channel.categories.isEmpty ? 'TV' : widget.channel.categories.first.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            _accessBadge(),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          widget.channel.description?.trim().isNotEmpty == true
              ? widget.channel.description!.trim()
              : 'Aucune description disponible pour le moment.',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    ),
  );

  Widget _buildPortraitTrialCard() {
    final seconds = _secondsRemaining ?? 0;
    final time =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF101723),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: const Color(0xFFFFC247).withValues(alpha: .45),
        ),
      ),
      child: Row(
        children: [
          const TvChapIcon(
            TvChapIcons.clock,
            color: Color(0xFFFFC247),
            size: 22,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Temps restant : $time\nEssai gratuit de 5 minutes',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitQualitySection() => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFF101723),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: Colors.white12),
    ),
    child: Column(
      children: [
        InkWell(
          onTap: _toggleQualityPanel,
          child: Row(
            children: [
              const TvChapIcon(
                TvChapIcons.equalizer,
                color: Colors.white,
                size: 19,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Qualité vidéo',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _quality,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              TvChapIcon(
                _showQualityPanel
                    ? TvChapIcons.chevronUp
                    : TvChapIcons.chevronDown,
                color: Colors.white70,
                size: 19,
              ),
            ],
          ),
        ),
        if (_showQualityPanel) ...[
          const Divider(color: Colors.white24, height: 18),
          ..._qualities.map(_qualityOption),
        ],
        const Divider(color: Colors.white24, height: 18),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Mode économie de données',
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
          value: _dataSaver,
          activeTrackColor: const Color(0xFF2875E6),
          onChanged: _setDataSaver,
        ),
      ],
    ),
  );

  Widget _qualityOption(String quality) => InkWell(
    onTap: () => setState(() {
      _quality = quality;
      _dataSaver = const ['144p', '240p', '360p'].contains(quality);
    }),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          TvChapIcon(
            _quality == quality
                ? TvChapIcons.radioChecked
                : TvChapIcons.radioOff,
            color: _quality == quality
                ? const Color(0xFF438AFF)
                : Colors.white70,
            size: 18,
          ),
          const SizedBox(width: 10),
          Text(
            quality,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    ),
  );

  void _setDataSaver(bool value) => setState(() {
    _dataSaver = value;
    _quality = value ? '360p' : 'Automatique';
  });

  Widget _accessBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: _accessType == 'trial'
          ? const Color(0xFFFFE2AE)
          : const Color(0xFFD8F5DF),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Text(
      _accessType == 'trial'
          ? 'Essai'
          : widget.channel.isFree
          ? 'Gratuite'
          : 'Abonné',
      style: const TextStyle(
        color: _playerBlue,
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _buildVideoArea() => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _toggleControlsFromTap,
    child: Stack(
      fit: StackFit.expand,
      children: [
        _videoSurface(),
        if (_showControls) ...[
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xB8000000),
                  Colors.transparent,
                  Color(0xB8000000),
                ],
                stops: [0, .48, 1],
              ),
            ),
          ),
          _buildTopControls(),
          if (_accessType == 'trial' && _secondsRemaining != null)
            _buildTrialCard(),
          _buildTransportControls(),
          if (_loading) _buildLoadingOverlay(),
          if (_error != null && !_reconnecting && !_loading)
            _buildErrorOverlay(),
        ],
        if (_trialEnded) _buildTrialEndedOverlay(),
        if (_showControls && _showQualityPanel) _buildQualityPanel(),
      ],
    ),
  );

  Widget _videoSurface() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF06172D), Color(0xFF1254A2), Color(0xFF06172D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      );
    }
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.contain,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: controller.value.size.width,
          height: controller.value.size.height,
          child: VideoPlayer(controller),
        ),
      ),
    );
  }

  Widget _buildTopControls() => Positioned(
    left: 14,
    right: 14,
    top: 8,
    child: _buildLandscapeTopControls(),
  );

  Widget _buildLandscapeTopControls() => Column(
    children: [
      Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const TvChapIcon(
              TvChapIcons.arrowBack,
              color: Colors.white,
              size: 24,
            ),
          ),
          _channelLogo(widget.channel, size: 54),
          const SizedBox(width: 10),
          Expanded(child: _channelHeading(fontSize: 16)),
          _liveBadge(),
        ],
      ),
    ],
  );

  Widget _channelHeading({required double fontSize}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.channel.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(
        '${widget.channel.country.name} • ${widget.channel.categories.isEmpty ? 'TV' : widget.channel.categories.first.name}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white70, fontSize: 11),
      ),
    ],
  );

  void _toggleQualityPanel() => setState(() {
    _showQualityPanel = !_showQualityPanel;
  });

  Widget _buildQualityPanel() => Positioned(
    right: 14,
    top: 64,
    bottom: _showControls ? 78 : 14,
    width: 252,
    child: _qualityPanelContent(),
  );

  Widget _qualityPanelContent() => Container(
    padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
    decoration: BoxDecoration(
      color: const Color(0xE8101725),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: Colors.white12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            TvChapIcon(TvChapIcons.equalizer, color: Colors.white, size: 18),
            SizedBox(width: 9),
            Text(
              'Qualité vidéo',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const Divider(color: Colors.white24, height: 15),
        Flexible(
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _qualities.map(_qualityChoice).toList(),
            ),
          ),
        ),
        const Divider(color: Colors.white24, height: 1),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 2),
          visualDensity: VisualDensity.compact,
          title: const Text(
            'Économie de données',
            style: TextStyle(color: Colors.white, fontSize: 11, height: 1.15),
          ),
          value: _dataSaver,
          activeTrackColor: const Color(0xFF2875E6),
          onChanged: (value) => setState(() {
            _dataSaver = value;
            if (value) _quality = '360p';
            if (!value) _quality = 'Automatique';
          }),
        ),
      ],
    ),
  );

  Widget _qualityChoice(String quality) {
    final selected = quality == _quality;
    final label = quality.replaceAll(RegExp(r'\s+'), ' ');
    return SizedBox(
      width: 108,
      height: 34,
      child: Material(
        color: selected ? const Color(0xFF203A5D) : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: () => setState(() {
            _quality = quality;
            _dataSaver = const ['144p', '240p', '360p'].contains(quality);
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Row(
              children: [
                TvChapIcon(
                  selected ? TvChapIcons.radioChecked : TvChapIcons.radioOff,
                  color: selected
                      ? const Color(0xFF438AFF)
                      : const Color(0xFFA8B0BF),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrialCard() {
    final seconds = _secondsRemaining ?? 0;
    final minutesLabel = (seconds ~/ 60).toString().padLeft(2, '0');
    final secondsLabel = (seconds % 60).toString().padLeft(2, '0');
    return Positioned(
      left: 16,
      bottom: 57,
      child: Container(
        width: 270,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xE8101725),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const TvChapIcon(
                  TvChapIcons.clock,
                  color: Color(0xFFFFC247),
                  size: 19,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Temps restant :',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '$minutesLabel:$secondsLabel',
                  style: const TextStyle(
                    color: Color(0xFFFFC247),
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            const Text(
              'Cette chaîne est accessible gratuitement pendant 5 minutes',
              style: TextStyle(color: Colors.white, fontSize: 11, height: 1.25),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransportControls() => Positioned(
    left: 12,
    right: 12,
    bottom: 7,
    child: Column(
      children: [
        Transform.translate(
          offset: const Offset(0, 6),
          child: SizedBox(
            height: 12,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                activeTrackColor: _playerRed,
                inactiveTrackColor: Colors.white54,
                thumbColor: Colors.white,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: SliderComponentShape.noOverlay,
              ),
              child: Slider(value: _progressValue(), onChanged: _seek),
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 600;
            final buttonSize = compact ? 32.0 : 44.0;
            return Row(
              children: [
                IconButton(
                  constraints: BoxConstraints.tightFor(
                    width: buttonSize,
                    height: buttonSize,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: _togglePlayback,
                  icon: TvChapIcon(
                    _isPlaying ? TvChapIcons.pause : TvChapIcons.playFilled,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                IconButton(
                  constraints: BoxConstraints.tightFor(
                    width: buttonSize,
                    height: buttonSize,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: () => _changeVolume(_volume == 0 ? .75 : 0),
                  icon: TvChapIcon(
                    _volume == 0 ? TvChapIcons.volumeOff : TvChapIcons.volumeUp,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                SizedBox(
                  width: compact ? 58 : 96,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 2,
                      activeTrackColor: Colors.white,
                      inactiveTrackColor: Colors.white30,
                      thumbColor: Colors.white,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 4,
                      ),
                      overlayShape: SliderComponentShape.noOverlay,
                    ),
                    child: Slider(value: _volume, onChanged: _changeVolume),
                  ),
                ),
                const Spacer(),
                IconButton(
                  constraints: BoxConstraints.tightFor(
                    width: buttonSize,
                    height: buttonSize,
                  ),
                  padding: EdgeInsets.zero,
                  tooltip: 'Diffuser',
                  onPressed: _showCastMessage,
                  icon: TvChapIcon(
                    TvChapIcons.cast,
                    color: Colors.white,
                    size: compact ? 18 : 20,
                  ),
                ),
                IconButton(
                  constraints: BoxConstraints.tightFor(
                    width: buttonSize,
                    height: buttonSize,
                  ),
                  padding: EdgeInsets.zero,
                  tooltip: 'Qualité et réglages',
                  onPressed: _toggleQualityPanel,
                  icon: TvChapIcon(
                    TvChapIcons.settings,
                    color: Colors.white,
                    size: compact ? 18 : 20,
                  ),
                ),
                IconButton(
                  constraints: BoxConstraints.tightFor(
                    width: buttonSize,
                    height: buttonSize,
                  ),
                  padding: EdgeInsets.zero,
                  tooltip: 'Plein écran',
                  onPressed: _toggleFullscreen,
                  icon: TvChapIcon(
                    TvChapIcons.maximize,
                    color: Colors.white,
                    size: compact ? 19 : 21,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    ),
  );

  Widget _buildLoadingOverlay() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TvChapSkeleton(
          baseColor: const Color(0xFF174174),
          highlightColor: const Color(0xFF2860A0),
          child: const SizedBox(
            width: 112,
            height: 38,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TvChapSkeletonBlock(width: 26, height: 26, radius: 13),
                SizedBox(width: 9),
                TvChapSkeletonBlock(width: 68, height: 9, radius: 5),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Connexion au direct…',
          style: TextStyle(color: Colors.white, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _buildErrorOverlay() => Center(
    child: Container(
      constraints: const BoxConstraints(maxWidth: 370),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xE8101725),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const TvChapIcon(TvChapIcons.wifiOff, color: Colors.white, size: 28),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Flux indisponible',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _openPlayback,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    ),
  );

  Widget _buildTrialEndedOverlay() => Positioned.fill(
    child: Container(
      color: const Color(0x55050A12),
      alignment: Alignment.center,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF101A2A),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TvChapIcon(
              TvChapIcons.crown,
              color: Color(0xFFFFC247),
              size: 40,
            ),
            const SizedBox(height: 10),
            const Text(
              'Votre session découverte est terminée',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Abonnez-vous pour continuer à regarder cette chaîne.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 13),
            FilledButton(
              onPressed: _openSubscriptions,
              child: const Text('Voir les abonnements'),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _openSubscriptions() async {
    final hasSession = await AuthState.instance.restoreSession();
    if (!mounted) return;
    if (hasSession && AuthState.instance.accessToken != null) {
      widget.onOpenSubscriptions();
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(returnToSubscriptions: true),
      ),
    );
  }

  Widget _buildPortraitFooter() => Container(
    height: 62,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: const BoxDecoration(
      color: Color(0xFF101723),
      border: Border(top: BorderSide(color: Colors.white12)),
    ),
    child: Row(
      children: [
        Expanded(
          child: _portraitFooterAction(
            _isFavorite ? TvChapIcons.heartFilled : TvChapIcons.heart,
            _isFavorite ? 'Favori' : 'Favoris',
            _toggleFavorite,
          ),
        ),
        const VerticalDivider(color: Colors.white24, indent: 10, endIndent: 10),
        Expanded(
          child: _portraitFooterAction(
            TvChapIcons.info,
            'Infos',
            _showChannelInfo,
          ),
        ),
        const VerticalDivider(color: Colors.white24, indent: 10, endIndent: 10),
        Expanded(
          child: _portraitFooterAction(
            TvChapIcons.logOut,
            'Quitter',
            () => Navigator.maybePop(context),
          ),
        ),
      ],
    ),
  );

  Widget _portraitFooterAction(
    TvChapIcons icon,
    String label,
    VoidCallback onPressed,
  ) => TextButton.icon(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
    ),
    icon: TvChapIcon(icon, color: Colors.white, size: 17),
    label: Text(label, maxLines: 1, style: const TextStyle(fontSize: 10)),
  );

  Widget _buildChannelFooter() => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 600;
      final logoSize = compact ? 36.0 : 45.0;
      final detailsWidth = compact ? 104.0 : 155.0;
      return ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
        height: compact ? 70 : 82,
        padding: EdgeInsets.fromLTRB(
          compact ? 10 : 16,
          7,
          compact ? 10 : 16,
          2,
        ),
        decoration: BoxDecoration(
          color: const Color(0xCC101723),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: .16)),
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  _channelLogo(widget.channel, size: logoSize),
                  SizedBox(width: compact ? 7 : 10),
                  SizedBox(
                    width: detailsWidth,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.channel.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 12 : 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${widget.channel.country.name} • ${widget.channel.categories.isEmpty ? 'TV' : widget.channel.categories.first.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: compact ? 8 : 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!compact) ...[
                    const VerticalDivider(
                      color: Colors.white38,
                      width: 16,
                      indent: 8,
                      endIndent: 8,
                    ),
                    Expanded(
                      child: Text(
                        widget.channel.description?.trim().isNotEmpty == true
                            ? widget.channel.description!.trim()
                            : 'Regardez vos programmes préférés en direct.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const VerticalDivider(
                      color: Colors.white38,
                      width: 14,
                      indent: 8,
                      endIndent: 8,
                    ),
                  ] else
                    const Spacer(),
                  if (compact)
                    IconButton(
                      tooltip: _isFavorite
                          ? 'Retirer des favoris'
                          : 'Ajouter aux favoris',
                      constraints: const BoxConstraints.tightFor(
                        width: 38,
                        height: 42,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: _favoriteSaving ? null : _toggleFavorite,
                      icon: TvChapIcon(
                        _isFavorite
                            ? TvChapIcons.heartFilled
                            : TvChapIcons.heart,
                        color: Colors.white,
                        size: 20,
                      ),
                    )
                  else
                    TextButton.icon(
                      onPressed: _favoriteSaving ? null : _toggleFavorite,
                      icon: TvChapIcon(
                        _isFavorite
                            ? TvChapIcons.heartFilled
                            : TvChapIcons.heart,
                        color: Colors.white,
                        size: 21,
                      ),
                      label: Text(
                        _isFavorite ? 'Favori' : 'Ajouter\naux favoris',
                        textAlign: TextAlign.left,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          height: 1.1,
                        ),
                      ),
                    ),
                  if (!compact)
                    const VerticalDivider(
                      color: Colors.white38,
                      width: 14,
                      indent: 8,
                      endIndent: 8,
                    ),
                  if (compact)
                    IconButton(
                      tooltip: 'Informations sur la chaîne',
                      constraints: const BoxConstraints.tightFor(
                        width: 38,
                        height: 42,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: _showChannelInfo,
                      icon: const TvChapIcon(
                        TvChapIcons.info,
                        color: Colors.white,
                        size: 20,
                      ),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: _showChannelInfo,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white60),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const TvChapIcon(
                        TvChapIcons.infoFilled,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: const Text(
                        'Infos',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  SizedBox(width: compact ? 2 : 7),
                  if (compact)
                    IconButton(
                      tooltip: 'Quitter le lecteur',
                      constraints: const BoxConstraints.tightFor(
                        width: 38,
                        height: 42,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.maybePop(context),
                      icon: const TvChapIcon(
                        TvChapIcons.logOut,
                        color: Colors.white,
                        size: 20,
                      ),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () => Navigator.maybePop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white60),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const TvChapIcon(
                        TvChapIcons.logOut,
                        color: Colors.white,
                        size: 17,
                      ),
                      label: const Text(
                        'Quitter',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              width: 110,
              height: 4,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ],
        ),
          ),
        ),
      );
    },
  );

  Future<void> _toggleFavorite() async {
    if (_favoriteSaving) return;
    final nextValue = !_isFavorite;
    setState(() => _favoriteSaving = true);
    final saved = await widget.onFavoriteChanged(nextValue);
    if (!mounted) return;
    setState(() {
      _favoriteSaving = false;
      if (saved) _isFavorite = nextValue;
    });
  }

  Widget _channelLogo(Channel channel, {required double size}) {
    final source = channel.logoUrl?.trim();
    if (source == null || source.isEmpty) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Text(
          channel.name.characters.first.toUpperCase(),
          style: const TextStyle(
            color: _playerBlue,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
    }
    final url = widget.api.resolveMediaUrl(source);
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          color: Colors.white,
          child: Text(
            channel.name.characters.first.toUpperCase(),
            style: const TextStyle(
              color: _playerBlue,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  Widget _liveBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xCCB60021),
      borderRadius: BorderRadius.circular(13),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TvChapIcon(TvChapIcons.liveDot, color: Color(0xFFFF4E5E), size: 9),
        SizedBox(width: 7),
        Text(
          'EN DIRECT',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  void _showCastMessage() => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('La diffusion Cast n’est pas encore configurée.'),
      ),
    );

  void _toggleFullscreen() {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    setState(() => _showControls = landscape);
    SystemChrome.setPreferredOrientations(
      landscape
          ? const [DeviceOrientation.portraitUp]
          : const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ],
    );
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _showChannelInfo() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF101723),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.channel.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '${widget.channel.country.name} • ${widget.channel.categories.map((category) => category.name).join(', ')}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Text(
              widget.channel.description ?? 'Aucune description disponible.',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
