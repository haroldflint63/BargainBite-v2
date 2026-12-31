import 'dart:convert';
import 'dart:typed_data';

/// A real picture of one red pixel, with [blocks] after its first two bytes.
Uint8List jpeg({List<(int marker, String text)> blocks = const []}) =>
    Uint8List.fromList([
      ..._pixel.take(2),
      for (final (marker, text) in blocks) ...[
        ...[0xFF, marker, text.length + 2 >> 8, text.length + 2 & 0xFF],
        ...latin1.encode(text),
      ],
      ..._pixel.skip(2),
    ]);

final _pixel = base64Decode(
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDABsSFBcUERsXFhceHBsgKEIrKCUlKFE6PTBCYFVl'
    'ZF9VXVtqeJmBanGQc1tdhbWGkJ6jq62rZ4C8ybqmx5moq6T/2wBDARweHigjKE4rK06kbl1u'
    'pKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKSkpKT/wAAR'
    'CAABAAEDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAX/xAAUEAEAAAAAAAAAAAAA'
    'AAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAAAwX/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oA'
    'DAMBAAIRAxEAPwCeAJbf/9k=');
