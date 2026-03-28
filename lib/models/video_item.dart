import 'package:cloud_firestore/cloud_firestore.dart';

class VideoItem {
  final String id;
  final String title;
  final String youtubeUrl;
  final String videoId;
  final String? channelName;
  final DateTime? createdAt;

  VideoItem({
    required this.id,
    required this.title,
    required this.youtubeUrl,
    required this.videoId,
    this.channelName,
    this.createdAt,
  });

  /// Create from JSON (for local assets)
  factory VideoItem.fromJson(Map<String, dynamic> json) {
    final url = json['youtubeUrl'] as String;
    return VideoItem(
      id: json['id'] as String,
      title: json['title'] as String,
      youtubeUrl: url,
      videoId: _extractVideoId(url),
      channelName: json['channelName'] as String?,
      createdAt: null,
    );
  }

  /// Create from Firestore document
  factory VideoItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VideoItem(
      id: doc.id,
      title: data['title'] ?? 'My Video',
      youtubeUrl: data['youtubeUrl'] ?? '',
      videoId: data['videoId'] ?? '',
      channelName: data['channelName'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Create with custom title (for fetched titles)
  VideoItem copyWith({
    String? id,
    String? title,
    String? youtubeUrl,
    String? videoId,
    String? channelName,
    DateTime? createdAt,
  }) {
    return VideoItem(
      id: id ?? this.id,
      title: title ?? this.title,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      videoId: videoId ?? this.videoId,
      channelName: channelName ?? this.channelName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'youtubeUrl': youtubeUrl,
      'videoId': videoId,
      'channelName': channelName,
      'createdAt': createdAt ?? DateTime.now(),
    };
  }

  /// Extract video ID from YouTube URL
  static String extractVideoId(String url) {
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

  static String _extractVideoId(String url) => extractVideoId(url);
}
