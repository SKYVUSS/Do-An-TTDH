import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../utils/constants.dart';

/// Widget phát video trailer phim sử dụng media_kit
/// Hỗ trợ: Windows, macOS, Linux, Android, iOS
class VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;
  final String title;

  const VideoPlayerWidget({
    Key? key,
    required this.videoUrl,
    required this.title,
  }) : super(key: key);

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  late final Player _player;
  late final VideoController _controller;
  bool _isLoading = true;
  String? _error;

  /// Địa chỉ server media (giống MovieImage)
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:8888';
    }
    // Windows, macOS, Linux desktop dùng localhost
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      return 'http://localhost:8888';
    }
    // iOS Simulator cũng dùng localhost
    if (Platform.isIOS) {
      return 'http://localhost:8888';
    }
    // Android Emulator dùng 10.0.2.2 để truy cập localhost của máy host
    return 'http://10.0.2.2:8888';
  }

  @override
  void initState() {
    super.initState();
    _player = Player();
    _controller = VideoController(_player);
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      final videoUrl =
          '$baseUrl/${Uri.encodeComponent(widget.videoUrl).replaceAll('%2F', '/')}';
      debugPrint('Loading video: $videoUrl');

      await _player.open(Media(videoUrl));

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error initializing video: $e');
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          widget.title,
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator(
                color: AppColors.secondary,
              )
            : _error != null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 60,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Không thể phát video',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  )
                : Video(
                    controller: _controller,
                    controls: MaterialVideoControls,
                  ),
      ),
    );
  }
}
