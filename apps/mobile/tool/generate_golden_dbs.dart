// @summary Tool that writes frozen golden databases for every schema version; refuses to overwrite unless --force is passed.
// SG:ENG-27 — golden databases are generated once per schema version and then frozen in the repository.
// SG:PRF-05 — migration tests run against these frozen files.
import 'dart:io';

import 'package:sargoshi/data/sg_database_migrations.dart';

import '../test/support/sg_golden_database.dart';

void main(List<String> args) {
  final force = args.contains('--force');
  for (final version in sgGoldenSchemaVersions) {
    final path = sgGoldenDatabasePath(version);
    final file = File(path);
    if (file.existsSync() && !force) {
      stdout.writeln('golden schema v$version exists, kept frozen: $path');
      continue;
    }
    createGoldenDatabase(path: path, version: version);
    stdout.writeln('wrote golden schema v$version: $path');
  }
}
