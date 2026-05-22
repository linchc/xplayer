import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class PlayerScreen extends StatefulWidget {
  final String url;
  final String title;
  final Map<String, String>? headers;

  const PlayerScreen({
    super.key,
    required this.url,
    required this.title,
    this.headers,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final player = Player();
  late final controller = VideoController(player);

  double _playbackSpeed = 1.0;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    await player.open(Media(widget.url, httpHeaders: widget.headers));
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  void _changeSpeed(double speed) {
    setState(() => _playbackSpeed = speed);
    player.setRate(speed);
    Navigator.pop(context);
  }

  void _showSpeedMenu() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('播放速度'),
        actions: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((s) {
          return CupertinoActionSheetAction(
            onPressed: () => _changeSpeed(s),
            isDefaultAction: s == _playbackSpeed,
            child: Text('${s}x'),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
      ),
    );
  }

  void _showSubtitleMenu() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('字幕设置'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _searchOnlineSubtitles();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.cloud_download),
                SizedBox(width: 8),
                Text('在线搜索字幕'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('内嵌字幕: 轨道 1 (中文)'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
      ),
    );
  }

  void _searchOnlineSubtitles() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('正在搜索在线字幕...'), backgroundColor: CupertinoColors.activeBlue),
    );
    // Logic for OpenSubtitles API integration goes here
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Video Layer
          Center(
            child: Video(controller: controller),
          ),

          // 2. Gesture Detector for showing/hiding controls
          GestureDetector(
            onTap: () => setState(() => _showControls = !_showControls),
            behavior: HitTestBehavior.opaque,
            child: const SizedBox.expand(),
          ),

          // 3. Apple Style UI Overlay
          if (_showControls) ...[
            // Top Bar
            Positioned(
              top: 0, left: 0, right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 48, 16, 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withOpacity(0.7), Colors.transparent],
                  ),
                ),
                child: Row(
                  children: [
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      child: const Icon(CupertinoIcons.chevron_left, color: Colors.white, size: 28),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      child: const Icon(CupertinoIcons.chat_bubble_text, color: Colors.white),
                      onPressed: _showSubtitleMenu,
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Bar
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black.withOpacity(0.7), Colors.transparent],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Progress Slider (iOS Style)
                    StreamBuilder<Duration>(
                      stream: player.stream.position,
                      builder: (context, snapshot) {
                        final position = snapshot.data ?? Duration.zero;
                        final duration = player.state.duration;
                        return Column(
                          children: [
                            CupertinoSlider(
                              value: position.inMilliseconds.toDouble(),
                              max: duration.inMilliseconds.toDouble().clamp(1, double.infinity),
                              onChanged: (val) => player.seek(Duration(milliseconds: val.toInt())),
                              activeColor: CupertinoColors.activeBlue,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(_formatDuration(position), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                  Text(_formatDuration(duration), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    // Controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        CupertinoButton(
                          child: const Text('1.0x', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          onPressed: _showSpeedMenu,
                        ),
                        CupertinoButton(
                          child: const Icon(CupertinoIcons.gobackward_15, color: Colors.white, size: 32),
                          onPressed: () => player.seek(player.state.position - const Duration(seconds: 15)),
                        ),
                        StreamBuilder<bool>(
                          stream: player.stream.playing,
                          builder: (context, snapshot) {
                            final playing = snapshot.data ?? false;
                            return CupertinoButton(
                              padding: EdgeInsets.zero,
                              child: Icon(
                                playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                                color: Colors.white, size: 56,
                              ),
                              onPressed: () => player.playOrPause(),
                            );
                          },
                        ),
                        CupertinoButton(
                          child: const Icon(CupertinoIcons.goforward_15, color: Colors.white, size: 32),
                          onPressed: () => player.seek(player.state.position + const Duration(seconds: 15)),
                        ),
                        CupertinoButton(
                          child: const Icon(CupertinoIcons.gear_alt, color: Colors.white),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }
}
