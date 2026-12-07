import 'dart:io';
import 'dart:math' as math;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Result of on-device passport face validation & auto-crop preparation.
class PassportValidationResult {
  final bool isValid;
  final String? errorMessage;
  final File? croppedFile;

  const PassportValidationResult.success(this.croppedFile)
      : isValid = true,
        errorMessage = null;

  const PassportValidationResult.failure(this.errorMessage)
      : isValid = false,
        croppedFile = null;
}

/// On-device passport-style human face validator using Google ML Kit Face Detection.
///
/// Enforces all 9 rules from `docs/PROFILE_AVATAR_SPEC.md`:
/// 1. Face count == 1
/// 2. Head pitch (X) within ±15°
/// 3. Head yaw (Y) within ±15°
/// 4. Head roll (Z) within ±12°
/// 5. Face width between 25% and 75% of image width
/// 6. Face bounding box has >= 5% margin from all 4 image edges
/// 7. Both eyes open probability >= 0.4 (when returned)
/// 8. Minimum image resolution >= 300x300
/// 9. Face crop mean luma between 45 and 230 (0–255)
///
/// When valid, auto-crops to a 1:1 square centered on the face (1.7x bbox
/// expansion clamped to image bounds) and exports as an 800x800 JPEG (85% quality).
class PassportFaceValidator {
  const PassportFaceValidator._();

  static const int _minDimension = 300;
  static const int _exportSize = 800;
  static const int _jpegQuality = 85;

  static Future<PassportValidationResult> validateAndPrepare(
    File rawFile,
  ) async {
    File? uprightTempFile;
    final detector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        enableClassification: true,
        enableLandmarks: true,
        minFaceSize: 0.2,
      ),
    );

    try {
      final rawBytes = await rawFile.readAsBytes();
      final decoded = img.decodeImage(rawBytes);
      if (decoded == null) {
        return const PassportValidationResult.failure(
          'Could not read the selected image. Please choose a valid photo.',
        );
      }

      // Normalize EXIF orientation so ML Kit & cropping operate on upright pixels
      final upright = img.bakeOrientation(decoded);
      final imgW = upright.width;
      final imgH = upright.height;

      // Rule 8: Minimum resolution
      if (imgW < _minDimension || imgH < _minDimension) {
        return const PassportValidationResult.failure(
          'Photo resolution is too low. Please take a clearer photo.',
        );
      }

      // Write upright image to temp file for ML Kit InputImage
      final tempDir = await getTemporaryDirectory();
      final ts = DateTime.now().millisecondsSinceEpoch;
      uprightTempFile = File(p.join(tempDir.path, 'avatar_upright_$ts.jpg'));
      await uprightTempFile.writeAsBytes(
        img.encodeJpg(upright, quality: 92),
        flush: true,
      );

      final inputImage = InputImage.fromFilePath(uprightTempFile.path);
      final faces = await detector.processImage(inputImage);

      // Rule 1: Face count == 1
      if (faces.isEmpty) {
        return const PassportValidationResult.failure(
          'No face detected. Please take a clear photo of your face.',
        );
      }
      if (faces.length > 1) {
        return const PassportValidationResult.failure(
          'Multiple faces detected. Only your face should be in the photo.',
        );
      }

      final face = faces.first;

      // Rule 2: Head pitch (up/down)
      final pitch = face.headEulerAngleX;
      if (pitch != null && pitch.abs() > 15.0) {
        return const PassportValidationResult.failure(
          "Look straight ahead — don't tilt your chin up or down.",
        );
      }

      // Rule 3: Head yaw (left/right)
      final yaw = face.headEulerAngleY;
      if (yaw != null && yaw.abs() > 15.0) {
        return const PassportValidationResult.failure(
          "Face the camera directly — don't turn your head sideways.",
        );
      }

      // Rule 4: Head roll (tilt)
      final roll = face.headEulerAngleZ;
      if (roll != null && roll.abs() > 12.0) {
        return const PassportValidationResult.failure(
          'Keep your head straight and upright.',
        );
      }

      // Rule 5: Face size (25% .. 75% of image width)
      final box = face.boundingBox;
      final widthRatio = box.width / imgW;
      if (widthRatio < 0.25) {
        return const PassportValidationResult.failure(
          'Move closer to the camera.',
        );
      }
      if (widthRatio > 0.75) {
        return const PassportValidationResult.failure(
          'Move slightly further back.',
        );
      }

      // Rule 6: Not cut off (>= 5% margin from all 4 edges)
      final marginX = imgW * 0.05;
      final marginY = imgH * 0.05;
      if (box.left < marginX ||
          box.top < marginY ||
          box.right > imgW - marginX ||
          box.bottom > imgH - marginY) {
        return const PassportValidationResult.failure(
          'Center your entire face inside the frame.',
        );
      }

      // Rule 7: Eyes open (if probability returned)
      final leftEye = face.leftEyeOpenProbability;
      final rightEye = face.rightEyeOpenProbability;
      if ((leftEye != null && leftEye < 0.4) ||
          (rightEye != null && rightEye < 0.4)) {
        return const PassportValidationResult.failure(
          'Please keep both eyes open and clearly visible.',
        );
      }

      // Rule 9: Lighting (mean luma of face crop between 45 and 230)
      final meanLuma = _computeFaceMeanLuma(upright, box);
      if (meanLuma < 45.0) {
        return const PassportValidationResult.failure(
          'Too dark — move to a brighter area.',
        );
      }
      if (meanLuma > 230.0) {
        return const PassportValidationResult.failure(
          'Too bright / overexposed — reduce glare.',
        );
      }

      // Auto-crop 1:1 passport square centered on face (1.7x bbox expansion)
      final maxSide = math.max(box.width, box.height);
      final targetSide = math.min(
        math.min(imgW, imgH).toDouble(),
        maxSide * 1.7,
      );
      final sideInt =
          targetSide.round().clamp(_minDimension, math.min(imgW, imgH)).toInt();
      final cx = box.left + box.width / 2.0;
      // Slight upward shift so passport headroom & shoulders frame naturally
      final cy = box.top + box.height * 0.46;

      final cropX = (cx - sideInt / 2.0).round().clamp(0, imgW - sideInt).toInt();
      final cropY = (cy - sideInt / 2.0).round().clamp(0, imgH - sideInt).toInt();

      final cropped = img.copyCrop(
        upright,
        x: cropX,
        y: cropY,
        width: sideInt,
        height: sideInt,
      );

      final resized = sideInt > _exportSize
          ? img.copyResize(
              cropped,
              width: _exportSize,
              height: _exportSize,
              interpolation: img.Interpolation.linear,
            )
          : cropped;

      final outFile = File(p.join(tempDir.path, 'avatar_passport_$ts.jpg'));
      await outFile.writeAsBytes(
        img.encodeJpg(resized, quality: _jpegQuality),
        flush: true,
      );

      return PassportValidationResult.success(outFile);
    } catch (e) {
      return const PassportValidationResult.failure(
        'Unable to validate photo. Please try again with a clear face photo.',
      );
    } finally {
      await detector.close();
      if (uprightTempFile != null) {
        try {
          if (await uprightTempFile.exists()) {
            await uprightTempFile.delete();
          }
        } catch (_) {}
      }
    }
  }

  static double _computeFaceMeanLuma(img.Image image, dynamic box) {
    final x0 = (box.left as num).floor().clamp(0, image.width - 1).toInt();
    final y0 = (box.top as num).floor().clamp(0, image.height - 1).toInt();
    final x1 = (box.right as num).ceil().clamp(x0 + 1, image.width).toInt();
    final y1 = (box.bottom as num).ceil().clamp(y0 + 1, image.height).toInt();

    // Sample every 4th pixel for speed on high-res photos
    double sum = 0;
    int count = 0;
    for (int y = y0; y < y1; y += 4) {
      for (int x = x0; x < x1; x += 4) {
        final px = image.getPixel(x, y);
        // ITU-R BT.601 luma
        sum += 0.299 * px.r + 0.587 * px.g + 0.114 * px.b;
        count++;
      }
    }
    return count == 0 ? 128.0 : sum / count;
  }
}
