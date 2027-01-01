// Line-coverage gate for the domain and data layers.
//
// Usage: dart run tool/check_coverage.dart <lcov path> <label> <threshold>
//   e.g. dart run tool/check_coverage.dart coverage/unit_widget.lcov.info \
//          'unit + widget' 90
// <lcov path> is absolute or relative to the project root (not to the working
// directory); <label> is non-empty; <threshold> is a percentage from 0 to 100.
//
// Reads the lcov file (written by `flutter test --coverage --coverage-path`)
// and computes line coverage over every .dart file under
// lib/features/*/domain/ and lib/features/*/data/, found by walking the file
// system. The label names the test tier in the output, so several reports
// from one run cannot be mixed up.
//
// Files missing from the lcov file: no test loaded them, so lcov cannot say
// how many executable lines they have. Such a file is accepted only if it is
// declaration-only, judged after removing comments and string literals:
//   1. it contains no `=>`,
//   2. every `{` outside parentheses opens an `abstract` class, and nothing
//      nests inside it except parameter lists (so no method bodies, enums,
//      map literals, ...),
//   3. no `=` inside such a class outside parentheses (no field initialisers,
//      initialiser lists or redirecting factories),
//   4. every top-level variable is `const` (no `final`, `var` or `late`).
// That admits abstract interfaces and constant lists, which the VM never
// instruments, and rejects anything that could run code. It errs on the side
// of failing: any other missing file fails the gate, whatever the percentage.
//
// A project with no .dart file in those folders yet (a new app) passes, and so
// does one whose files there are all declaration-only. A .dart file in a domain
// or data folder under lib/ but outside a feature's domain, data and
// presentation folders fails: it would never be measured.
//
// Exit codes: 0 pass, 1 below threshold, untested or misplaced code found,
// 2 lcov file missing, 64 bad argument.
import 'dart:io';

const int _lowestShown = 5;

void main(List<String> args) {
  final threshold = args.length == 3 ? double.tryParse(args[2]) : null;
  if (threshold == null ||
      !(threshold >= 0 && threshold <= 100) ||
      args[0].trim().isEmpty ||
      args[1].trim().isEmpty) {
    stderr.writeln(
      'Usage: dart run tool/check_coverage.dart <lcov path> <label> '
      '<threshold>\n'
      '  <lcov path>: absolute, or relative to the project root\n'
      '  <label>: non-empty name of the test tier\n'
      '  <threshold>: a number from 0 to 100',
    );
    exit(64);
  }
  final lcovPath = args[0];
  final label = args[1];

  final root = Directory.fromUri(Platform.script.resolve('..')).absolute;
  _root = root.path.replaceAll(r'\', '/');
  final lcov = File(lcovPath).isAbsolute
      ? File(lcovPath)
      : File('${root.path}/$lcovPath');
  if (!lcov.existsSync()) {
    stderr.writeln(
      '$lcovPath not found. Run `flutter test --coverage '
      '--coverage-path $lcovPath` first.',
    );
    exit(2);
  }

  final hits = _parseLcov(lcov.readAsLinesSync());
  final targets = _targetFiles(root);
  final misplaced = _misplacedFiles(root);
  if (misplaced.isNotEmpty) {
    stderr.writeln(
      'Domain and data code must be under lib/features/<feature>/domain or '
      'lib/features/<feature>/data:',
    );
    for (final path in misplaced) {
      stderr.writeln('  $path');
    }
    stderr.writeln('Coverage gate ($label) FAILED.');
    exit(1);
  }
  if (targets.isEmpty) {
    stdout.writeln('No domain or data code yet ($label): nothing to measure.');
    return;
  }

  var covered = 0;
  var total = 0;
  final perFile = <({String path, int covered, int total})>[];
  final untested = <String>[];
  final declarationOnly = <String>[];

  for (final path in targets) {
    final lines = hits[path];
    if (lines == null) {
      final source = File('${root.path}/$path').readAsStringSync();
      (_isDeclarationOnly(source) ? declarationOnly : untested).add(path);
      continue;
    }
    final fileCovered = lines.values.where((h) => h > 0).length;
    covered += fileCovered;
    total += lines.length;
    perFile.add((path: path, covered: fileCovered, total: lines.length));
  }

  if (total == 0 && untested.isEmpty) {
    stdout.writeln(
      'Line coverage, $label (domain + data): only declarations, nothing to '
      'measure.',
    );
    return;
  }

  final percent = total == 0 ? 0.0 : covered * 100 / total;
  stdout.writeln(
    'Line coverage, $label (domain + data): ${percent.toStringAsFixed(1)}% '
    '($covered/$total lines, ${targets.length} files, threshold '
    '${threshold.toStringAsFixed(1)}%)',
  );

  perFile.sort((a, b) => _ratio(a).compareTo(_ratio(b)));
  if (perFile.isNotEmpty) {
    stdout.writeln('Lowest-covered files:');
    for (final f in perFile.take(_lowestShown)) {
      final p = (_ratio(f) * 100).toStringAsFixed(1).padLeft(5);
      stdout.writeln('  $p%  ${f.covered}/${f.total}  ${f.path}');
    }
  }

  if (declarationOnly.isNotEmpty) {
    stdout.writeln('Not in $lcovPath, declaration-only (no executable code):');
    for (final path in declarationOnly) {
      stdout.writeln('  $path');
    }
  }

  if (untested.isNotEmpty) {
    stderr.writeln(
      'Not in $lcovPath and not declaration-only (left out of the total; '
      'fails the gate whatever the percentage):',
    );
    for (final path in untested) {
      stderr.writeln('  $path');
    }
  }

  if (total == 0 || percent < threshold || untested.isNotEmpty) {
    stderr.writeln('Coverage gate ($label) FAILED.');
    exit(1);
  }
  stdout.writeln('Coverage gate ($label) passed.');
}

double _ratio(({String path, int covered, int total}) f) =>
    f.total == 0 ? 1 : f.covered / f.total;

/// Maps project-relative path (forward slashes) to {line number: hit count}.
Map<String, Map<int, int>> _parseLcov(List<String> lines) {
  final result = <String, Map<int, int>>{};
  Map<int, int>? current;
  for (final line in lines) {
    if (line.startsWith('SF:')) {
      current = result.putIfAbsent(_relative(line.substring(3)), () => {});
    } else if (line.startsWith('DA:') && current != null) {
      final parts = line.substring(3).split(',');
      final number = int.tryParse(parts[0]);
      final count = parts.length > 1 ? int.tryParse(parts[1]) : null;
      if (number == null || count == null) continue;
      final previous = current[number] ?? 0;
      current[number] = count > previous ? count : previous;
    } else if (line == 'end_of_record') {
      current = null;
    }
  }
  return result;
}

/// `D:\app\lib\a.dart` or `lib\a.dart` -> `lib/a.dart` (relative to [_root]).
String _relative(String path) {
  final normalised = path.replaceAll(r'\', '/').replaceAll(RegExp('/+'), '/');
  final root = '$_root/'.replaceAll(RegExp('/+'), '/');
  final isUnderRoot = Platform.isWindows
      ? normalised.toLowerCase().startsWith(root.toLowerCase())
      : normalised.startsWith(root);
  return isUnderRoot ? normalised.substring(root.length) : normalised;
}

/// Project root with forward slashes; set once in [main].
late final String _root;

List<String> _targetFiles(Directory root) {
  final features = Directory('${root.path}/lib/features');
  if (!features.existsSync()) return [];
  final files = <String>[];
  for (final feature in features.listSync().whereType<Directory>()) {
    for (final layer in ['domain', 'data']) {
      final dir = Directory('${feature.path}/$layer');
      if (!dir.existsSync()) continue;
      files.addAll(
        dir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .map((f) => _relative(f.absolute.path)),
      );
    }
  }
  return files..sort();
}

List<String> _misplacedFiles(Directory root) {
  final lib = Directory('${root.path}/lib');
  if (!lib.existsSync()) return [];
  final layer = RegExp('/(domain|data)/');
  final allowed = RegExp('^lib/features/[^/]+/(domain|data|presentation)/');
  return lib
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => _relative(f.absolute.path))
      .where(
        (p) => p.endsWith('.dart') && layer.hasMatch(p) && !allowed.hasMatch(p),
      )
      .toList()
    ..sort();
}

bool _isDeclarationOnly(String source) {
  final code = _stripCommentsAndStrings(source);
  if (code.contains('=>')) return false;

  var depth = 0; // braces, not counting those inside parentheses
  var parens = 0;
  var statementStart = 0;
  for (var i = 0; i < code.length; i++) {
    final char = code[i];
    if (char == '(') {
      parens++;
    } else if (char == ')') {
      parens--;
    } else if (parens > 0) {
      continue; // parameter lists, including named `{...}` ones
    } else if (char == '{') {
      final header = code.substring(statementStart, i);
      if (depth > 0 || !RegExp(r'\babstract\b').hasMatch(header)) return false;
      depth++;
    } else if (char == '}') {
      depth--;
      statementStart = i + 1;
    } else if (char == '=' && depth > 0) {
      return false; // field initialiser, initialiser list or factory
    } else if (char == ';' && depth == 0) {
      final statement = code.substring(statementStart, i).trim();
      if (RegExp(r'^(final|var|late)\b').hasMatch(statement)) return false;
      statementStart = i + 1;
    }
  }
  return true;
}

/// Removes comments and replaces string literals with `''`.
String _stripCommentsAndStrings(String source) {
  final out = StringBuffer();
  var i = 0;
  while (i < source.length) {
    if (source.startsWith('//', i)) {
      final end = source.indexOf('\n', i);
      i = end < 0 ? source.length : end;
    } else if (source.startsWith('/*', i)) {
      final end = source.indexOf('*/', i + 2);
      i = end < 0 ? source.length : end + 2;
    } else if (source[i] == "'" || source[i] == '"') {
      final quote = source.startsWith(source[i] * 3, i)
          ? source[i] * 3
          : source[i];
      final isRaw = i > 0 && source[i - 1] == 'r';
      var j = i + quote.length;
      while (j < source.length && !source.startsWith(quote, j)) {
        j += !isRaw && source[j] == r'\' ? 2 : 1;
      }
      out.write("''");
      i = j + quote.length;
    } else {
      out.write(source[i]);
      i++;
    }
  }
  return out.toString();
}
