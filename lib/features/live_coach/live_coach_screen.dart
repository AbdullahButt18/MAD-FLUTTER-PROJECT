import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../../core/theme/app_theme.dart';
import '../session_report/summary_screen.dart';
import '../workout_hub/exercise.dart';
import 'jack_counter.dart';
import 'pushup_counter.dart';
import 'rep_counter.dart';
import 'skeleton_painter.dart';
import 'squat_counter.dart';

class LiveCoachScreen extends StatefulWidget {
  final Exercise exercise;
  const LiveCoachScreen({super.key, required this.exercise});

  @override
  State<LiveCoachScreen> createState() => _LiveCoachScreenState();
}

class _LiveCoachScreenState extends State<LiveCoachScreen> {
  CameraController? _controller;
  CameraDescription? _camera;
  List<CameraDescription> _cameras = [];
  bool _switching = false; // true while swapping front <-> back camera
  final _poseDetector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );
  late final RepCounter _counter = _makeCounter();
  final _smoother = PoseSmoother(); // steadies the drawn skeleton
  int _lastCueId = 0; // last live tip that was spoken
  final _tts = FlutterTts();

  Pose? _pose; // the cleaned-up skeleton that is drawn
  bool _personSeen = false; // the model found a person in this frame
  Size? _imageSize;
  InputImageRotation? _rotation;
  bool _busy = false; // true while one frame is being analysed
  bool _finishing = false;
  bool _voiceOn = true;
  bool _announcedReady = false;
  DateTime? _readyAt; // when the coach first saw your starting position
  String? _error;

  RepCounter _makeCounter() {
    switch (widget.exercise.id) {
      case 'pushup':
        return PushupCounter();
      case 'jack':
        return JackCounter();
      default:
        return SquatCounter();
    }
  }

  static const _deviceRotations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  @override
  void initState() {
    super.initState();
    // push-ups: phone lies sideways (landscape) so the whole body fits;
    // squats and jumping jacks: phone stands upright (portrait)
    SystemChrome.setPreferredOrientations(
      widget.exercise.id == 'pushup'
          ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
          : [DeviceOrientation.portraitUp],
    );
    _setupVoice();
    _startCamera();
  }

  Future<void> _setupVoice() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
    } catch (_) {}
  }

  Future<void> _speak(String text) async {
    if (!_voiceOn) return;
    try {
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> _startCamera(
      [CameraLensDirection wanted = CameraLensDirection.front]) async {
    try {
      if (_cameras.isEmpty) _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() => _error = 'No camera found on this device.');
        return;
      }
      final cam = _cameras.firstWhere(
        (c) => c.lensDirection == wanted,
        orElse: () => _cameras.first,
      );
      final controller = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21, // the format ML Kit reads
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _camera = cam;
      setState(() => _controller = controller);
      await controller.startImageStream(_onFrame);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.code == 'CameraAccessDenied'
            ? 'Camera permission was denied. Allow it in your phone settings.'
            : 'Could not open the camera (${e.code}).';
      });
    }
  }

  // swaps between the front and the back camera
  Future<void> _switchCamera() async {
    if (_switching || _finishing || _controller == null) return;
    final goingTo = _camera?.lensDirection == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;

    _switching = true; // _onFrame ignores frames from now on
    final old = _controller;
    setState(() {
      _controller = null; // shows the loading spinner
      _pose = null; // clears the old skeleton
      _personSeen = false;
      _smoother.reset();
    });
    try {
      await old?.stopImageStream();
    } catch (_) {}
    await old?.dispose();
    await _startCamera(goingTo);
    _switching = false;
  }

  // works out how the sideways camera image must be turned to be upright
  InputImageRotation? _rotationFor() {
    final cam = _camera;
    final c = _controller;
    if (cam == null || c == null) return null;
    final sensor = cam.sensorOrientation;
    var comp = _deviceRotations[c.value.deviceOrientation];
    if (comp == null) return null;
    if (cam.lensDirection == CameraLensDirection.front) {
      comp = (sensor + comp) % 360;
    } else {
      comp = (sensor - comp + 360) % 360;
    }
    return InputImageRotationValue.fromRawValue(comp);
  }

  // called for every camera frame
  Future<void> _onFrame(CameraImage image) async {
    if (_busy || _finishing || _switching || !mounted) return; // skip frames while busy
    _busy = true;
    try {
      final rotation = _rotationFor();
      final format = InputImageFormatValue.fromRawValue(image.format.raw);
      if (rotation == null ||
          format != InputImageFormat.nv21 ||
          image.planes.length != 1) {
        return;
      }
      final plane = image.planes.first;
      final input = InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: plane.bytesPerRow,
        ),
      );

      final poses = await _poseDetector.processImage(input);
      if (!mounted || _finishing) return;

      final pose = poses.isEmpty ? null : poses.first;

      // feed the pose to this exercise's counter
      if (pose != null) {
        final repsBefore = _counter.reps;
        _counter.update(pose);

        if (_counter.ready) {
          _readyAt ??= DateTime.now();
          if (!_announcedReady) {
            _announcedReady = true;
            _speak('Ready, go');
          }
        } else {
          _announcedReady = false;
        }

        if (_counter.reps > repsBefore) _onRepDone();

        // a live tip such as "Go lower" or "Keep your body straight"
        if (_counter.cueId != _lastCueId) {
          _lastCueId = _counter.cueId;
          if (_counter.reps == repsBefore) _speak(_counter.feedback);
        }
      }

      // the counters used the raw pose; the screen draws a cleaned-up one
      final shown = pose == null ? null : _smoother.smooth(pose);
      if (pose == null) _smoother.reset();

      setState(() {
        _pose = shown;
        _personSeen = pose != null;
        _imageSize = Size(image.width.toDouble(), image.height.toDouble());
        _rotation = rotation;
      });
    } catch (_) {
      // a bad frame is simply skipped
    } finally {
      _busy = false;
    }
  }

  void _onRepDone() {
    HapticFeedback.mediumImpact();
    _speak(_counter.lastRepGood ? '${_counter.reps}' : _counter.feedback);
  }

  void _finish() {
    if (_finishing) return;
    _finishing = true;
    _tts.stop();
    // the summary screen is designed for portrait
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    final seconds = _readyAt == null
        ? 0
        : DateTime.now().difference(_readyAt!).inSeconds;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryScreen(
          exerciseId: widget.exercise.id,
          exerciseName: widget.exercise.name,
          reps: _counter.reps,
          goodReps: _counter.goodReps,
          seconds: seconds,
        ),
      ),
    );
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _tts.stop();
    _poseDetector.close();
    _controller?.dispose();
    super.dispose();
  }

  Widget _cameraView() {
    final c = _controller;
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Text(_error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16)),
        ),
      );
    }
    if (c == null || !c.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.lime),
      );
    }
    final size = c.value.previewSize!;
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          // the preview size is reported sideways, so swap it in portrait
          width: landscape ? size.width : size.height,
          height: landscape ? size.height : size.width,
          child: Stack(
            children: [
              CameraPreview(c),
              if (_pose != null && _imageSize != null && _rotation != null)
                Positioned.fill(
                  child: CustomPaint(
                    painter: SkeletonPainter(
                      pose: _pose!,
                      imageSize: _imageSize!,
                      rotation: _rotation!,
                      mirror:
                          _camera?.lensDirection == CameraLensDirection.front,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip() {
    final String text;
    final Color dot;
    if (!_personSeen) {
      text = 'Looking for you...';
      dot = Colors.white54;
    } else {
      text = _counter.feedback;
      dot = _counter.warning ? Colors.orangeAccent : AppColors.lime;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.navy.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(text,
                style: const TextStyle(fontSize: 14),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final landscape = media.orientation == Orientation.landscape;
    // in landscape the chip and the panel stay narrow, in the middle
    final sideGap = landscape ? media.size.width * 0.22 : 20.0;
    return Scaffold(
      body: Stack(
        children: [
          _cameraView(),

          // dark fade behind the top bar so the text is always readable
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.navy.withValues(alpha: 0.9),
                    AppColors.navy.withValues(alpha: 0),
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 28),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(widget.exercise.name,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      if (_cameras.length > 1)
                        IconButton(
                          tooltip: 'Switch camera',
                          icon: const Icon(Icons.flip_camera_android),
                          onPressed: _switchCamera,
                        ),
                      IconButton(
                        tooltip: 'Voice coach',
                        icon: Icon(
                            _voiceOn ? Icons.volume_up : Icons.volume_off),
                        onPressed: () =>
                            setState(() => _voiceOn = !_voiceOn),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // status chip
          Positioned(
            left: sideGap,
            right: sideGap,
            bottom: landscape ? 124 : 140,
            child: Center(child: _statusChip()),
          ),

          // bottom panel
          Positioned(
            left: sideGap,
            right: sideGap,
            bottom: landscape ? 12 : 28,
            child: SafeArea(
              top: false,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text('${_counter.reps}',
                            style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                color: AppColors.lime,
                                height: 1)),
                        const Text('reps',
                            style: TextStyle(color: Colors.white60)),
                      ],
                    ),
                    const SizedBox(width: 16),
                    // takes the free space and shrinks its text if needed,
                    // so the row can never overflow (even at 100+ reps)
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(_counter.metricValue,
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold)),
                            Text(_counter.metricLabel,
                                style: const TextStyle(color: Colors.white60)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 104,
                      child: ElevatedButton(
                        onPressed: _finish,
                        child: const Text('Finish'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}