import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/app_theme.dart';

class NetworkImageBox extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const NetworkImageBox({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      child: CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, _) => Shimmer.fromColors(
          baseColor: rr.surfaceAlt,
          highlightColor: rr.divider,
          child: Container(
            width: width,
            height: height,
            color: rr.surfaceAlt,
          ),
        ),
        errorWidget: (_, _, _) => Container(
          width: width,
          height: height,
          color: rr.surfaceAlt,
          child: Icon(Icons.image_not_supported_outlined, color: rr.textMuted),
        ),
      ),
    );
  }
}
