import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/video_item.dart';
import 'auth_service.dart';

/// Video service for Firebase Firestore
/// Handles CRUD operations for user-specific videos
class VideoService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  /// Get videos collection reference for current user
  CollectionReference _getUserVideosCollection() {
    final userId = _authService.currentUser?.uid;
    if (userId == null) {
      throw Exception('User must be logged in to access videos');
    }
    return _firestore.collection('users').doc(userId).collection('videos');
  }

  /// Stream of user's videos
  Stream<List<VideoItem>> get userVideosStream {
    return _getUserVideosCollection()
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => VideoItem.fromFirestore(doc))
          .toList();
    });
  }

  /// Get user's videos count
  Future<int> getVideosCount() async {
    final snapshot = await _getUserVideosCollection().count().get();
    return snapshot.count ?? 0;
  }

  /// Add a new video
  Future<VideoItem> addVideo(String youtubeUrl) async {
    try {
      final videoId = _extractVideoId(youtubeUrl);
      if (videoId.isEmpty) {
        throw Exception('Invalid YouTube URL');
      }

      // Check if video already exists for this user
      final existingVideo = await _findVideoByUrl(youtubeUrl);
      if (existingVideo != null) {
        throw Exception('This video has already been added');
      }

      final docRef = await _getUserVideosCollection().add({
        'youtubeUrl': youtubeUrl,
        'videoId': videoId,
        'title': 'My Video', // Default title, can be auto-generated
        'createdAt': FieldValue.serverTimestamp(),
      });

      return VideoItem(
        id: docRef.id,
        title: 'My Video',
        youtubeUrl: youtubeUrl,
        videoId: videoId,
        createdAt: DateTime.now(),
      );
    } on FirebaseException catch (e) {
      throw Exception('Failed to add video: ${e.message}');
    }
  }

  /// Find a video by URL to check for duplicates
  Future<VideoItem?> _findVideoByUrl(String youtubeUrl) async {
    try {
      final querySnapshot = await _getUserVideosCollection()
          .where('youtubeUrl', isEqualTo: youtubeUrl)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      return VideoItem.fromFirestore(querySnapshot.docs.first);
    } on FirebaseException catch (e) {
      throw Exception('Failed to check for duplicate: ${e.message}');
    }
  }

  /// Delete a video
  Future<void> deleteVideo(String videoId) async {
    try {
      await _getUserVideosCollection().doc(videoId).delete();
    } on FirebaseException catch (e) {
      throw Exception('Failed to delete video: ${e.message}');
    }
  }

  /// Update video title
  Future<void> updateVideoTitle(String videoId, String title) async {
    try {
      await _getUserVideosCollection().doc(videoId).update({
        'title': title,
      });
    } on FirebaseException catch (e) {
      throw Exception('Failed to update video: ${e.message}');
    }
  }

  /// Get a random video from user's collection
  Future<VideoItem?> getRandomVideo() async {
    try {
      final snapshot = await _getUserVideosCollection().get();
      if (snapshot.docs.isEmpty) {
        return null;
      }

      final randomIndex = DateTime.now().millisecondsSinceEpoch % snapshot.docs.length;
      final doc = snapshot.docs[randomIndex];
      return VideoItem.fromFirestore(doc);
    } on FirebaseException catch (e) {
      throw Exception('Failed to get random video: ${e.message}');
    }
  }

  /// Get all user videos as a list (for random playback)
  Future<List<VideoItem>> getAllVideos() async {
    try {
      final snapshot = await _getUserVideosCollection()
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => VideoItem.fromFirestore(doc))
          .toList();
    } on FirebaseException catch (e) {
      throw Exception('Failed to get videos: ${e.message}');
    }
  }

  /// Check if user has minimum required videos (2)
  Future<bool> hasMinimumVideos() async {
    final count = await getVideosCount();
    return count >= 2;
  }

  /// Extract video ID from YouTube URL
  static String _extractVideoId(String url) {
    // Handle multiple URL formats:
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
