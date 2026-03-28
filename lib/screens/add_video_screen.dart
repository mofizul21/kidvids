import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

/// Add Video screen - Support multiple YouTube Shorts URLs at once
class AddVideoScreen extends StatefulWidget {
  const AddVideoScreen({super.key});

  @override
  State<AddVideoScreen> createState() => _AddVideoScreenState();
}

class _AddVideoScreenState extends State<AddVideoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();
  bool _isAdding = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  String? _validateUrls(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter at least one YouTube URL';
    }

    final urls = _parseUrls(value);
    if (urls.isEmpty) {
      return 'No valid URLs found';
    }

    // Validate each URL
    final youtubeRegex = RegExp(
      r'^(https?:\/\/)?(www\.)?(youtube\.com\/shorts\/|youtube\.com\/watch\?v=|youtu\.be\/)[a-zA-Z0-9_-]+',
    );

    for (final url in urls) {
      if (!youtubeRegex.hasMatch(url)) {
        return 'Invalid URL: $url';
      }
    }

    return null;
  }

  List<String> _parseUrls(String input) {
    // Split by comma, newline, or whitespace
    final rawUrls = input.split(RegExp(r'[,\n\r]+'));
    
    // Trim and filter empty strings
    return rawUrls
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList();
  }

  Future<void> _handleAddVideos() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isAdding = true;
    });

    final authProvider = context.read<AuthProvider>();
    final urls = _parseUrls(_urlController.text);
    
    // Remove duplicates from input
    final uniqueUrls = urls.toSet().toList();
    if (uniqueUrls.length < urls.length) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${urls.length - uniqueUrls.length} duplicate URL(s) removed from input'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }

    int successCount = 0;
    int duplicateCount = 0;
    int failCount = 0;

    for (final url in uniqueUrls) {
      final success = await authProvider.addVideo(url);
      if (success) {
        successCount++;
      } else {
        // Check if it's a duplicate error
        if (authProvider.videosError?.contains('already been added') == true) {
          duplicateCount++;
        } else {
          failCount++;
        }
      }
    }

    setState(() {
      _isAdding = false;
    });

    if (mounted) {
      // Show detailed result
      String message;
      Color backgroundColor;
      
      if (successCount > 0 && duplicateCount == 0 && failCount == 0) {
        message = '$successCount video(s) added successfully!';
        backgroundColor = Colors.green;
      } else if (successCount > 0 && duplicateCount > 0 && failCount == 0) {
        message = '$successCount added, $duplicateCount duplicate(s) skipped';
        backgroundColor = Colors.orange;
      } else if (successCount > 0 && failCount > 0) {
        message = '$successCount added, $failCount failed';
        backgroundColor = Colors.orange;
      } else if (duplicateCount > 0 && successCount == 0 && failCount == 0) {
        message = 'All videos already exist in your collection';
        backgroundColor = Colors.blue;
      } else {
        message = 'Failed to add videos';
        backgroundColor = Colors.red;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
          duration: const Duration(seconds: 3),
        ),
      );

      if (successCount > 0 || (duplicateCount > 0 && failCount == 0)) {
        // Navigate back on success or all duplicates
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Add Videos'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.blue,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_circle_outline,
                    size: 64,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 32),

                // Title
                Text(
                  'Add Multiple Videos',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Paste multiple YouTube Shorts URLs separated by commas',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // URL input field
                TextFormField(
                  controller: _urlController,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  maxLines: 8,
                  minLines: 5,
                  decoration: InputDecoration(
                    labelText: 'YouTube URLs',
                    hintText: 'https://www.youtube.com/shorts/...\nhttps://youtu.be/...\nhttps://www.youtube.com/shorts/...',
                    prefixIcon: const Icon(Icons.link),
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.blue, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                  ),
                  validator: _validateUrls,
                ),
                const SizedBox(height: 16),

                // Info box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.info_outline, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text(
                            'How to add multiple videos?',
                            style: TextStyle(
                              color: Colors.blue[900],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Copy multiple YouTube Shorts links and paste them here. Separate URLs with commas (,) or put each on a new line.',
                        style: TextStyle(
                          color: Colors.blue[900],
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue[200]!),
                        ),
                        child: Text(
                          'Example:\nhttps://youtube.com/shorts/abc123,\nhttps://youtu.be/xyz789,\nhttps://youtube.com/shorts/def456',
                          style: TextStyle(
                            color: Colors.blue[900],
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Add button
                ElevatedButton(
                  onPressed: _isAdding ? null : _handleAddVideos,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    minimumSize: const Size(double.infinity, 56),
                  ),
                  child: _isAdding
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add),
                            SizedBox(width: 8),
                            Text(
                              'Add Videos',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 16),

                // Note about minimum videos
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lightbulb_outline, color: Colors.amber[700], size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You need at least 2 videos to start watching',
                          style: TextStyle(
                            color: Colors.amber[900],
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
