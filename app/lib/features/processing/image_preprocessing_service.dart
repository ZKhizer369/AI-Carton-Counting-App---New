import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;

import 'processed_image.dart';

class ImagePreprocessingService {
  static const int targetSize = 640;

  Future<ProcessedImage> processCapturedImage(String imagePath) async {
    final imageBytes = await File(imagePath).readAsBytes();
    final stopwatch = Stopwatch()..start();
    final processedImage = await compute(_processImageBytesInBackground, imageBytes);
    stopwatch.stop();
    if (kDebugMode) {
      debugPrint('Preprocessing time: ${stopwatch.elapsedMilliseconds} ms');
    }
    return processedImage;
  }

  ProcessedImage processImageBytes(Uint8List imageBytes) {
    final stopwatch = Stopwatch()..start();
    final processedImage = _processImageBytesInBackground(imageBytes);
    stopwatch.stop();
    if (kDebugMode) {
      debugPrint('Preprocessing time: ${stopwatch.elapsedMilliseconds} ms');
    }
    return processedImage;
  }
}

ProcessedImage _processImageBytesInBackground(Uint8List imageBytes) {
  final decodedImage = image.decodeImage(imageBytes);

  if (decodedImage == null) {
    throw const FormatException('Unable to decode captured image.');
  }

  final orientedImage = image.bakeOrientation(decodedImage);
  final scale = math.min(
    ImagePreprocessingService.targetSize / orientedImage.width,
    ImagePreprocessingService.targetSize / orientedImage.height,
  );
  final resizedWidth = (orientedImage.width * scale).round();
  final resizedHeight = (orientedImage.height * scale).round();
  final resizedImage = image.copyResize(
    orientedImage,
    width: resizedWidth,
    height: resizedHeight,
    interpolation: image.Interpolation.linear,
  );
  final paddedImage = image.Image(
    width: ImagePreprocessingService.targetSize,
    height: ImagePreprocessingService.targetSize,
    numChannels: 3,
  );

  image.fill(paddedImage, color: image.ColorRgb8(0, 0, 0));
  image.compositeImage(
    paddedImage,
    resizedImage,
    dstX:
        ((ImagePreprocessingService.targetSize - resizedWidth) / 2).round(),
    dstY:
        ((ImagePreprocessingService.targetSize - resizedHeight) / 2).round(),
  );

  return ProcessedImage(
    width: ImagePreprocessingService.targetSize,
    height: ImagePreprocessingService.targetSize,
    encodedImageBytes: Uint8List.fromList(image.encodeJpg(paddedImage)),
    normalizedPixels: _normalizePixels(paddedImage),
  );
}

Float32List _normalizePixels(image.Image sourceImage) {
  final pixels = Float32List(
    ImagePreprocessingService.targetSize *
        ImagePreprocessingService.targetSize *
        3,
  );
  var pixelIndex = 0;

  for (var y = 0; y < ImagePreprocessingService.targetSize; y += 1) {
    for (var x = 0; x < ImagePreprocessingService.targetSize; x += 1) {
      final pixel = sourceImage.getPixel(x, y);
      pixels[pixelIndex] = pixel.r / 255.0;
      pixels[pixelIndex + 1] = pixel.g / 255.0;
      pixels[pixelIndex + 2] = pixel.b / 255.0;
      pixelIndex += 3;
    }
  }

  return pixels;
}
