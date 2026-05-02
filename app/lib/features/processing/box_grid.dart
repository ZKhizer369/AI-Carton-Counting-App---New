import '../detection/detection.dart';

class BoxGrid {
  const BoxGrid({
    required this.filteredDetections,
    required this.rows,
    required this.estimatedColumns,
  });

  factory BoxGrid.empty() {
    return const BoxGrid(
      filteredDetections: [],
      rows: [],
      estimatedColumns: 0,
    );
  }

  final List<Detection> filteredDetections;
  final List<BoxGridRow> rows;
  final int estimatedColumns;

  int get rowCount => rows.length;

  int get totalBoxes => filteredDetections.length;
}

class BoxGridRow {
  const BoxGridRow({
    required this.items,
  });

  final List<BoxGridItem> items;

  double get centerY {
    if (items.isEmpty) {
      return 0;
    }

    final total = items.fold<double>(
      0,
      (sum, item) => sum + item.centerY,
    );

    return total / items.length;
  }
}

class BoxGridItem {
  const BoxGridItem({
    required this.detection,
    required this.centerX,
    required this.centerY,
  });

  final Detection detection;
  final double centerX;
  final double centerY;
}
