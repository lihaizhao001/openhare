import 'package:db_driver/db_driver.dart';
import 'package:test/test.dart';

ConnectValue connection([String? mode]) => ConnectValue(
      name: 'test',
      target: ConnectTarget.network(host: 'db.example.com', port: 3306),
      user: 'user',
      password: 'p@ss',
      desc: '',
      custom: {if (mode != null) MySQLConnection.tlsModeKey: mode},
    );

void main() {
  const prefix = 'user:p@ss@tcp(db.example.com:3306)/';

  test('new MySQL connections prefer TLS', () {
    final mode = connectionMetaMap[DatabaseType.mysql]!.connMeta
        .whereType<CustomMeta>()
        .singleWhere((field) => field.name == MySQLConnection.tlsModeKey);
    expect(mode.defaultValue, 'preferred');
    expect(mode.enumValues, ['preferred', 'skip-verify', 'verify-ca', 'verify', 'disabled']);
    expect(MySQLConnection.buildDsn(connection('preferred')), '$prefix?tls=preferred');
  });

  test('verify-ca requires TLS and requests certificate chain validation', () {
    expect(MySQLConnection.buildDsn(connection('verify-ca')), '$prefix?tls=true&openhareVerifyCA=true');
  });

  test('old connections and disabled mode retain the original DSN', () {
    for (final mode in [null, '', 'disabled']) {
      expect(MySQLConnection.buildDsn(connection(mode)), prefix);
    }
  });

  test('verified TLS is required even without a default database', () {
    expect(MySQLConnection.buildDsn(connection('verify')), '$prefix?tls=true');
  });

  test('switching databases cannot override TLS with a query parameter', () {
    final dsn = MySQLConnection.buildDsn(connection('verify'),
        schema: DatabaseMode(database: 'a/b?tls=false'));
    expect(dsn, '${prefix}a%2Fb%3Ftls%3Dfalse?tls=true');
  });

  test('required mode encrypts without CA settings', () {
    final meta = connection('skip-verify')..custom['database'] = 'demo';
    expect(MySQLConnection.buildDsn(meta), '${prefix}demo?tls=skip-verify');
  });

  test('unknown modes fail instead of silently disabling TLS', () {
    expect(() => MySQLConnection.buildDsn(connection('invalid')),
        throwsFormatException);
  });

  test('CA path and original SSH target survive DSN encoding only in verified mode', () {
    const path = r'D:\数据库\root + a&b.pem';
    final meta = connection('verify')..custom[MySQLConnection.caFileKey] = path;
    final dsn = MySQLConnection.buildDsn(meta, tlsServerName: 'db.example.com');
    expect(Uri.splitQueryString(dsn.split('?').last), {
      'tls': 'true',
      'openhareCA': path,
      'openhareServerName': 'db.example.com',
    });
    meta.custom[MySQLConnection.tlsModeKey] = 'disabled';
    expect(MySQLConnection.buildDsn(meta), prefix);
    meta.custom[MySQLConnection.tlsModeKey] = 'skip-verify';
    expect(MySQLConnection.buildDsn(meta), '$prefix?tls=skip-verify');
  });
}
