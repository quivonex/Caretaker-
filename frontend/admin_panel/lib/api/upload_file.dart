import 'dart:typed_data';

/// A file chosen by the user, held in memory so it works on mobile and web.
class UploadFile {
  const UploadFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  int get size => bytes.length;

  @override
  String toString() => '$name (${(size / 1024).toStringAsFixed(0)} KB)';
}
