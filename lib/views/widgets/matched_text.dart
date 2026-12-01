import 'package:flutter/widgets.dart';

/// One line of text laid out as wide as the longest of [group]. Inside equally
/// wide scale-down boxes, every text of a group then shrinks to the same size.
class MatchedText extends StatelessWidget {
  final String text;
  final List<String> group;
  final TextStyle style;

  const MatchedText(
    this.text, {
    super.key,
    required this.group,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Invisible: only there to size the box.
        for (final other in group)
          Visibility(
            visible: false,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Text(other, maxLines: 1, style: style),
          ),
        Text(text, maxLines: 1, style: style),
      ],
    );
  }
}
