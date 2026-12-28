import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:file/file.dart';

/// What goes wrong with the disk.
enum DiskFault { none, writeFails, writeStopsHalfway, hangs, deleteFails }

/// A file system whose [folder], and everything in it, misbehaves as [fault]
/// says. [folder] may also be a single file.
class FaultyFileSystem extends ForwardingFileSystem {
  FaultyFileSystem(super.delegate, {required this.folder});

  final String folder;
  DiskFault fault = DiskFault.none;

  /// With [DiskFault.hangs], only writing hangs; looking and listing work.
  bool onlyWritesHang = false;

  /// A file that is listed but gone by the time its size is asked for.
  String? vanished;

  final List<void Function()> _hung = [];

  /// Lets every operation that hung so far run now, as a slow disk does when
  /// it comes back.
  void releaseHung() {
    final hung = List.of(_hung);
    _hung.clear();
    for (final release in hung) {
      release();
    }
  }

  @override
  File file(dynamic path) => _FaultyFile(this, delegate.file(path));

  @override
  Directory directory(dynamic path) =>
      _FaultyDirectory(this, delegate.directory(path));

  DiskFault _faultAt(String target) =>
      path.equals(folder, target) || path.isWithin(folder, target)
      ? fault
      : DiskFault.none;

  Future<T> _async<T>(
    String target,
    Future<T> Function() operation, {
    bool writes = false,
  }) {
    if (_faultAt(target) != DiskFault.hangs || (onlyWritesHang && !writes)) {
      return Future.sync(operation);
    }
    final completer = Completer<T>();
    _hung.add(() => completer.complete(Future.sync(operation)));
    return completer.future;
  }

  void _checkWrite(String target) {
    if (_faultAt(target) == DiskFault.writeFails) {
      throw FileSystemException('Cannot write', target);
    }
  }

  void _checkDelete(String target) {
    if (_faultAt(target) == DiskFault.deleteFails) {
      throw FileSystemException('Cannot delete', target);
    }
  }
}

abstract class _FaultyEntity<
  T extends FileSystemEntity,
  D extends io.FileSystemEntity
>
    extends ForwardingFileSystemEntity<T, D> {
  _FaultyEntity(this.fileSystem, this.delegate);

  @override
  final FaultyFileSystem fileSystem;

  @override
  final D delegate;

  @override
  File wrapFile(io.File delegate) => _FaultyFile(fileSystem, delegate as File);

  @override
  Directory wrapDirectory(io.Directory delegate) =>
      _FaultyDirectory(fileSystem, delegate as Directory);

  @override
  Link wrapLink(io.Link delegate) => delegate as Link;

  @override
  Future<bool> exists() => fileSystem._async(path, delegate.exists);

  @override
  Future<io.FileStat> stat() => fileSystem._async(path, delegate.stat);

  @override
  Future<T> delete({bool recursive = false}) =>
      fileSystem._async(path, () async {
        deleteSync(recursive: recursive);
        return this as T;
      });

  @override
  void deleteSync({bool recursive = false}) {
    fileSystem._checkDelete(path);
    delegate.deleteSync(recursive: recursive);
  }
}

class _FaultyFile extends _FaultyEntity<File, io.File> with ForwardingFile {
  _FaultyFile(super.fileSystem, super.delegate);

  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) =>
      fileSystem._async(path, () async {
        createSync(recursive: recursive);
        return this;
      });

  @override
  void createSync({bool recursive = false, bool exclusive = false}) {
    fileSystem._checkWrite(path);
    delegate.createSync(recursive: recursive);
  }

  @override
  Future<int> length() => fileSystem._async(path, () {
    if (path == fileSystem.vanished) {
      throw FileSystemException('No such file', path);
    }
    return delegate.length();
  });

  @override
  Future<Uint8List> readAsBytes() =>
      fileSystem._async(path, delegate.readAsBytes);

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) =>
      fileSystem._async(path, () async {
        if (mode != FileMode.read) fileSystem._checkWrite(path);
        return await delegate.open(mode: mode);
      });

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) => fileSystem._async(path, writes: true, () async {
    writeAsBytesSync(bytes, mode: mode, flush: flush);
    return this;
  });

  @override
  void writeAsBytesSync(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) {
    fileSystem._checkWrite(path);
    if (fileSystem._faultAt(path) == DiskFault.writeStopsHalfway) {
      delegate.writeAsBytesSync(
        bytes.sublist(0, bytes.length ~/ 2),
        mode: mode,
      );
      throw FileSystemException('Wrote only half', path);
    }
    delegate.writeAsBytesSync(bytes, mode: mode, flush: flush);
  }

  @override
  Future<File> writeAsString(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) => writeAsBytes(encoding.encode(contents), mode: mode, flush: flush);

  @override
  void writeAsStringSync(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) => writeAsBytesSync(encoding.encode(contents), mode: mode, flush: flush);
}

class _FaultyDirectory extends _FaultyEntity<Directory, io.Directory>
    with ForwardingDirectory<Directory> {
  _FaultyDirectory(super.fileSystem, super.delegate);

  @override
  Future<Directory> create({bool recursive = false}) =>
      fileSystem._async(path, () async {
        createSync(recursive: recursive);
        return this;
      });

  @override
  void createSync({bool recursive = false}) {
    fileSystem._checkWrite(path);
    delegate.createSync(recursive: recursive);
  }

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => Stream.fromFuture(
    fileSystem._async(
      path,
      () async => listSync(recursive: recursive, followLinks: followLinks),
    ),
  ).expand((entities) => entities);

  @override
  Directory childDirectory(String basename) =>
      fileSystem.directory(fileSystem.path.join(path, basename));

  @override
  File childFile(String basename) =>
      fileSystem.file(fileSystem.path.join(path, basename));

  @override
  Link childLink(String basename) =>
      fileSystem.link(fileSystem.path.join(path, basename));
}
