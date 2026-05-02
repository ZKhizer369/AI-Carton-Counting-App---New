import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'features/camera/camera_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]).then((_) {
    runApp(const BoxCountingApp());
  });
}

class BoxCountingApp extends StatelessWidget {
  const BoxCountingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Box Counting App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Box Counting App'),
      ),
      body: const SafeArea(
        child: Center(
          child: _StartCaptureButton(),
        ),
      ),
    );
  }
}

class _StartCaptureButton extends StatelessWidget {
  const _StartCaptureButton();

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: CameraScreen.routeName),
            builder: (_) => const CameraScreen(),
          ),
        );
      },
      child: const Text('Start Capture'),
    );
  }
}
