import 'dart:io';

import 'package:image/image.dart' as img;

const _canvasSize = 1024;
const _artworkSize = 820;

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Usage: dart run tool/generate_foreground_icon.dart '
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
  final foreground = img.Image(
    width: _canvasSize,
    height: _canvasSize,
    numChannels: 4,
  );

  const offset = (_canvasSize - _artworkSize) ~/ 2;
  img.compositeImage(foreground, artwork, dstX: offset, dstY: offset);

  output.parent.createSync(recursive: true);
  output.writeAsBytesSync(img.encodePng(foreground, level: 3));
  stdout.writeln('Generated: ${output.path}');
}
