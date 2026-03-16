import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class MediaPreview extends StatelessWidget {
  final String url;
  final String type; // image, video
  final double? width;
  final double? height;
  final BoxFit fit;
  final VoidCallback? onTap;

  const MediaPreview({super.key, required this.url, this.type = 'image', this.width, this.height, this.fit = BoxFit.cover, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => _openFullScreen(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: type == 'video'
            ? _buildVideoPreview()
            : CachedNetworkImage(
                imageUrl: url,
                width: width,
                height: height,
                fit: fit,
                placeholder: (_, __) => Container(
                  width: width,
                  height: height ?? 200,
                  color: Colors.grey[300],
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, __, ___) => Container(width: width, height: height ?? 200, color: Colors.grey[300], child: const Icon(Icons.broken_image, size: 40)),
              ),
      ),
    );
  }

  Widget _buildVideoPreview() {
    return Stack(
      alignment: Alignment.center,
      children: [
        CachedNetworkImage(imageUrl: url, width: width, height: height ?? 200, fit: fit),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
          child: const Icon(Icons.play_arrow, color: Colors.white, size: 28),
        ),
      ],
    );
  }

  void _openFullScreen(BuildContext context) {
    if (type != 'image') return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(
            child: InteractiveViewer(child: CachedNetworkImage(imageUrl: url)),
          ),
        ),
      ),
    );
  }
}
