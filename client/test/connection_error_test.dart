import 'package:client/l10n/app_localizations.dart';
import 'package:client/screens/instances/instance_add.dart';
import 'package:client/screens/instances/instance_update.dart';
import 'package:db_driver/db_driver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MySQL defaults apply only to new connections', (tester) async {
    final form = UpdateInstanceController();
    addTearDown(form.dispose);
    final meta = form.getConnectValue();
    const key = MySQLConnection.tlsModeKey;
    expect(meta.custom[key], 'preferred');
    meta.custom.remove(key);
    form.loadFromMeta(meta);
    expect(form.getConnectValue().custom[key], 'disabled');
    for (final mode in ['preferred', 'skip-verify', 'verify-ca', 'verify', 'disabled']) {
      meta.custom[key] = mode;
      form.loadFromMeta(meta);
      expect(form.getConnectValue().custom[key], mode);
    }
  });

  testWidgets('connection error is selectable and copies all lines', (tester) async {
    const error = 'tls: failed to verify certificate\nx509: certificate signed by unknown authority\n3\n4\n5';
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = call.arguments['text'] as String;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: DbInstanceConnectionTestWidget(
          isDatabasePingDoing: false,
          isDatabaseConnectable: false,
          databaseConnectError: error,
          onTestConnection: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.widget<SelectableText>(find.byType(SelectableText)).data, error);
    await tester.tap(find.byIcon(Icons.copy));
    await tester.pump();
    expect(copied, error);
  });
}
