import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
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
  List<int> _shuffledIndices = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  String? _error;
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
      
      // Load videos with demo titles first
      final videos = videosJson.map((json) => VideoItem.fromJson(json)).toList();
      
      // Fetch real titles in background
      final videosWithRealTitles = await _fetchRealTitles(videos);
      
      // Shuffle indices for random playback
      final indices = List.generate(videosWithRealTitles.length, (i) => i);
      indices.shuffle(Random());

      if (!mounted) return;
      
      setState(() {
        _videos = videosWithRealTitles;
        _shuffledIndices = indices;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<List<VideoItem>> _fetchRealTitles(List<VideoItem> videos) async {
    final updatedVideos = <VideoItem>[];
    
    for (final video in videos) {
      try {
        final url = Uri.parse(
          'https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=${video.videoId}&format=json',
        );
        final response = await http.get(url);

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          updatedVideos.add(video.copyWith(
            title: data['title'] as String? ?? video.title,
            channelName: data['author_name'] as String?,
          ));
        } else {
          updatedVideos.add(video);
        }
      } catch (e) {
        // Keep original if fetch fails
        updatedVideos.add(video);
      }
    }
    
    return updatedVideos;
  }

  void _nextVideo() {
    if (_videos.isEmpty) return;
    if (!mounted) return;
    
    setState(() {
      _currentIndex = (_currentIndex + 1) % _shuffledIndices.length;
    });
  }

  void _previousVideo() {
    if (_videos.isEmpty) return;
    if (!mounted) return;
    
    setState(() {
      _currentIndex = (_currentIndex - 1 + _shuffledIndices.length) % _shuffledIndices.length;
    });
  }

  @override
  void dispose() {
    // Clean up any pending operations
    super.dispose();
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
                  videoItem: _videos[_shuffledIndices[_currentIndex % _shuffledIndices.length]],
                  key: ValueKey(_videos[_shuffledIndices[_currentIndex % _shuffledIndices.length]].id),
                ),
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
  List<int> _shuffledIndices = [];
  int _currentIndex = 0;
  double _startDragY = 0;

  void _shuffleVideos(List<VideoItem> videos) {
    final indices = List.generate(videos.length, (i) => i);
    indices.shuffle(Random());
    if (!mounted) return;
    
    setState(() {
      _shuffledIndices = indices;
      _currentIndex = 0;
    });
  }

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

    // Shuffle videos on first build if not already shuffled
    if (_shuffledIndices.isEmpty) {
      _shuffleVideos(videos);
    }

    // Get the current video index from shuffled list
    final currentVideoIndex = _shuffledIndices.isNotEmpty 
        ? _shuffledIndices[_currentIndex % _shuffledIndices.length]
        : 0;

    return Stack(
      children: [
        GestureDetector(
          onVerticalDragStart: (details) {
            _startDragY = details.globalPosition.dy;
          },
          onVerticalDragEnd: (details) {
            if (!mounted) return;
            
            final dragDistance = details.globalPosition.dy - _startDragY;
            if (dragDistance.abs() > 50) {
              if (dragDistance > 0) {
                // Swipe down - next random video
                setState(() {
                  _currentIndex = (_currentIndex + 1) % _shuffledIndices.length;
                });
              } else {
                // Swipe up - previous random video
                setState(() {
                  _currentIndex = (_currentIndex - 1 + _shuffledIndices.length) % _shuffledIndices.length;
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
                  videoItem: videos[currentVideoIndex],
                  key: ValueKey(videos[currentVideoIndex].id),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}

/// Individual video player widget - YouTube Shorts style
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
  
  // Interaction states (visual only, not functional)
  bool _isLiked = false;
  bool _isDisliked = false;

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
    )..setVolume(100);
    _isInitialized = true;
  }

  @override
  void didUpdateWidget(VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoItem.id != widget.videoItem.id) {
      _controller?.dispose();
      _initializeController();
      if (!mounted) return;
      
      setState(() {
        _isPlaying = true;
        _isLiked = false;
        _isDisliked = false;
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
    if (!mounted) return;
    
    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  void _toggleLike() {
    if (!mounted) return;
    
    setState(() {
      if (_isLiked) {
        _isLiked = false;
      } else {
        _isLiked = true;
        _isDisliked = false;
      }
    });
  }

  void _toggleDislike() {
    if (!mounted) return;
    
    setState(() {
      if (_isDisliked) {
        _isDisliked = false;
      } else {
        _isDisliked = true;
        _isLiked = false;
      }
    });
  }

  void _showComments() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Comments feature coming soon!'),
        backgroundColor: Colors.black87,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showShare() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Share feature coming soon!'),
        backgroundColor: Colors.black87,
        duration: Duration(seconds: 2),
      ),
    );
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
        // Video player
        GestureDetector(
          onTap: _togglePlayPause,
          child: YoutubePlayer(
            controller: _controller!,
            showVideoProgressIndicator: false,
            onReady: () {
              if (_isInitialized) {
                _controller?.play();
                _controller?.setVolume(100);
              }
            },
          ),
        ),
        
        // Play/Pause indicator
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 0,
          child: Center(
            child: AnimatedOpacity(
              opacity: _isPlaying ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 300),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          ),
        ),

        // Right side action buttons (YouTube Shorts style)
        Positioned(
          right: 8,
          bottom: 80,
          child: Column(
            children: [
              // Like button
              _buildActionButton(
                icon: _isLiked ? Icons.thumb_up : Icons.thumb_up_alt_outlined,
                label: 'Like',
                onTap: _toggleLike,
                isFilled: _isLiked,
              ),
              const SizedBox(height: 20),
              
              // Dislike button
              _buildActionButton(
                icon: _isDisliked ? Icons.thumb_down : Icons.thumb_down_alt_outlined,
                label: 'Dislike',
                onTap: _toggleDislike,
                isFilled: _isDisliked,
              ),
              const SizedBox(height: 20),
              
              // Comment button
              _buildActionButton(
                icon: Icons.comment_outlined,
                label: 'Comment',
                onTap: _showComments,
              ),
              const SizedBox(height: 20),
              
              // Share button
              _buildActionButton(
                icon: Icons.share_outlined,
                label: 'Share',
                onTap: _showShare,
              ),
            ],
          ),
        ),

        // Bottom info section (YouTube Shorts style)
        Positioned(
          left: 12,
          right: 80,
          bottom: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Video title
              Text(
                widget.videoItem.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  shadows: [
                    Shadow(
                      color: Colors.black54,
                      blurRadius: 4,
                    ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              
              // Channel info (placeholder or real)
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.videoItem.channelName ?? 'Channel Name',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Subscribe',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isFilled = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isFilled ? Colors.red : Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 4,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
