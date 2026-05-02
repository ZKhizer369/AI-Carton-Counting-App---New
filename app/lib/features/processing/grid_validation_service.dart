import 'dart:math' as math;

import 'box_grid.dart';
import 'grid_validation_result.dart';

class GridValidationService {
  static const int rowLengthTolerance = 1;
  static const double yAxisGroupingTolerance = 0.08;
  static const double alignmentTolerance = 0.04;
  static const double gapThresholdMultiplier = 1.8;
  static const double minimumAverageConfidence = 0.35;

  GridValidationResult validate(BoxGrid grid) {
    if (grid.filteredDetections.isEmpty) {
      return GridValidationResult.invalid(
        'No detections available for validation.',
      );
    }

    final confidenceResult = _validateConfidence(grid);
    if (!confidenceResult.isValid) {
      return confidenceResult;
    }

    if (grid.rows.isEmpty) {
      return GridValidationResult.invalid('Grid could not be formed.');
    }

    final rowLengthResult = _validateRowLengths(grid);
    if (!rowLengthResult.isValid) {
      return rowLengthResult;
    }

    final horizontalAlignmentResult = _validateHorizontalAlignment(grid);
    if (!horizontalAlignmentResult.isValid) {
      return horizontalAlignmentResult;
    }

    final verticalConsistencyResult = _validateVerticalConsistency(grid);
    if (!verticalConsistencyResult.isValid) {
      return verticalConsistencyResult;
    }

    final completenessResult = _validateCompleteness(grid);
    if (!completenessResult.isValid) {
      return completenessResult;
    }

    return GridValidationResult.valid();
  }

  GridValidationResult _validateConfidence(BoxGrid grid) {
    final averageConfidence = grid.filteredDetections.fold<double>(
          0,
          (sum, detection) => sum + detection.confidence,
        ) /
        grid.filteredDetections.length;

    if (averageConfidence < minimumAverageConfidence) {
      return GridValidationResult.invalid(
        'Detection confidence is too low. Recapture needed.',
      );
    }

    return GridValidationResult.valid();
  }

  GridValidationResult _validateRowLengths(BoxGrid grid) {
    final rowLengths = grid.rows.map((row) => row.items.length).toList();
    final minLength = rowLengths.reduce(math.min);
    final maxLength = rowLengths.reduce(math.max);

    if (maxLength - minLength > rowLengthTolerance) {
      return GridValidationResult.invalid(
        'Rows are inconsistent. Recapture needed.',
      );
    }

    return GridValidationResult.valid();
  }

  GridValidationResult _validateHorizontalAlignment(BoxGrid grid) {
    for (final row in grid.rows) {
      if (row.items.length < 2) {
        continue;
      }

      for (final item in row.items) {
        if ((item.centerY - row.centerY).abs() > alignmentTolerance) {
          return GridValidationResult.invalid(
            'Boxes are not horizontally aligned. Recapture needed.',
          );
        }
      }
    }

    return GridValidationResult.valid();
  }

  GridValidationResult _validateVerticalConsistency(BoxGrid grid) {
    if (grid.rows.length < 3) {
      return GridValidationResult.valid();
    }

    final rowCenters = grid.rows.map((row) => row.centerY).toList()..sort();
    final gaps = <double>[];

    for (var index = 1; index < rowCenters.length; index += 1) {
      gaps.add(rowCenters[index] - rowCenters[index - 1]);
    }

    final medianGap = _median(gaps);

    for (final gap in gaps) {
      if ((gap - medianGap).abs() > yAxisGroupingTolerance) {
        return GridValidationResult.invalid(
          'Rows are not vertically consistent. Recapture needed.',
        );
      }
    }

    return GridValidationResult.valid();
  }

  GridValidationResult _validateCompleteness(BoxGrid grid) {
    for (final row in grid.rows) {
      if (row.items.length < 3) {
        continue;
      }

      final sortedItems = [...row.items]
        ..sort((a, b) => a.centerX.compareTo(b.centerX));
      final gaps = <double>[];

      for (var index = 1; index < sortedItems.length; index += 1) {
        gaps.add(sortedItems[index].centerX - sortedItems[index - 1].centerX);
      }

      final medianGap = _median(gaps);

      if (medianGap <= 0) {
        continue;
      }

      for (final gap in gaps) {
        if (gap > medianGap * gapThresholdMultiplier) {
          return GridValidationResult.invalid(
            'A gap was detected in the box layout. Recapture needed.',
          );
        }
      }
    }

    return GridValidationResult.valid();
  }

  double _median(List<double> values) {
    if (values.isEmpty) {
      return 0;
    }

    final sortedValues = [...values]..sort();
    final middleIndex = sortedValues.length ~/ 2;

    if (sortedValues.length.isOdd) {
      return sortedValues[middleIndex];
    }

    return (sortedValues[middleIndex - 1] + sortedValues[middleIndex]) / 2;
  }
}
