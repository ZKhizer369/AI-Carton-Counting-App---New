import 'dart:io';

import 'package:flutter/material.dart';

import '../camera/camera_screen.dart';
import '../processing/box_grid.dart';
import '../processing/grid_validation_result.dart';
import 'detection_overlay.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.imagePath,
    required this.grid,
    required this.validationResult,
  });

  final String imagePath;
  final BoxGrid grid;
  final GridValidationResult validationResult;

  static const String routeName = '/result';

  @override
  Widget build(BuildContext context) {
    final isValid = validationResult.isValid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Result'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: _ResultSummary(
              totalBoxes: grid.totalBoxes,
              isValid: isValid,
              message: validationResult.reason,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        File(imagePath),
                        fit: BoxFit.contain,
                      ),
                      if (isValid)
                        DetectionOverlay(
                          detections: grid.filteredDetections,
                        ),
                    ],
                  ),
                ),
              ),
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
                      onPressed: () {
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
                      onPressed: () {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      child: const Text('Confirm'),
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

class _ResultSummary extends StatelessWidget {
  const _ResultSummary({
    required this.totalBoxes,
    required this.isValid,
    this.message,
  });

  final int totalBoxes;
  final bool isValid;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final statusText = isValid ? 'Valid' : 'Invalid';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Total boxes: $totalBoxes',
          style: Theme.of(context).textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Validation: $statusText',
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        if (message != null) ...[
          const SizedBox(height: 8),
          Text(
            message!,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
