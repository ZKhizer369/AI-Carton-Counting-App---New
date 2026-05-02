import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../detection/detection_service.dart';
import '../processing/box_counting_service.dart';
import '../processing/grid_validation_service.dart';
import '../processing/image_preprocessing_service.dart';
import '../result/result_screen.dart';
import 'camera_screen.dart';

class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    super.key,
    required this.imagePath,
  });

  static const String routeName = '/preview';

  final String imagePath;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final ImagePreprocessingService _preprocessingService =
      ImagePreprocessingService();
  final DetectionService _detectionService = DetectionService.instance;
  final BoxCountingService _countingService = BoxCountingService();
  final GridValidationService _validationService = GridValidationService();
  bool _isProcessing = false;

  Future<void> _continueToNextStage() async {
    if (_isProcessing) {
      return;
    }

    final pipelineStopwatch = Stopwatch()..start();

    setState(() {
      _isProcessing = true;
    });

    try {
      final processedImage = await _preprocessingService.processCapturedImage(
        widget.imagePath,
      );
      final detections = await _detectionService.runInference(processedImage);
      final isModelLoaded = DetectionService.instance.isModelLoaded;
      print('UI CHECK INSTANCE: ${identityHashCode(DetectionService.instance)}');
      print('UI MODEL LOADED: ${DetectionService.instance.isModelLoaded}');
      print('UI DETECTIONS COUNT: ${detections.length}');
      print('MODEL LOADED: $isModelLoaded');
      print('DETECTIONS COUNT: ${detections.length}');
      final grid = _countingService.buildGrid(detections);
      final validationResult = _validationService.validate(grid);
      pipelineStopwatch.stop();
      if (kDebugMode) {
        debugPrint(
          'Validation result: ${validationResult.isValid ? 'valid' : 'invalid'}'
          '${validationResult.reason == null ? '' : ' - ${validationResult.reason}'}',
        );
      }

      if (!mounted) {
        return;
      }

      if (!validationResult.isValid) {
        print(
          'UI PATH: modelLoaded=$isModelLoaded, detections=${detections.length}',
        );
        String? message;

        if (!isModelLoaded) {
          print('UI PATH SELECTED: model not loaded');
          message = 'MODEL NOT LOADED [NEW_LOGIC_V2]';
        } else if (detections.isEmpty) {
          print('UI PATH SELECTED: no detections');
          message = 'No boxes detected';
        } else {
          print('UI PATH SELECTED: validation failure');
          message = null;
        }

        print('FINAL UI MESSAGE: $message');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message ?? validationResult.reason ?? 'Recapture needed.'),
          ),
        );
        return;
      }

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: ResultScreen.routeName),
          builder: (_) => ResultScreen(
            imagePath: widget.imagePath,
            grid: grid,
            validationResult: validationResult,
          ),
        ),
      );
    } on Object catch (error) {
      pipelineStopwatch.stop();
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to process image. Please retake.'),
        ),
      );
    } finally {
      if (pipelineStopwatch.isRunning) {
        pipelineStopwatch.stop();
      }
      if (kDebugMode) {
        debugPrint(
          'Total pipeline time: ${pipelineStopwatch.elapsedMilliseconds} ms',
        );
      }
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Image.file(
              File(widget.imagePath),
              width: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isProcessing
                          ? null
                          : () {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  settings: const RouteSettings(
                                    name: CameraScreen.routeName,
                                  ),
                                  builder: (_) => const CameraScreen(),
                                ),
                              );
                            },
                      child: const Text('Retake'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _continueToNextStage,
                      child: Text(_isProcessing ? 'Processing' : 'Continue'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
