import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:organization_app_starter/core/styles/app_colors.dart';

/// Isolated wrapper for video_player + chewie.
/// If either package changes API, only this file changes.
class AppVideoPlayer extends StatefulWidget {
  final String url;
  const AppVideoPlayer({super.key, required this.url});

  @override
  State<AppVideoPlayer> createState() => _AppVideoPlayerState();
}

class _AppVideoPlayerState extends State<AppVideoPlayer> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isError = false;

  /// Bumped on each (re)initialization and on dispose to discard stale loads.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void didUpdateWidget(covariant AppVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _disposeControllers();
      setState(() => _isError = false);
      _initialize();
    }
  }

  @override
  void dispose() {
    _generation++;
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _chewieController?.dispose();
    _chewieController = null;
    _videoController?.dispose();
    _videoController = null;
  }

  Future<void> _initialize() async {
    final generation = ++_generation;
    final uri = Uri.tryParse(widget.url);
    if (uri == null || !uri.hasScheme) {
      setState(() => _isError = true);
      return;
    }

    final controller = VideoPlayerController.networkUrl(uri);
    _videoController = controller;
    try {
      await controller.initialize();
    } catch (e, st) {
      debugPrint('[AppVideoPlayer] init failed: $e\n$st');
      if (mounted && generation == _generation) {
        setState(() => _isError = true);
      }
      return;
    }

    if (!mounted || generation != _generation) return;

    setState(() {
      _chewieController = ChewieController(
        videoPlayerController: controller,
        aspectRatio: controller.value.aspectRatio,
        autoPlay: false,
        looping: false,
        errorBuilder: (context, _) => const Center(
            child: Icon(Icons.error_outline, color: AppColors.white, size: 48)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isError) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          color: AppColors.overlayDark,
          child: const Center(
              child: Icon(Icons.error_outline, color: AppColors.white, size: 48)),
        ),
      );
    }
    final chewie = _chewieController;
    if (chewie != null && chewie.videoPlayerController.value.isInitialized) {
      return AspectRatio(
        aspectRatio: chewie.videoPlayerController.value.aspectRatio,
        child: Chewie(controller: chewie),
      );
    }
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: AppColors.overlayDark,
        child: const Center(child: CircularProgressIndicator(color: AppColors.white)),
      ),
    );
  }
}
