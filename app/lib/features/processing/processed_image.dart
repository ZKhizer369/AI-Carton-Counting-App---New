import 'dart:typed_data';

class ProcessedImage {
  const ProcessedImage({
    required this.width,
    required this.height,
    required this.encodedImageBytes,
    required this.normalizedPixels,
  });

  final int width;
  final int height;
  final Uint8List encodedImageBytes;
  final Float32List normalizedPixels;
}
