import 'package:flutter/widgets.dart';

class FillClipper extends CustomClipper<Rect> {
  const FillClipper(this.fraction);
  final double fraction;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, fraction * size.width, size.height);
  @override
  bool shouldReclip(FillClipper oldClipper) => oldClipper.fraction != fraction;
}
