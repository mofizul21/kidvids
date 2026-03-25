class VideoItem {
  final String id;
  final String title;
  final String youtubeUrl;
  final String videoId;

  VideoItem({
    required this.id,
    required this.title,
    required this.youtubeUrl,
    required this.videoId,
  });

  factory VideoItem.fromJson(Map<String, dynamic> json) {
    final url = json['youtubeUrl'] as String;
    return VideoItem(
      id: json['id'] as String,
      title: json['title'] as String,
      youtubeUrl: url,
      videoId: _extractVideoId(url),
    );
  }

  static String _extractVideoId(String url) {
    // Handle both full and short URLs
    // https://www.youtube.com/shorts/VIDEO_ID
    // https://youtu.be/VIDEO_ID
    // https://www.youtube.com/watch?v=VIDEO_ID
    final regex = RegExp(
      r'(?:youtube\.com/shorts/|youtube\.com/watch\?v=|youtu\.be/)([a-zA-Z0-9_-]+)',
    );
    final match = regex.firstMatch(url);
    return match?.group(1) ?? '';
  }
}
