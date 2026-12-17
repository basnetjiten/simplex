/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart'
    show BaseCacheManager;
import 'package:shimmer/shimmer.dart';

/// A [CachedNetworkImage] with a shimmer while loading and a small error icon
/// when the image can't be loaded.
///
/// - [placeholderWidget] replaces the loading shimmer with a fixed widget.
/// - [loadingIndicatorWidget] replaces the shimmer but keeps the padding.
/// - [cacheManager] overrides the default cache (for example a custom
///   `CacheManager` config, or a fake one in tests).
class SimplexCachedNetworkImage extends StatelessWidget {
  const SimplexCachedNetworkImage({
    required this.imageUrl,
    super.key,
    this.placeholderWidget,
    this.errorWidget,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.cacheKey,
    this.imageBuilder,
    this.loadingIndicatorWidget,
    this.useOldImageOnUrlChange = false,
    this.shimmerHeight,
    this.shimmerWidth,
    this.shimmerRadius,
    this.memCacheHeight,
    this.memCacheWidth,
    this.cacheManager,
  });

  /// The cache used to load and store the image. Defaults to the package's
  /// shared cache.
  final BaseCacheManager? cacheManager;

  final int? memCacheHeight;

  final int? memCacheWidth;

  //image url to load image
  final String imageUrl;

  final bool useOldImageOnUrlChange;

  //loading widget while image is loading
  final Widget? placeholderWidget;

  //loading widget while image is loading
  final Widget? loadingIndicatorWidget;

  //error widget to show error when image loading failed or invalid image url
  final Widget? errorWidget;

  final double? width;
  final double? height;
  final double? shimmerHeight;
  final double? shimmerWidth;
  final double? shimmerRadius;
  final BoxFit fit;
  final String? cacheKey;
  final Widget Function(BuildContext, ImageProvider<Object>)? imageBuilder;

  @override
  Widget build(BuildContext context) => CachedNetworkImage(
    memCacheHeight: memCacheHeight,
    memCacheWidth: memCacheWidth,
    fadeOutDuration: Duration.zero,
    fadeInDuration: Duration.zero,
    useOldImageOnUrlChange: useOldImageOnUrlChange,
    imageUrl: imageUrl,
    cacheKey: cacheKey,
    width: width,
    height: height,
    fit: fit,
    imageBuilder: imageBuilder,
    cacheManager: cacheManager,
    placeholder: placeholderWidget == null
        ? null
        : (_, _) => placeholderWidget!,
    progressIndicatorBuilder: placeholderWidget != null
        ? null
        : (_, _, _) => Padding(
            padding: const EdgeInsets.all(2),
            child:
                loadingIndicatorWidget ??
                Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    height: shimmerHeight ?? 24,
                    width: shimmerWidth ?? 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.all(
                        Radius.circular(shimmerRadius ?? 2),
                      ),
                    ),
                  ),
                ),
          ),
    errorWidget: (_, _, Object error) =>
        errorWidget ??
        const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: Icon(Icons.error_outline, size: 18),
          ),
        ),
  );
}
