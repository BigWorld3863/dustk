import 'dart:io';

import 'package:image/image.dart' as img;

const _canvasSize = 1024;
const _artworkSize = 500;
const _edgeFadeSize = 36;

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Usage: dart run tool/generate_splash_logo.dart '
      '<input.png> <output.png>',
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

  final artwork = img.copyResize(
    source,
    width: _artworkSize,
    height: _artworkSize,
    interpolation: img.Interpolation.linear,
  );
  final splash = img.Image(
    width: _canvasSize,
    height: _canvasSize,
    numChannels: 4,
  );

  const offset = (_canvasSize - _artworkSize) ~/ 2;
  for (var y = 0; y < _artworkSize; y++) {
    for (var x = 0; x < _artworkSize; x++) {
      final edgeDistance = [
        x,
        y,
        _artworkSize - 1 - x,
        _artworkSize - 1 - y,
      ].reduce((a, b) => a < b ? a : b);
      final edgeOpacity = (edgeDistance / _edgeFadeSize).clamp(0.0, 1.0);
      final pixel = artwork.getPixel(x, y);

      splash.setPixelRgba(
        x + offset,
        y + offset,
        pixel.r,
        pixel.g,
        pixel.b,
        pixel.a * edgeOpacity,
      );
    }
  }

  output.parent.createSync(recursive: true);
  output.writeAsBytesSync(img.encodePng(splash, level: 3));
  stdout.writeln('Generated: ${output.path}');
}
