import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../models/publication.dart';

/// A publication's logo, or its monogram until a logo is available.
class PublicationBadge extends StatelessWidget {
  const PublicationBadge({super.key, required this.publication, this.size = 52});

  final Publication publication;
  final double size;

  @override
  Widget build(BuildContext context) {
    final monogram = Container(
      color: publication.badgeColor,
      alignment: Alignment.center,
      child: Text(
        publication.monogram,
        style: TextStyle(fontFamily: 'InstrumentSerif', fontSize: size * 0.58, color: Colors.white, height: 1),
      ),
    );
    final logo = publication.logo;
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: logo == null
            ? monogram
            : CachedNetworkImage(imageUrl: logo, fit: BoxFit.cover, errorWidget: (_, __, ___) => monogram),
      ),
    );
  }
}
