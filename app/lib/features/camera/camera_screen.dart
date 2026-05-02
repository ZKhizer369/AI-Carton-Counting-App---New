import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'camera_service.dart';
import 'preview_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  static const String routeName = '/camera';

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final CameraService _cameraService = CameraService();
  Future<void>? _initializeCamera;
  bool _hasCaptured = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera = _cameraService.initialize();
  }

  @override
  void dispose() {
    _cameraService.dispose();
    super.dispose();
  }

  Future<void> _captureImage() async {
    if (_hasCaptured) {
      return;
    }

    setState(() {
      _hasCaptured = true;
    });

    try {
      final image = await _cameraService.captureSingleImage();

      if (!mounted) {
        return;
      }

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: PreviewScreen.routeName),
          builder: (_) => PreviewScreen(imagePath: image.path),
        ),
      );
    } on CameraException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _hasCaptured = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.description ?? error.code)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<void>(
        future: _initializeCamera,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !_cameraService.isInitialized) {
            return const _CameraErrorView();
          }

          final controller = _cameraService.controller;

          if (controller == null) {
            return const _CameraErrorView();
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              Center(child: CameraPreview(controller)),
              const _AlignmentOverlay(),
              const _InstructionPanel(),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  minimum: const EdgeInsets.only(bottom: 24),
                  child: _CaptureButton(
                    enabled: !_hasCaptured,
                    onPressed: _captureImage,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AlignmentOverlay extends StatelessWidget {
  const _AlignmentOverlay();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: MediaQuery.sizeOf(context).width * 0.72,
        height: MediaQuery.sizeOf(context).height * 0.58,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 3),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

class _InstructionPanel extends StatelessWidget {
  const _InstructionPanel();

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InstructionText('Stand straight'),
            _InstructionText('Capture full column'),
            _InstructionText('Avoid tilt'),
          ],
        ),
      ),
    );
  }
}

class _InstructionText extends StatelessWidget {
  const _InstructionText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.large(
      onPressed: enabled ? onPressed : null,
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      child: const Icon(Icons.camera_alt),
    );
  }
}

class _CameraErrorView extends StatelessWidget {
  const _CameraErrorView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Camera could not be initialized.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    );
  }
}
