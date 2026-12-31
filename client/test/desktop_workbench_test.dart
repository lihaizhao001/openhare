import 'package:client/screens/desktop_frame.dart';
import 'package:client/screens/sessions/session_sql_results.dart';
import 'package:client/l10n/app_localizations.dart';
import 'package:client/models/sessions.dart';
import 'package:client/services/sessions/sessions.dart';
import 'package:client/widgets/data_grid.dart';
import 'package:client/widgets/split_view.dart';
import 'package:db_driver/db_driver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Column implements BaseQueryColumn {
  @override
  String get name => 'order_id';
  @override
  DataType dataType() => DataType.number;
}

class _Value extends BaseQueryValue {
  final int number;
  _Value(this.number);
  @override
  String getString() => number.toString();
  @override
  List<int> getBytes() => [];
}

void main() {
  test('pane proportions follow startup resize until the user drags the splitter', () {
    final panes = SplitViewController(secondSize: 300, initialSecondRatio: 0.66);
    addTearDown(panes.dispose);
    panes.syncSecondToLayoutTotalSize(505);
    expect(panes.secondSize, 330);
    panes.syncSecondToLayoutTotalSize(805);
    expect(panes.secondSize, 528);
    panes.applyPanSecondDelta(805, 50);
    panes.syncSecondToLayoutTotalSize(905);
    expect(panes.secondSize, 478);
  });

  testWidgets('desktop frame, result filtering, sorting and pagination', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(950, 600);
    addTearDown(tester.view.reset);
    final columns = [_Column()];
    final model = SQLResultDetailModel(
      resultId: const ResultId(sessionId: SessionId(value: 1), value: 1),
      state: SQLExecuteState.done,
      query: 'SELECT order_id FROM orders',
      data: BaseQueryResult(
        '1',
        columns,
        List.generate(105, (i) => QueryResultRow(columns, [_Value(1104 - i)])),
        BigInt.zero,
      ),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => DesktopFrame(
            windowControls: const SizedBox(width: 138),
            child: ResultBrowser(model: model),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [selectedSessionProvider.overrideWithValue(null)],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right).last);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.first_page));
    await tester.pumpAndSettle();
    expect(tester.widget<DataGrid>(find.byType(DataGrid)).rowOffset, 0);
    await tester.tap(find.byIcon(Icons.last_page));
    await tester.pumpAndSettle();
    expect(tester.widget<DataGrid>(find.byType(DataGrid)).rowOffset, 100);
    await tester.enterText(find.byType(TextFormField), '110');
    await tester.pumpAndSettle();
    expect(tester.widget<DataGrid>(find.byType(DataGrid)).controller.columns.first.cells.length, 5);
    await tester.tap(find.text('排序'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('order_id').last);
    await tester.pumpAndSettle();
    expect(tester.widget<DataGrid>(find.byType(DataGrid)).controller.columns.first.cells.first.data, '1100');
    await tester.tap(find.text('结构'));
    await tester.pumpAndSettle();
    expect(find.text('number'), findsOneWidget);
    await tester.tap(find.text('SQL'));
    await tester.pumpAndSettle();
    expect(find.text(model.query!), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_link));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MySQL'));
    await tester.pumpAndSettle();
    expect(find.text('SSL/TLS 模式'), findsWidgets);
  });
}
