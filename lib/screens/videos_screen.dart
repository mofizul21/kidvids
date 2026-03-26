import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../providers/auth_provider.dart';
import '../models/video_item.dart';

/// Sample videos player - plays random videos from local assets
class SampleVideosPlayer extends StatefulWidget {
  const SampleVideosPlayer({super.key});

  @override
  State<SampleVideosPlayer> createState() => _SampleVideosPlayerState();
}

class _SampleVideosPlayerState extends State<SampleVideosPlayer> {
  List<VideoItem> _videos = [];
  bool _isLoading = true;
  String? _error;
  int _currentVideoIndex = 0;
  double _startDragY = 0;

  @override
  void initState() {
    super.initState();
    _loadSampleVideos();
  }

  Future<void> _loadSampleVideos() async {
    try {
      final jsonString = await rootBundle.loadString('assets/videos.json');
      final data = json.decode(jsonString) as Map<String, dynamic>;
      final videosJson = data['sample_videos'] as List<dynamic>;
      final videos = videosJson.map((json) => VideoItem.fromJson(json)).toList();
      
      setState(() {
        _videos = videos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _nextVideo() {
    if (_videos.isEmpty) return;
    setState(() {
      _currentVideoIndex = (_currentVideoIndex + 1) % _videos.length;
    });
  }

  void _previousVideo() {
    if (_videos.isEmpty) return;
    setState(() {
      _currentVideoIndex = (_currentVideoIndex - 1 + _videos.length) % _videos.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    if (_error != null || _videos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Failed to load videos',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'No videos available',
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadSampleVideos,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        GestureDetector(
          onVerticalDragStart: (details) {
            _startDragY = details.globalPosition.dy;
          },
          onVerticalDragEnd: (details) {
            final dragDistance = details.globalPosition.dy - _startDragY;
            if (dragDistance.abs() > 50) {
              if (dragDistance > 0) {
                _nextVideo();
              } else {
                _previousVideo();
              }
            }
          },
          child: Container(
            color: Colors.black,
            child: Center(
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: VideoPlayerWidget(
                  videoItem: _videos[_currentVideoIndex],
                  key: ValueKey(_videos[_currentVideoIndex].id),
                ),
              ),
            ),
          ),
        ),
        
        // Previous button
        Positioned(
          right: 16,
          bottom: 100,
          child: GestureDetector(
            onTap: _previousVideo,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_upward,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
        
        // Next button
        Positioned(
          right: 16,
          bottom: 30,
          child: GestureDetector(
            onTap: _nextVideo,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_downward,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// User videos player - plays random videos from Firebase
class UserVideosPlayer extends StatefulWidget {
  const UserVideosPlayer({super.key});

  @override
  State<UserVideosPlayer> createState() => _UserVideosPlayerState();
}

class _UserVideosPlayerState extends State<UserVideosPlayer> {
  int _currentVideoIndex = 0;
  double _startDragY = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.videosLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    if (authProvider.videosError != null || authProvider.userVideos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 64),
            const SizedBox(height: 16),
            const Text(
              'No videos found',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              authProvider.videosError ?? 'Add videos from Profile',
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      );
    }

    final videos = authProvider.userVideos;

    return Stack(
      children: [
        GestureDetector(
          onVerticalDragStart: (details) {
            _startDragY = details.globalPosition.dy;
          },
          onVerticalDragEnd: (details) {
            final dragDistance = details.globalPosition.dy - _startDragY;
            if (dragDistance.abs() > 50) {
              if (dragDistance > 0) {
                setState(() {
                  _currentVideoIndex = (_currentVideoIndex + 1) % videos.length;
                });
              } else {
                setState(() {
                  _currentVideoIndex = (_currentVideoIndex - 1 + videos.length) % videos.length;
                });
              }
            }
          },
          child: Container(
            color: Colors.black,
            child: Center(
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: VideoPlayerWidget(
                  videoItem: videos[_currentVideoIndex],
                  key: ValueKey(videos[_currentVideoIndex].id),
                ),
              ),
            ),
          ),
        ),
        
        // Previous button
        Positioned(
          right: 16,
          bottom: 100,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _currentVideoIndex = (_currentVideoIndex - 1 + videos.length) % videos.length;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_upward,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
        
        // Next button
        Positioned(
          right: 16,
          bottom: 30,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _currentVideoIndex = (_currentVideoIndex + 1) % videos.length;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_downward,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Individual video player widget
class VideoPlayerWidget extends StatefulWidget {
  final VideoItem videoItem;

  const VideoPlayerWidget({
    super.key,
    required this.videoItem,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  YoutubePlayerController? _controller;
  bool _isPlaying = true;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeController();
  }

  void _initializeController() {
    _controller = YoutubePlayerController(
      initialVideoId: widget.videoItem.videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        loop: true,
        hideControls: true,
        disableDragSeek: true,
        isLive: false,
        controlsVisibleAtStart: false,
        enableCaption: false,
      ),
    )..setVolume(100); // Set volume to maximum
    _isInitialized = true;
  }

  @override
  void didUpdateWidget(VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoItem.id != widget.videoItem.id) {
      // Video changed, dispose old controller and create new one
      _controller?.dispose();
      _initializeController();
      setState(() {
        _isPlaying = true;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    _isInitialized = false;
    super.dispose();
  }

  void _togglePlayPause() {
    if (_controller == null || !_isInitialized) return;
    
    if (_isPlaying) {
      _controller?.pause();
    } else {
      _controller?.play();
    }
    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _controller == null) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: _togglePlayPause,
          child: YoutubePlayer(
            controller: _controller!,
            showVideoProgressIndicator: false,
            onReady: () {
              if (_isInitialized) {
                _controller?.play();
                _controller?.setVolume(100); // Ensure volume is max when ready
              }
            },
          ),
        ),
        // Play/Pause indicator
        Positioned(
          right: 20,
          top: 100,
          child: AnimatedOpacity(
            opacity: _isPlaying ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 300),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
        ),
        // Title overlay at the bottom
        Positioned(
          left: 16,
          right: 16,
          bottom: 50,
          child: Text(
            widget.videoItem.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 4,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
