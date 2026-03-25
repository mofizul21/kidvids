import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/video_item.dart';

class VideoService {
  // Change this URL to your hosted JSON file location
  static const String _videosUrl = 'https://mofizul.com/external_files/kidvids.json';

  Future<List<VideoItem>> fetchVideos() async {
    try {
      final response = await http.get(Uri.parse(_videosUrl));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final videosJson = data['videos'] as List<dynamic>;
        return videosJson
            .map((json) => VideoItem.fromJson(json))
            .toList();
      } else {
        throw Exception('Failed to load videos: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching videos: $e');
    }
  }
}
