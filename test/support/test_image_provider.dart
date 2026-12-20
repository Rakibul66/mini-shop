import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class TestImageProvider extends ImageProvider<TestImageProvider> {
  TestImageProvider({this.failImmediately = false});

  final bool failImmediately;
  final _frame = Completer<ImageInfo>();

  void fail() => _frame.completeError(StateError('Image failed'));

  @override
  Future<TestImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    TestImageProvider key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    failImmediately
        ? Future<ImageInfo>.error(StateError('Image failed'))
        : _frame.future,
  );
}
