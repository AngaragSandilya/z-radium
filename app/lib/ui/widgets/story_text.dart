import 'package:flutter/material.dart';

import '../../models/publication.dart';
import '../../models/story.dart';

/// "by Jane Doe & Ravi Kumar", or "by Jane Doe, Ravi Kumar, & Sam Lee" with the
/// serial comma. Names in bold, joiners in regular weight.
class Byline extends StatelessWidget {
  const Byline({super.key, required this.authors, required this.style, this.nameColor, this.maxLines = 2});

  final List<String> authors;
  final TextStyle style;
  final Color? nameColor;

  /// Lines before the byline is cut short; null shows every name.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    if (authors.isEmpty) return const SizedBox.shrink();
    final names = style.copyWith(fontWeight: FontWeight.w600, color: nameColor ?? style.color);
    final spans = <InlineSpan>[const TextSpan(text: 'by ')];
    for (var i = 0; i < authors.length; i++) {
      if (i > 0) spans.add(TextSpan(text: _joiner(i)));
      spans.add(TextSpan(text: authors[i], style: names));
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }

  String _joiner(int index) {
    final isLast = index == authors.length - 1;
    if (!isLast) return ', ';
    return authors.length == 2 ? ' & ' : ', & ';
  }
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_months[local.month - 1]} ${local.year}';
}

/// "Essay · 18 min · 16 Nov 2026", or "Video · 12 min · …" for a deep watch.
String storyMeta(Story story) {
  final parts = <String>[
    if (story.isDeepWatch) 'Video' else if (story.section != null) story.section!,
    if (story.readingMinutes != null) '${story.readingMinutes} min',
    if (story.published != null) formatDate(story.published!),
  ];
  return parts.join(' · ');
}

/// The publisher's own label before a credit: "Photo:", "Video still:", "Photograph by".
final _creditLabel = RegExp(
  r'^\s*(photo(graph)?s?|images?|illustrations?|videos?( still)?|stills?|film|clips?|art(work)?|credits?)'
  r'\s*(:|by\b)\s*',
  caseSensitive: false,
);

/// "Image: <credit>" for a picture or "Clip: <credit>" for a playing film.
///
/// The credit keeps the publisher's wording, without their own label. Returns null
/// when the publisher gives no credit in a recognisable form.
String? mediaCredit(Story story, {required bool showingClip}) {
  final credit = showingClip ? story.clip?.credit : story.image?.credit;
  if (credit == null || credit.trim().isEmpty) return null;
  final text = credit.replaceFirst(_creditLabel, '').trim();
  if (text.isEmpty) return null;
  return '${showingClip ? 'Clip' : 'Image'}: $text';
}

/// "© Aeon, 2026"
String copyrightLine(Story story, Publication publication) {
  final year = (story.published ?? DateTime.now()).toLocal().year;
  return '© ${publication.name}, $year';
}
