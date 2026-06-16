// services/tflite_service.dart
// Loads the YOLOv8 TFLite model and runs pothole inference on camera frames.

import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/pothole_model.dart';

class TFLiteService {
  static const String _modelPath = 'assets/models/best.tflite';
  static const int _inputSize = 640;
  static const double _confidenceThreshold = 0.25;
  static const double _iouThreshold = 0.45;

  Interpreter? _interpreter;
  bool _isInitialised = false;

  // ── Lifecycle ────────────────────────────────────────
  Future<void> initialise() async {
    if (_isInitialised) return;
    final options = InterpreterOptions()..threads = 2;
    _interpreter = await Interpreter.fromAsset(_modelPath, options: options);
    _isInitialised = true;
  }

  void dispose() {
    _interpreter?.close();
    _isInitialised = false;
  }

  bool get isReady => _isInitialised && _interpreter != null;

  // ── Main inference entry point ───────────────────────
  /// Returns a list of [DetectionResult] for the given [CameraImage].
  Future<List<DetectionResult>> detectPotholes(CameraImage frame) async {
    if (!isReady) return [];

    try {
      final inputTensor = _preprocess(frame);
      if (inputTensor == null) return [];

      final outputShape = _interpreter!.getOutputTensor(0).shape;
      if (outputShape.length != 3) {
        return [];
      }

      final output = List.generate(
        outputShape[0],
        (_) => List.generate(
          outputShape[1],
          (_) => List.filled(outputShape[2], 0.0),
        ),
      );

      _interpreter!.run(inputTensor, output);

      final normalised = _normaliseOutputLayout(output[0]);
      if (normalised == null) {
        return [];
      }

      return _postprocess(normalised, frame.width, frame.height);
    } catch (e) {
      return [];
    }
  }

  // ── Pre-processing ───────────────────────────────────
  List<List<List<List<double>>>>? _preprocess(CameraImage frame) {
    try {
      img.Image? rawImage;

      if (frame.format.group == ImageFormatGroup.yuv420) {
        rawImage = _convertYUV420toImage(frame);
      } else if (frame.format.group == ImageFormatGroup.bgra8888) {
        rawImage = img.Image.fromBytes(
          width: frame.width,
          height: frame.height,
          bytes: frame.planes[0].bytes.buffer,
          order: img.ChannelOrder.bgra,
        );
      } else {
        return null;
      }

      final resized = img.copyResize(
        rawImage,
        width: _inputSize,
        height: _inputSize,
        interpolation: img.Interpolation.linear,
      );

      // Normalise to [0, 1] and reshape to [1, 640, 640, 3]
      return [
        List.generate(_inputSize, (y) {
          return List.generate(_inputSize, (x) {
            final pixel = resized.getPixel(x, y);
            return [
              pixel.r / 255.0,
              pixel.g / 255.0,
              pixel.b / 255.0,
            ];
          });
        })
      ];
    } catch (_) {
      return null;
    }
  }

  // ── Post-processing ──────────────────────────────────
  List<DetectionResult> _postprocess(
    List<List<double>> rawOutput,
    int frameW,
    int frameH,
  ) {
    if (rawOutput.length < 5) {
      return [];
    }

    final candidates = <DetectionResult>[];
    final numDetections = rawOutput[0].length;

    for (int i = 0; i < numDetections; i++) {
      final confidence = _confidenceFor(rawOutput, i);
      if (confidence < _confidenceThreshold) continue;

      final cx = rawOutput[0][i] / _inputSize;
      final cy = rawOutput[1][i] / _inputSize;
      final w = rawOutput[2][i] / _inputSize;
      final h = rawOutput[3][i] / _inputSize;

      // Convert to pixel-space of original frame
      final x1 = ((cx - w / 2) * frameW).clamp(0.0, frameW.toDouble());
      final y1 = ((cy - h / 2) * frameH).clamp(0.0, frameH.toDouble());
      final x2 = ((cx + w / 2) * frameW).clamp(0.0, frameW.toDouble());
      final y2 = ((cy + h / 2) * frameH).clamp(0.0, frameH.toDouble());

      candidates.add(DetectionResult(
        boundingBox: BoundingBox(x1: x1, y1: y1, x2: x2, y2: y2),
        confidence: confidence,
      ));
    }

    return _nonMaxSuppression(candidates);
  }

  List<List<double>>? _normaliseOutputLayout(List<List<double>> rawOutput) {
    if (rawOutput.isEmpty || rawOutput.first.isEmpty) {
      return null;
    }

    final rows = rawOutput.length;
    final cols = rawOutput.first.length;

    // Common YOLO TFLite layouts:
    // [channels, detections] like [5, 8400] or [84, 8400]
    // [detections, channels] like [8400, 5] or [8400, 84]
    if (rows <= 128 && cols > rows) {
      return rawOutput;
    }

    if (cols <= 128 && rows > cols) {
      return List.generate(
        cols,
        (channel) =>
            List.generate(rows, (detection) => rawOutput[detection][channel]),
      );
    }

    return null;
  }

  double _confidenceFor(List<List<double>> rawOutput, int index) {
    if (rawOutput.length == 5) {
      return _normaliseScore(rawOutput[4][index]);
    }

    var best = 0.0;
    for (int channel = 4; channel < rawOutput.length; channel++) {
      final score = _normaliseScore(rawOutput[channel][index]);
      if (score > best) {
        best = score;
      }
    }
    return best;
  }

  double _normaliseScore(double value) {
    if (value >= 0.0 && value <= 1.0) {
      return value;
    }
    return 1.0 / (1.0 + math.exp(-value.clamp(-12.0, 12.0)));
  }

  // ── NMS ──────────────────────────────────────────────
  List<DetectionResult> _nonMaxSuppression(List<DetectionResult> boxes) {
    boxes.sort((a, b) => b.confidence.compareTo(a.confidence));
    final kept = <DetectionResult>[];

    for (final box in boxes) {
      bool suppressed = false;
      for (final keptBox in kept) {
        if (_iou(box.boundingBox, keptBox.boundingBox) > _iouThreshold) {
          suppressed = true;
          break;
        }
      }
      if (!suppressed) kept.add(box);
    }
    return kept;
  }

  double _iou(BoundingBox a, BoundingBox b) {
    final interX1 = a.x1 > b.x1 ? a.x1 : b.x1;
    final interY1 = a.y1 > b.y1 ? a.y1 : b.y1;
    final interX2 = a.x2 < b.x2 ? a.x2 : b.x2;
    final interY2 = a.y2 < b.y2 ? a.y2 : b.y2;

    final interW = interX2 - interX1;
    final interH = interY2 - interY1;
    if (interW <= 0 || interH <= 0) return 0.0;

    final intersection = interW * interH;
    final union = a.area + b.area - intersection;
    return union <= 0 ? 0.0 : intersection / union;
  }

  // ── YUV420 → RGB conversion ──────────────────────────
  img.Image _convertYUV420toImage(CameraImage frame) {
    final width = frame.width;
    final height = frame.height;
    final image = img.Image(width: width, height: height);

    final yPlane = frame.planes[0].bytes;
    final uPlane = frame.planes[1].bytes;
    final vPlane = frame.planes[2].bytes;
    final uvRowStride = frame.planes[1].bytesPerRow;
    final uvPixelStride = frame.planes[1].bytesPerPixel ?? 1;

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final uvIndex = uvPixelStride * (x ~/ 2) + uvRowStride * (y ~/ 2);

        final yVal = yPlane[y * frame.planes[0].bytesPerRow + x];
        final uVal = uPlane[uvIndex];
        final vVal = vPlane[uvIndex];

        final r = (yVal + 1.370705 * (vVal - 128)).clamp(0, 255).toInt();
        final g = (yVal - 0.337633 * (uVal - 128) - 0.698001 * (vVal - 128))
            .clamp(0, 255)
            .toInt();
        final b = (yVal + 1.732446 * (uVal - 128)).clamp(0, 255).toInt();

        image.setPixelRgb(x, y, r, g, b);
      }
    }
    return image;
  }
}

// ── Lightweight result container ─────────────────────
class DetectionResult {
  final BoundingBox boundingBox;
  final double confidence;

  const DetectionResult({
    required this.boundingBox,
    required this.confidence,
  });

  double get area => boundingBox.area;
}
