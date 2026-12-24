import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

Future<Uint8List?> pickContactPhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 768,
    maxHeight: 768,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  return compute(preparePortrait, await file.readAsBytes());
}

Uint8List preparePortrait(Uint8List bytes) {
  final decoded = img.decodeImage(bytes, frame: 0);
  if (decoded == null) {
    throw const FormatException('Choose a JPEG or PNG photo.');
  }
  final source = img.bakeOrientation(decoded);
  final size = min(512, min(source.width, source.height));
  final square = img.copyResizeCropSquare(
    source,
    size: size,
    interpolation: img.Interpolation.linear,
  );
  // Only sync the cropped pixels. Leave EXIF and location behind.
  final clean = img.Image.fromBytes(
    width: size,
    height: size,
    bytes: square.getBytes(order: img.ChannelOrder.rgb).buffer,
    numChannels: 3,
  );
  return img.encodeJpg(clean, quality: 82);
}
