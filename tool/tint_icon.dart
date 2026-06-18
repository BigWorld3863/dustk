import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Usage: dart run tool/tint_icon.dart <input.png> <output.png>',
    );
    exitCode = 64;
    return;
  }

  final input = File(args[0]);
  final output = File(args[1]);
  final source = img.decodePng(input.readAsBytesSync());

  if (source == null) {
    throw StateError('Unable to decode PNG: ${input.path}');
  }

  final tinted = img.Image(
    width: source.width,
    height: source.height,
    numChannels: 4,
  );

  const targetRed = 0x7C;
  const targetGreen = 0xFF;
  const targetBlue = 0x5B;
  const backgroundRed = 0x03;
  const backgroundGreen = 0x08;
  const backgroundBlue = 0x04;
  const colorFilterOpacity = 0.92;
  const widgetOpacity = 0.96;

  for (var y = 0; y < source.height; y++) {
    for (var x = 0; x < source.width; x++) {
      final pixel = source.getPixel(x, y);
      final foregroundOpacity =
          (pixel.a / 255) * colorFilterOpacity * widgetOpacity;
      final inverseOpacity = 1 - foregroundOpacity;

      tinted.setPixelRgba(
        x,
        y,
        targetRed * (pixel.r / 255) * foregroundOpacity +
            backgroundRed * inverseOpacity,
        targetGreen * (pixel.g / 255) * foregroundOpacity +
            backgroundGreen * inverseOpacity,
        targetBlue * (pixel.b / 255) * foregroundOpacity +
            backgroundBlue * inverseOpacity,
        255,
      );
    }
  }

  output.parent.createSync(recursive: true);
  output.writeAsBytesSync(img.encodePng(tinted));
  stdout.writeln('Generated: ${output.path}');
}
