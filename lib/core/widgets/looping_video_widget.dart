import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:video_player/video_player.dart';

/// Reusable widget to display a looping video animation from an asset file.
class LoopingVideoWidget extends ConsumerStatefulWidget {
  final String assetPath;
  final double width;
  final double height;
  final Widget? placeholder;
  final BoxFit fit;
  final int activeTabIndex; // Tab index where this video should play

  const LoopingVideoWidget({
    super.key,
    required this.assetPath,
    this.width = 54,
    this.height = 54,
    this.placeholder,
    this.fit = BoxFit.cover,
    this.activeTabIndex = 2, // Default to Stats tab (index 2)
  });

  @override
  ConsumerState<LoopingVideoWidget> createState() => _LoopingVideoWidgetState();
}

class _LoopingVideoWidgetState extends ConsumerState<LoopingVideoWidget> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      final controller = VideoPlayerController.asset(widget.assetPath);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0); // Muted for animation
      await controller.play();
      if (mounted) {
        setState(() {
          _controller = controller;
          _isInitialized = true;
        });
      }
    } catch (_) {
      // In case video initialization fails or running in headless unit tests
      if (mounted) {
        setState(() {
          _isInitialized = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Dengarkan tab aktif: play saat berada di tab yang ditentukan, pause saat di tab lain
    final currentTab = ref.watch(activeTabIndexProvider);
    if (_isInitialized && _controller != null) {
      if (currentTab == widget.activeTabIndex) {
        if (!_controller!.value.isPlaying) {
          _controller!.play();
        }
      } else {
        if (_controller!.value.isPlaying) {
          _controller!.pause();
        }
      }
    }

    if (!_isInitialized || _controller == null) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: widget.placeholder ?? const SizedBox.shrink(),
      );
    }

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.height / 2),
        child: FittedBox(
          fit: widget.fit,
          child: SizedBox(
            width: _controller!.value.size.width > 0 ? _controller!.value.size.width : widget.width,
            height: _controller!.value.size.height > 0 ? _controller!.value.size.height : widget.height,
            child: VideoPlayer(_controller!),
          ),
        ),
      ),
    );
  }
}
