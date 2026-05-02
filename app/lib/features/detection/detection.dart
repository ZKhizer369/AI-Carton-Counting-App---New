class Detection {
  const Detection({
    required this.boundingBox,
    required this.confidence,
    this.classId,
  });

  final DetectionBox boundingBox;
  final double confidence;
  final int? classId;
}

class DetectionBox {
  const DetectionBox({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double width;
  final double height;
}
