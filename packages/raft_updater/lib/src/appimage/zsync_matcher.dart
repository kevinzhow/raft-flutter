import 'dart:io';
import 'dart:typed_data';

import 'md4.dart';
import 'zsync_control.dart';

class ZsyncMatch {
  const ZsyncMatch(this.source, this.matchedBlocks);
  final Int64List source;
  final int matchedBlocks;
}

ZsyncMatch matchSeed(
  String seedPath,
  ZsyncControl control, {
  void Function(double fraction)? progress,
}) {
  final file = File(seedPath).openSync();
  try {
    return _Matcher(file, control, progress).run();
  } finally {
    file.closeSync();
  }
}

class _Matcher {
  _Matcher(this._file, this._c, this._progress)
    : _bs = _c.blockSize,
      _cl = _c.checksumBytes,
      _mask = _c.weakMask,
      _fullBlocks = _c.length % _c.blockSize == 0
          ? _c.blockCount
          : _c.blockCount - 1;

  static const int _chunk = 8 << 20;

  final RandomAccessFile _file;
  final ZsyncControl _c;
  final void Function(double fraction)? _progress;
  final int _bs, _cl, _mask, _fullBlocks;
  final Md4 _md4 = Md4();

  late final int _seedLength = _file.lengthSync();
  late final Uint8List _buffer = Uint8List(_chunk + 2 * _bs);
  late final Uint8List _scratch = Uint8List(_bs);
  int _base = 0, _bufferLength = 0;

  late final int _seq = _c.sequenceMatches == 2 && _fullBlocks >= 2 ? 2 : 1;
  late final Int64List _source = Int64List(_c.blockCount)
    ..fillRange(0, _c.blockCount, -1);

  late final int _tableBits = _bits(_fullBlocks * 2);
  late final Int32List _table = Int32List(1 << _tableBits);
  late final int _filterBits = (_tableBits + 6).clamp(16, 27);
  late final Uint8List _filter = Uint8List(1 << (_filterBits - 3));

  static int _bits(int n) {
    var bits = 4;
    while ((1 << bits) < n) {
      bits++;
    }
    return bits;
  }

  static int _hash(int first, int second) =>
      ((first * 0x9E3779B1) ^ (second * 0x85EBCA6B) ^ (first >>> 7)) &
      0xffffffff;

  ZsyncMatch run() {
    if (_fullBlocks == 0 || _seedLength < _seq * _bs) {
      return ZsyncMatch(_source, 0);
    }
    _index();
    _scan();
    return ZsyncMatch(_source, _shareDuplicates());
  }

  int _second(int i) => _seq == 2 ? _c.weak[i + 1] : 0;

  bool _sameStrong(int block, Uint8List other, int offset) {
    final base = block * _cl;
    for (var k = 0; k < _cl; k++) {
      if (_c.strong[base + k] != other[offset + k]) return false;
    }
    return true;
  }

  (int, int) _windowSum(Uint8List data, int offset) {
    var a = 0, b = 0;
    for (var i = 0; i < _bs; i++) {
      a += data[offset + i];
      b += a;
    }
    return (a & 0xffff, b & 0xffff);
  }

  void _index() {
    final last = _seq == 2 ? _fullBlocks - 1 : _fullBlocks;
    final tableMask = (1 << _tableBits) - 1;
    for (var i = 0; i < last; i++) {
      final first = _c.weak[i], second = _second(i);
      final hash = _hash(first, second);
      var slot = hash >>> (32 - _tableBits);
      var duplicate = false;
      while (_table[slot] != 0) {
        final other = _table[slot] - 1;
        if (_c.weak[other] == first &&
            _second(other) == second &&
            _sameStrong(other, _c.strong, i * _cl)) {
          duplicate = true;
          break;
        }
        slot = (slot + 1) & tableMask;
      }
      if (duplicate) continue;
      _table[slot] = i + 1;
      final bit = hash >>> (32 - _filterBits);
      _filter[bit >> 3] |= 1 << (bit & 7);
    }
  }

  int _readInto(Uint8List dst, int at, int want) {
    _file.setPositionSync(at);
    var read = 0;
    while (read < want) {
      final n = _file.readIntoSync(dst, read, want);
      if (n <= 0) break;
      read += n;
    }
    return read;
  }

  void _load(int at) {
    final want = (_seedLength - at) < _buffer.length
        ? _seedLength - at
        : _buffer.length;
    _base = at;
    _bufferLength = _readInto(_buffer, at, want);
  }

  void _scan() {
    final bs = _bs, seq = _seq, mask = _mask, span = _seq * _bs;
    final tableMask = (1 << _tableBits) - 1;
    final buffer = _buffer;
    var x = 0, reports = 0;
    while (x + span <= _seedLength) {
      _load(x);
      if (_bufferLength < span) break;
      var rel = 0;
      var (a1, b1) = _windowSum(buffer, 0);
      var (a2, b2) = seq == 2 ? _windowSum(buffer, bs) : (0, 0);
      var reload = false;
      while (true) {
        final first = ((a1 << 16) | b1) & mask;
        final second = seq == 2 ? ((a2 << 16) | b2) & mask : 0;
        final hash = _hash(first, second);
        final bit = hash >>> (32 - _filterBits);
        if ((_filter[bit >> 3] & (1 << (bit & 7))) != 0) {
          var slot = hash >>> (32 - _tableBits), next = -1;
          while (_table[slot] != 0) {
            final i = _table[slot] - 1;
            if (_c.weak[i] == first &&
                _second(i) == second &&
                _sameStrong(i, _md4.digest(buffer, rel, bs), 0)) {
              next = _claim(i, x);
              break;
            }
            slot = (slot + 1) & tableMask;
          }
          if (next >= 0) {
            x = next;
            reload = true;
            break;
          }
        }
        if (x + span >= _seedLength) {
          x = _seedLength;
          break;
        }
        if (rel + span >= _bufferLength) {
          x += 1;
          reload = true;
          break;
        }
        final out = buffer[rel], into = buffer[rel + bs];
        a1 = (a1 - out + into) & 0xffff;
        b1 = (b1 - bs * out + a1) & 0xffff;
        if (seq == 2) {
          final into2 = buffer[rel + span];
          a2 = (a2 - into + into2) & 0xffff;
          b2 = (b2 - bs * into + a2) & 0xffff;
        }
        rel++;
        x++;
      }
      if (!reload) break;
      if ((++reports & 7) == 0) _progress?.call(x / _seedLength);
    }
    _progress?.call(1);
  }

  int _claim(int i, int at) {
    if (_source[i] < 0) _source[i] = at;
    var block = i + 1, position = at + _bs;
    while (block < _fullBlocks && position + _bs <= _seedLength) {
      final (buf, off) = _window(position);
      final (a, b) = _windowSum(buf, off);
      if ((((a << 16) | b) & _mask) != _c.weak[block]) break;
      if (!_sameStrong(block, _md4.digest(buf, off, _bs), 0)) break;
      if (_source[block] < 0) _source[block] = position;
      block++;
      position += _bs;
    }
    return position;
  }

  (Uint8List, int) _window(int position) {
    final rel = position - _base;
    if (rel >= 0 && rel + _bs <= _bufferLength) return (_buffer, rel);
    _readInto(_scratch, position, _bs);
    return (_scratch, 0);
  }

  int _shareDuplicates() {
    final byContent = <int, List<int>>{};
    int key(int i) {
      final at = i * _cl;
      var tail = 0;
      for (var k = 0; k < _cl && k < 4; k++) {
        tail = (tail << 8) | _c.strong[at + k];
      }
      return (_c.weak[i] << 32) | tail;
    }

    for (var i = 0; i < _fullBlocks; i++) {
      if (_source[i] >= 0) byContent.putIfAbsent(key(i), () => []).add(i);
    }
    var matched = 0;
    for (var i = 0; i < _fullBlocks; i++) {
      if (_source[i] < 0) {
        for (final j in byContent[key(i)] ?? const <int>[]) {
          if (_c.weak[i] == _c.weak[j] && _sameStrong(i, _c.strong, j * _cl)) {
            _source[i] = _source[j];
            break;
          }
        }
      }
      if (_source[i] >= 0) matched++;
    }
    return matched;
  }
}
