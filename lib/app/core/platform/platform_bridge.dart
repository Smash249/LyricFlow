import 'package:flutter/services.dart';

const bridge = MethodChannel('lyric_flow');

/// Native frames arrive as Float64List. Older hosts may send a generic list.
List<double> spectrumBands(Object? data) {
  if (data is List<double>) return data;
  return (data as List).cast<double>();
}
