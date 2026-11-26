import 'dart:io';

import 'package:flutter/material.dart';

import 'theme.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.borderRadius = 16,
  });

  final String source;
  final double? width;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: HortiColors.lightGreen,
      alignment: Alignment.center,
      child: const Icon(Icons.eco_outlined, color: HortiColors.green, size: 38),
    );

    ImageProvider? provider;
    if (source.startsWith('assets/')) {
      provider = AssetImage(source);
    } else if (source.startsWith('http')) {
      provider = NetworkImage(source);
    } else if (source.isNotEmpty) {
      provider = FileImage(File(source));
    }

    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final image = provider == null
        ? fallback
        : Image(
            image: width != null && height != null
                ? ResizeImage(
                    provider,
                    width: (width! * pixelRatio).ceil(),
                    height: (height! * pixelRatio).ceil(),
                    policy: ResizeImagePolicy.fit,
                  )
                : provider,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => fallback,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: ColoredBox(
        color: Colors.white,
        child: SizedBox(width: width, height: height, child: image),
      ),
    );
  }
}
