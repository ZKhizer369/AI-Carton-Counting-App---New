import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../processing/processed_image.dart';
import 'detection.dart';

class DetectionService {
  static const String modelAssetPath = 'assets/models/yolov8_box_detector.tflite';
  static const double confidenceThreshold = 0.25;
  static const double nmsThreshold = 0.45;

  static final DetectionService instance = DetectionService._();
  static Interpreter? _sharedInterpreter;
  static Future<Interpreter?>? _loadFuture;

  DetectionService._();

  factory DetectionService() {
    return instance;
  }

  bool get isModelLoaded => _sharedInterpreter != null;

  Future<void> loadModel() async {
    print('MODEL LOAD INSTANCE: ${identityHashCode(this)}');
    print('INTERPRETER NULL? ${_sharedInterpreter == null}');
    print('BEFORE LOAD');
    _loadFuture ??= _loadSharedInterpreter();
    await _loadFuture;
    print('AFTER LOAD');
    print('INTERPRETER NULL? ${_sharedInterpreter == null}');
  }

  Future<List<Detection>> runInference(ProcessedImage processedImage) async {
    print('RUN INFERENCE INSTANCE: ${identityHashCode(this)}');
    print('INTERPRETER NULL? ${_sharedInterpreter == null}');
    print('BEFORE LOAD');
    final interpreter = await _getInterpreter();
    print('AFTER LOAD');
    print('INTERPRETER NULL? ${interpreter == null}');

    if (interpreter == null) {
      return const [];
    }

    try {
      final stopwatch = Stopwatch()..start();
      final input = _buildInputTensor(processedImage);
      final outputTensors = interpreter.getOutputTensors();
      final outputs = <int, Object>{};

      for (var index = 0; index < outputTensors.length; index += 1) {
        outputs[index] = _createOutputBuffer(outputTensors[index].shape);
      }

      print('BEFORE INFERENCE');
      interpreter.runForMultipleInputs([input], outputs);
      print('AFTER INFERENCE');
      stopwatch.stop();
      if (kDebugMode) {
        debugPrint('Inference time: ${stopwatch.elapsedMilliseconds} ms');
      }

      return _applyNms(_toDetections(outputs.values, processedImage));
    } on Object catch (error) {
      print('INFERENCE ERROR:');
      print(error.toString());
      print('INTERPRETER NULL? ${_sharedInterpreter == null}');
      return const [];
    }
  }

  Future<void> dispose() async {}

  Future<Interpreter?> _getInterpreter() async {
    print('GET INTERPRETER INSTANCE: ${identityHashCode(this)}');
    print('INTERPRETER NULL? ${_sharedInterpreter == null}');
    _loadFuture ??= _loadSharedInterpreter();
    return _loadFuture;
  }

  static Future<Interpreter?> _loadSharedInterpreter() async {
    try {
      print('MODEL LOAD INSTANCE: ${identityHashCode(DetectionService.instance)}');
      print('INTERPRETER NULL? ${_sharedInterpreter == null}');
      print('Attempting to load asset: assets/models/yolov8_box_detector.tflite');
      print('STEP 1: Starting model load...');
      _sharedInterpreter ??= await Interpreter.fromAsset(
        modelAssetPath,
        options: InterpreterOptions()..threads = 2,
      );
      print('STEP 2: Model loaded successfully');
      print('INTERPRETER NULL? ${_sharedInterpreter == null}');
      return _sharedInterpreter;
    } on Object catch (error) {
      print('STEP 3: MODEL LOAD ERROR:');
      print(error.toString());
      _sharedInterpreter = null;
      print('INTERPRETER NULL? ${_sharedInterpreter == null}');
      return null;
    }
  }

  List<List<List<List<double>>>> _buildInputTensor(
    ProcessedImage processedImage,
  ) {
    final pixels = processedImage.normalizedPixels;
    final imageTensor = List.generate(
      processedImage.height,
      (_) => List.generate(
        processedImage.width,
        (_) => List<double>.filled(3, 0),
      ),
    );

    var pixelIndex = 0;

    for (var y = 0; y < processedImage.height; y += 1) {
      for (var x = 0; x < processedImage.width; x += 1) {
        imageTensor[y][x][0] = pixels[pixelIndex];
        imageTensor[y][x][1] = pixels[pixelIndex + 1];
        imageTensor[y][x][2] = pixels[pixelIndex + 2];
        pixelIndex += 3;
      }
    }

    return [imageTensor];
  }

  Object _createOutputBuffer(List<int> shape) {
    if (shape.length == 1) {
      return Float32List(shape[0]);
    }

    if (shape.length == 2) {
      return List.generate(
        shape[0],
        (_) => List<double>.filled(shape[1], 0),
      );
    }

    if (shape.length == 3) {
      return List.generate(
        shape[0],
        (_) => List.generate(
          shape[1],
          (_) => List<double>.filled(shape[2], 0),
        ),
      );
    }

    return List<double>.filled(
      shape.fold<int>(1, (value, element) => value * element),
      0,
    );
  }

  List<Detection> _toDetections(
    Iterable<Object> rawOutputs,
    ProcessedImage processedImage,
  ) {
    final detections = <Detection>[];

    for (final output in rawOutputs) {
      detections.addAll(_readDetectionRows(output, processedImage));
    }

    return detections;
  }

  List<Detection> _readDetectionRows(
    Object output,
    ProcessedImage processedImage,
  ) {
    if (output is List<List<List<double>>>) {
      final outputTensor = output.first;

      if (outputTensor.length < 6 || outputTensor[0].isEmpty) {
        return const [];
      }

      final numDetections = outputTensor[0].length;
      final detections = <Detection>[];

      for (var index = 0; index < numDetections; index += 1) {
        final detection = _candidateToDetection(
          xCenter: outputTensor[0][index],
          yCenter: outputTensor[1][index],
          width: outputTensor[2][index],
          height: outputTensor[3][index],
          confidence: outputTensor[4][index],
          classId: outputTensor[5][index].toInt(),
          processedImage: processedImage,
        );

        if (detection != null) {
          detections.add(detection);
        }
      }

      return detections;
    }

    return const [];
  }

  Detection? _candidateToDetection({
    required double xCenter,
    required double yCenter,
    required double width,
    required double height,
    required double confidence,
    required int classId,
    required ProcessedImage processedImage,
  }) {
    if (confidence <= confidenceThreshold) {
      return null;
    }

    final normalizedXCenter = _normalizeCoordinate(
      xCenter,
      processedImage.width,
    );
    final normalizedYCenter = _normalizeCoordinate(
      yCenter,
      processedImage.height,
    );
    final normalizedWidth = _normalizeCoordinate(width, processedImage.width);
    final normalizedHeight = _normalizeCoordinate(height, processedImage.height);
    final xMin = (normalizedXCenter - normalizedWidth / 2).clamp(0.0, 1.0);
    final yMin = (normalizedYCenter - normalizedHeight / 2).clamp(0.0, 1.0);
    final xMax = (normalizedXCenter + normalizedWidth / 2).clamp(0.0, 1.0);
    final yMax = (normalizedYCenter + normalizedHeight / 2).clamp(0.0, 1.0);

    if (xMax <= xMin || yMax <= yMin) {
      return null;
    }

    return Detection(
      boundingBox: DetectionBox(
        x: xMin,
        y: yMin,
        width: xMax - xMin,
        height: yMax - yMin,
      ),
      confidence: confidence,
      classId: classId,
    );
  }

  Detection? _rowToDetection(
    List<double> row,
    ProcessedImage processedImage,
  ) {
    if (row.length < 5) {
      return null;
    }

    final classScores = row.sublist(4);
    var classId = 0;
    var confidence = classScores.first;

    for (var index = 1; index < classScores.length; index += 1) {
      if (classScores[index] > confidence) {
        confidence = classScores[index];
        classId = index;
      }
    }

    if (confidence < confidenceThreshold) {
      return null;
    }

    final xCenter = _normalizeCoordinate(row[0], processedImage.width);
    final yCenter = _normalizeCoordinate(row[1], processedImage.height);
    final width = _normalizeCoordinate(row[2], processedImage.width);
    final height = _normalizeCoordinate(row[3], processedImage.height);
    final xMin = (xCenter - width / 2).clamp(0.0, 1.0);
    final yMin = (yCenter - height / 2).clamp(0.0, 1.0);
    final xMax = (xCenter + width / 2).clamp(0.0, 1.0);
    final yMax = (yCenter + height / 2).clamp(0.0, 1.0);

    if (xMax <= xMin || yMax <= yMin) {
      return null;
    }

    return Detection(
      boundingBox: DetectionBox(
        x: xMin,
        y: yMin,
        width: xMax - xMin,
        height: yMax - yMin,
      ),
      confidence: confidence,
      classId: classId,
    );
  }

  double _normalizeCoordinate(double value, int axisSize) {
    if (!value.isFinite) {
      return 0;
    }

    if (value > 1) {
      return (value / axisSize).clamp(0.0, 1.0);
    }

    return value.clamp(0.0, 1.0);
  }

  List<Detection> _applyNms(List<Detection> detections) {
    if (detections.length < 2) {
      return detections;
    }

    final sortedDetections = [...detections]
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    final keptDetections = <Detection>[];

    for (final detection in sortedDetections) {
      final shouldKeep = keptDetections.every((keptDetection) {
        return _intersectionOverUnion(detection, keptDetection) < nmsThreshold;
      });

      if (shouldKeep) {
        keptDetections.add(detection);
      }
    }

    return keptDetections;
  }

  double _intersectionOverUnion(Detection a, Detection b) {
    final aBox = a.boundingBox;
    final bBox = b.boundingBox;
    final aRight = aBox.x + aBox.width;
    final aBottom = aBox.y + aBox.height;
    final bRight = bBox.x + bBox.width;
    final bBottom = bBox.y + bBox.height;
    final intersectionLeft = aBox.x > bBox.x ? aBox.x : bBox.x;
    final intersectionTop = aBox.y > bBox.y ? aBox.y : bBox.y;
    final intersectionRight = aRight < bRight ? aRight : bRight;
    final intersectionBottom = aBottom < bBottom ? aBottom : bBottom;
    final intersectionWidth = intersectionRight - intersectionLeft;
    final intersectionHeight = intersectionBottom - intersectionTop;

    if (intersectionWidth <= 0 || intersectionHeight <= 0) {
      return 0;
    }

    final intersectionArea = intersectionWidth * intersectionHeight;
    final unionArea =
        aBox.width * aBox.height + bBox.width * bBox.height - intersectionArea;

    if (unionArea <= 0) {
      return 0;
    }

    return intersectionArea / unionArea;
  }
}
