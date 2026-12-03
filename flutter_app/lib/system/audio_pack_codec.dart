import 'dart:convert';
import 'dart:typed_data';

class PolPackEntry {
  final String key;
  final int offset;
  final int length;

  const PolPackEntry({
    required this.key,
    required this.offset,
    required this.length,
  });

  factory PolPackEntry.fromJson(Map<String, dynamic> json) => PolPackEntry(
        key: (json['key'] as String?) ?? '',
        offset: (json['offset'] as num?)?.toInt() ?? 0,
        length: (json['length'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'offset': offset,
        'length': length,
      };
}

class PolPackHeader {
  final int version;
  final String courseId;
  final String level;
  final String voiceName;
  final int clipCount;
  final int totalPayloadBytes;
  final int payloadStartOffset;
  final List<PolPackEntry> entries;

  const PolPackHeader({
    required this.version,
    required this.courseId,
    required this.level,
    required this.voiceName,
    required this.clipCount,
    required this.totalPayloadBytes,
    required this.payloadStartOffset,
    required this.entries,
  });

  int get expectedTotalFileBytes => payloadStartOffset + totalPayloadBytes;
}

/// Pure-Dart encoder/decoder for Poland's single-file per-level audio pack format (`POLPACK1`).
/// Zero third-party dependencies — works identically on Flutter Web, Android, iOS, and VM tests.
class PolPackCodec {
  PolPackCodec._();

  static const List<int> magicBytes = [0x50, 0x4F, 0x4C, 0x50, 0x41, 0x43, 0x4B, 0x31]; // "POLPACK1"
  static const int prefixLength = 12; // 8-byte magic + 4-byte uint32 BE headerLen

  static Uint8List encode({
    required String courseId,
    required String level,
    required String voiceName,
    required Map<String, Uint8List> clips,
  }) {
    final entries = <PolPackEntry>[];
    var offset = 0;
    for (final entry in clips.entries) {
      entries.add(PolPackEntry(key: entry.key, offset: offset, length: entry.value.length));
      offset += entry.value.length;
    }

    final headerJson = jsonEncode({
      'version': 1,
      'courseId': courseId,
      'level': level,
      'voiceName': voiceName,
      'clipCount': entries.length,
      'totalPayloadBytes': offset,
      'entries': entries.map((e) => e.toJson()).toList(growable: false),
    });
    final headerBytes = Uint8List.fromList(utf8.encode(headerJson));

    final totalLen = prefixLength + headerBytes.length + offset;
    final out = Uint8List(totalLen);
    out.setRange(0, 8, magicBytes);
    final bd = ByteData.sublistView(out, 8, 12);
    bd.setUint32(0, headerBytes.length, Endian.big);
    out.setRange(prefixLength, prefixLength + headerBytes.length, headerBytes);

    var cursor = prefixLength + headerBytes.length;
    for (final bytes in clips.values) {
      out.setRange(cursor, cursor + bytes.length, bytes);
      cursor += bytes.length;
    }
    return out;
  }

  static PolPackHeader? parseHeader(Uint8List bytes) {
    if (bytes.length < prefixLength) return null;
    for (var i = 0; i < 8; i++) {
      if (bytes[i] != magicBytes[i]) return null;
    }
    final bd = ByteData.sublistView(bytes, 8, 12);
    final headerLen = bd.getUint32(0, Endian.big);
    final payloadStart = prefixLength + headerLen;
    if (headerLen <= 0 || payloadStart > bytes.length) return null;

    try {
      final headerStr = utf8.decode(bytes.sublist(prefixLength, payloadStart));
      final map = jsonDecode(headerStr) as Map<String, dynamic>;
      final rawEntries = (map['entries'] as List<dynamic>?) ?? const [];
      final entries = rawEntries
          .whereType<Map<String, dynamic>>()
          .map(PolPackEntry.fromJson)
          .where((e) => e.key.isNotEmpty && e.length > 0)
          .toList(growable: false);

      return PolPackHeader(
        version: (map['version'] as num?)?.toInt() ?? 1,
        courseId: (map['courseId'] as String?) ?? '',
        level: (map['level'] as String?) ?? '',
        voiceName: (map['voiceName'] as String?) ?? '',
        clipCount: (map['clipCount'] as num?)?.toInt() ?? entries.length,
        totalPayloadBytes: (map['totalPayloadBytes'] as num?)?.toInt() ?? 0,
        payloadStartOffset: payloadStart,
        entries: entries,
      );
    } catch (_) {
      return null;
    }
  }

  static Uint8List? sliceEntry(
    Uint8List packBytes,
    PolPackHeader header,
    PolPackEntry entry,
  ) {
    final start = header.payloadStartOffset + entry.offset;
    final end = start + entry.length;
    if (start < header.payloadStartOffset || end > packBytes.length || end <= start) {
      return null;
    }
    return Uint8List.fromList(packBytes.sublist(start, end));
  }

  static Map<String, Uint8List> decodeAll(Uint8List packBytes) {
    final header = parseHeader(packBytes);
    if (header == null) return const {};
    final out = <String, Uint8List>{};
    for (final entry in header.entries) {
      final slice = sliceEntry(packBytes, header, entry);
      if (slice != null) {
        out[entry.key] = slice;
      }
    }
    return out;
  }
}
