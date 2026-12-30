import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:design/design.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

typedef TakePhoto = Future<Uint8List> Function();

/// Live camera. There is no gallery option, on purpose: photos are evidence.
/// [onReady] gives the shutter, or null while the camera is not usable.
class CameraPane extends StatefulWidget {
  const CameraPane({required this.onReady, super.key});
  final ValueChanged<TakePhoto?> onReady;
  @override
  State<CameraPane> createState() => _CameraPaneState();
}

class _CameraPaneState extends State<CameraPane> with WidgetsBindingObserver {
  CameraController? _controller;
  String? _problem;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system takes the camera away in the background.
    if (state == AppLifecycleState.inactive && _controller != null) {
      final old = _controller;
      setState(() => _controller = null);
      widget.onReady(null);
      unawaited(old?.dispose());
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', null);
      controller = CameraController(
        cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        ),
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted) return unawaited(controller.dispose());
      setState(() {
        _controller = controller;
        _problem = null;
      });
      widget.onReady(
        () async => (await controller!.takePicture()).readAsBytes(),
      );
    } on CameraException catch (error) {
      unawaited(controller?.dispose());
      if (!mounted) return;
      setState(
        () => _problem = error.code.contains('Denied')
            ? context.tr.cameraDenied
            : context.tr.cameraUnavailable,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_problem != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              Text(
                _problem!,
                textAlign: TextAlign.center,
                style: context.text.bodyLarge?.copyWith(color: Brand.white),
              ),
              FilledButton(onPressed: _start, child: Text(context.tr.retry)),
            ],
          ),
        ),
      );
    }
    if (controller == null) {
      return const Center(child: CircularProgressIndicator(color: Brand.lime));
    }
    return Center(child: CameraPreview(controller));
  }
}
