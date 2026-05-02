import 'package:camera/camera.dart';

class CameraService {
  CameraController? _controller;
  bool _isCapturing = false;

  CameraController? get controller => _controller;

  bool get isInitialized => _controller?.value.isInitialized ?? false;

  Future<void> initialize() async {
    final cameras = await availableCameras();

    if (cameras.isEmpty) {
      throw CameraException('no_camera', 'No camera available on this device.');
    }

    final selectedCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      selectedCamera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    await controller.initialize();
    _controller = controller;
  }

  Future<XFile> captureSingleImage() async {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) {
      throw CameraException(
        'camera_not_ready',
        'Camera is not initialized.',
      );
    }

    if (_isCapturing) {
      throw CameraException(
        'capture_in_progress',
        'A capture is already in progress.',
      );
    }

    _isCapturing = true;

    try {
      return await controller.takePicture();
    } finally {
      _isCapturing = false;
    }
  }

  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
