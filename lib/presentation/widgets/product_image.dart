import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;

  const ProductImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    final Widget Function(BuildContext, Object, StackTrace?) fallbackErrorBuilder = 
      errorBuilder ?? (context, error, stackTrace) {
        return Container(
          width: width,
          height: height,
          color: theme.colorScheme.primary.withOpacity(0.05),
          child: Icon(
            Icons.image_outlined,
            color: theme.colorScheme.primary.withOpacity(0.4),
            size: width != null ? (width! * 0.4).clamp(20.0, 48.0) : 32.0,
          ),
        );
      };

    final cleanUrl = imageUrl.trim();

    if (cleanUrl.isEmpty) {
      return fallbackErrorBuilder(context, 'Empty image path/URL', null);
    }

    if (cleanUrl.startsWith('http://') || 
        cleanUrl.startsWith('https://') || 
        cleanUrl.startsWith('blob:') || 
        cleanUrl.startsWith('data:')) {
      return Image.network(
        cleanUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: fallbackErrorBuilder,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: width,
            height: height,
            color: theme.colorScheme.primary.withOpacity(0.05),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
      );
    } else if (cleanUrl.startsWith('assets/')) {
      return Image.asset(
        cleanUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: fallbackErrorBuilder,
      );
    } else {
      if (kIsWeb) {
        return fallbackErrorBuilder(context, 'Local file path is not supported on Web', null);
      } else {
        return Image.file(
          File(cleanUrl),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: fallbackErrorBuilder,
        );
      }
    }
  }
}
