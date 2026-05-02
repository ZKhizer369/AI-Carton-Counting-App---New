import 'dart:math' as math;

import '../detection/detection.dart';
import 'box_grid.dart';

class BoxCountingService {
  static const double confidenceThreshold = 0.25;
  static const double minimumBoxSide = 0.001;
  static const double rowToleranceFactor = 0.5;

  BoxGrid buildGrid(List<Detection> detections) {
    final filteredDetections = _filterDetections(detections);

    if (filteredDetections.isEmpty) {
      return BoxGrid.empty();
    }

    final items = filteredDetections.map(_toGridItem).toList()
      ..sort((a, b) {
        final yCompare = a.centerY.compareTo(b.centerY);
        if (yCompare != 0) {
          return yCompare;
        }

        return a.centerX.compareTo(b.centerX);
      });

    final rowTolerance = _calculateRowTolerance(filteredDetections);
    final rows = <BoxGridRow>[];

    for (final item in items) {
      final rowIndex = rows.indexWhere(
        (row) => (row.centerY - item.centerY).abs() <= rowTolerance,
      );

      if (rowIndex == -1) {
        rows.add(BoxGridRow(items: [item]));
      } else {
        final rowItems = [...rows[rowIndex].items, item]
          ..sort((a, b) => a.centerX.compareTo(b.centerX));
        rows[rowIndex] = BoxGridRow(items: rowItems);
      }
    }

    rows.sort((a, b) => a.centerY.compareTo(b.centerY));

    return BoxGrid(
      filteredDetections: filteredDetections,
      rows: rows,
      estimatedColumns: _estimateColumns(rows),
    );
  }

  List<Detection> _filterDetections(List<Detection> detections) {
    final candidates = <Detection>[];
    final areas = <double>[];

    for (final detection in detections) {
      if (_hasUsableConfidenceAndSize(detection)) {
        candidates.add(detection);
        areas.add(detection.boundingBox.width * detection.boundingBox.height);
      }
    }

    if (candidates.length < 2) {
      return candidates;
    }

    final medianArea = _median(areas);

    if (medianArea <= 0) {
      return candidates;
    }

    return candidates.where((detection) {
      final area = detection.boundingBox.width * detection.boundingBox.height;
      return area >= medianArea * 0.25 && area <= medianArea * 4;
    }).toList();
  }

  bool _hasUsableConfidenceAndSize(Detection detection) {
    final box = detection.boundingBox;

    return detection.confidence >= confidenceThreshold &&
        box.width.isFinite &&
        box.height.isFinite &&
        box.width > minimumBoxSide &&
        box.height > minimumBoxSide;
  }

  BoxGridItem _toGridItem(Detection detection) {
    final box = detection.boundingBox;

    return BoxGridItem(
      detection: detection,
      centerX: box.x + box.width / 2,
      centerY: box.y + box.height / 2,
    );
  }

  double _calculateRowTolerance(List<Detection> detections) {
    final medianHeight = _median(
      detections.map((detection) => detection.boundingBox.height).toList(),
    );

    return math.max(medianHeight * rowToleranceFactor, minimumBoxSide);
  }

  int _estimateColumns(List<BoxGridRow> rows) {
    if (rows.isEmpty) {
      return 0;
    }

    final rowLengths = rows.map((row) => row.items.length).toList()..sort();
    return rowLengths[rowLengths.length ~/ 2];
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
