import 'package:client/screens/desktop_frame.dart';
import 'package:client/models/sessions.dart';
import 'package:client/services/sessions/session_conn.dart';
import 'package:client/services/sessions/session_drawer.dart';
import 'package:client/services/sessions/session_sql_result.dart';
import 'package:client/widgets/const.dart';
import 'package:client/widgets/data_grid.dart';
import 'package:client/widgets/loading.dart';
import 'package:db_driver/db_driver.dart';
import 'package:flutter/material.dart';
import 'package:client/widgets/tab_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:client/l10n/app_localizations.dart';
import 'package:client/widgets/divider.dart';
import 'package:client/services/sessions/session_controller.dart';

class SqlResultTables extends ConsumerWidget {
  const SqlResultTables({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    SessionSQLResultsModel? model = ref.watch(selectedSQLResultTabProvider);
    CommonTabStyle style = CommonTabStyle(
      maxWidth: 132,
      minWidth: 90,
      labelAlign: TextAlign.center,
      color: Theme.of(context).colorScheme.surfaceContainerLow, // sql result tab 的背景色
      selectedColor: Theme.of(context).colorScheme.surfaceContainerLowest, // sql result tab 的选中颜色
      hoverColor: Theme.of(context).colorScheme.surfaceContainer, // sql result tab 的鼠标移入色
    );

    Widget tab = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (model == null || model.results.isEmpty)
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                width: 100,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLowest,
                  border: Border(bottom: BorderSide(width: 2, color: Theme.of(context).colorScheme.primary)),
                ),
                child: Text(
                  desktopLabel(context, '结果', 'Results'),
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          )
        else
          Expanded(
            child: CommonTabBar(
              height: 36,
              tabStyle: style,
              onReorder: (oldIndex, newIndex) {
                final sqlResultsServices = ref.read(sQLResultsServicesProvider.notifier);

                sqlResultsServices.reorderSQLResult(model.sessionId, oldIndex, newIndex);
              },
              tabs: [
                for (var i = 0; i < model.results.length; i++)
                  CommonTabWrap(
                    label: "${desktopLabel(context, '结果', 'Result')} ${model.results[i].resultId.value}",
                    selected: model.results[i] == model.selected,
                    onTap: () {
                      final sqlResultsServices = ref.read(sQLResultsServicesProvider.notifier);

                      sqlResultsServices.selectSQLResult(model.results[i].resultId);
                    },
                    onDeleted: () {
                      final sqlResultsServices = ref.read(sQLResultsServicesProvider.notifier);
                      sqlResultsServices.deleteSQLResult(model.results[i].resultId);
                    },
                    avatar: (model.results[i] != model.selected && model.results[i].state == SQLExecuteState.init)
                        ? const Loading.small()
                        : const Icon(
                            size: kIconSizeSmall,
                            Icons.grid_on,
                          ),
                  ),
              ],
            ),
          ),
        if (model?.selected != null) const _ResultStats(),
        ValueListenableBuilder<bool>(
          valueListenable: ref.watch(selectedSessionControllerProvider).expandResults,
          builder: (context, full, _) => IconButton(
            tooltip: full
                ? desktopLabel(context, '返回编辑器', 'Show editor')
                : desktopLabel(context, '展开结果', 'Expand results'),
            icon: Icon(full ? Icons.fullscreen_exit : Icons.fullscreen, size: 19),
            onPressed: () => ref.read(selectedSessionControllerProvider).expandResults.value = !full,
          ),
        ),
      ],
    );

    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                alignment: Alignment.centerLeft,
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                height: 36,
                child: tab,
              ),
              const PixelDivider(),
              const Expanded(child: SqlResultTable()),
            ],
          ),
        ),
      ],
    );
  }
}

class SqlResultTable extends ConsumerWidget {
  const SqlResultTable({super.key});

  List<DataGridColumn> buildColumns(
    BuildContext context,
    List<BaseQueryColumn> columns,
    List<QueryResultRow> rows,
  ) {
    List<DataGridColumn> result = [];
    for (int i = 0; i < columns.length; i++) {
      final column = columns[i];
      result.add(
        DataGridColumn.autoSize(
          context: context,
          name: column.name,
          dataType: column.dataType(),
          dataAlignment: column.dataType() == DataType.number ? Alignment.centerRight : Alignment.centerLeft,
          cells: <DataGridCell>[
            for (int j = 0; j < rows.length; j++)
              DataGridCell(
                data: rows[j].values[i].getSummary() ?? '',
              ),
          ],
        ),
      );
    }
    return result;
  }

  Widget buildEmptyBody(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.table_chart_outlined, size: 36, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 10),
          Text(
            AppLocalizations.of(context)!.display_msg_no_data,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant), // 没有数据时显示的文字颜色
          ),
        ],
      ),
    );
  }

  Widget buildSuccessBody(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle,
            size: 48,
            color: Theme.of(context).colorScheme.primaryContainer, // SQL执行成功图标颜色
          ),
          const SizedBox(height: kSpacingSmall),
          Text(AppLocalizations.of(context)!.display_msg_execution_success),
        ],
      ),
    );
  }

  Widget buildErrorBody(BuildContext context, SQLResultDetailModel model) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kSpacingLarge, kSpacingSmall, kSpacingLarge, kSpacingSmall),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error,
              size: 48,
              color: Theme.of(context).colorScheme.errorContainer, // SQL执行错误时图标颜色
            ),
            const SizedBox(height: kSpacingMedium),
            Flexible(
              child: SingleChildScrollView(
                child: SelectableText([model.error, model.query].whereType<String>().join('\n')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildCancelBody(BuildContext context, SQLResultDetailModel model) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kSpacingLarge, kSpacingSmall, kSpacingLarge, kSpacingSmall),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error,
              size: 48,
              color: const Color.fromARGB(255, 241, 192, 84), // todo: 颜色统一放, 目前和 explain 按钮使用同样颜色
            ),
            const SizedBox(height: kSpacingMedium),
            Text(
              l10n.display_msg_execution_cancelled,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildWaitingBody(BuildContext context, WidgetRef ref, SQLResultDetailModel model) {
    final ConnId? connId = model.connId;
    final bool canKill = connId != null && model.canKill;

    return Container(
      alignment: Alignment.topLeft,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Loading.large(),
            if (canKill) ...[
              const SizedBox(height: kSpacingMedium),
              FilledButton(
                onPressed: () async {
                  await ref.read(sessionConnsServicesProvider.notifier).killQuery(connId);
                },
                child: Text(AppLocalizations.of(context)!.cancel),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(selectedSQLResultProvider);
    if (model == null) {
      return buildEmptyBody(context);
    }
    if (model.state == SQLExecuteState.done) {
      // 非查询语句没有返回值，此时展示空页面
      if (model.data!.columns.isEmpty) {
        return buildSuccessBody(context);
      }
      return ResultBrowser(key: ObjectKey(model.data!), model: model);
    } else if (model.state == SQLExecuteState.error) {
      return buildErrorBody(context, model);
    } else if (model.state == SQLExecuteState.cancel) {
      return buildCancelBody(context, model);
    } else {
      return buildWaitingBody(context, ref, model);
    }
  }
}

class _ResultStats extends ConsumerWidget {
  const _ResultStats();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(selectedSQLResultProvider);
    if (r?.data == null) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle, size: 15, color: Colors.green),
        const SizedBox(width: 5),
        Text(
          '${r!.data!.rows.length} ${desktopLabel(context, "行", "rows")} · ${r.executeTime?.inMilliseconds ?? 0} ms',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class ResultBrowser extends ConsumerStatefulWidget {
  const ResultBrowser({super.key, required this.model});
  final SQLResultDetailModel model;
  @override
  ConsumerState<ResultBrowser> createState() => _ResultBrowserState();
}

class _ResultBrowserState extends ConsumerState<ResultBrowser> {
  int page = 0;
  int size = 100;
  int? sort;
  bool descending = false;
  String filter = '';
  List<QueryResultRow>? filtered;
  DataGridController? grid;
  int section = 0;
  List<QueryResultRow> get records {
    if (filtered != null) return filtered!;
    final rows = widget.model.data!.rows;
    if (filter.isEmpty && sort == null) return rows;
    final matches = rows
        .where((row) => filter.isEmpty || row.values.any((v) => v.getString()?.toLowerCase().contains(filter) ?? false))
        .toList();
    final index = sort;
    if (index != null) {
      final numeric = widget.model.data!.columns[index].dataType() == DataType.number;
      matches.sort((a, b) {
        final x = a.values[index].getString() ?? '';
        final y = b.values[index].getString() ?? '';
        final n = numeric ? num.tryParse(x) : null;
        final m = numeric ? num.tryParse(y) : null;
        final comparison = n != null && m != null
            ? n.compareTo(m)
            : n != null
            ? 1
            : m != null
            ? -1
            : x.compareTo(y);
        return descending ? -comparison : comparison;
      });
    }
    return filtered = matches;
  }

  void change({int next = 0, bool reset = false}) {
    setState(() {
      if (reset) filtered = null;
      page = next;
      grid?.dispose();
      grid = null;
    });
  }

  @override
  void dispose() {
    grid?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _body);

  Widget _body(BuildContext context, BoxConstraints box) {
    final model = widget.model;
    final data = model.data!;
    final columns = data.columns;
    String t(String zh, String en) => desktopLabel(context, zh, en);
    final rows = records;
    final start = page * size;
    final visible = rows.skip(start).take(size).toList();
    final pages = rows.isEmpty ? 1 : (rows.length + size - 1) ~/ size;
    if (grid == null) {
      final fields = const SqlResultTable().buildColumns(context, columns, visible);
      final total = fields.fold<double>(0, (sum, field) => sum + field.size.width);
      if (fields.isNotEmpty && box.hasBoundedWidth) {
        final extra = (box.maxWidth - 52 - tablePadding - total) / fields.length;
        if (extra > 0) {
          for (final field in fields) {
            field.size.width += extra;
          }
        }
      }
      grid = DataGridController(columns: fields);
    }
    final wide = box.maxWidth > 950;
    final firstPage = (page - 2).clamp(0, pages > 5 ? pages - 5 : 0);
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          height: 42,
          alignment: Alignment.centerLeft,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, label) in [t('数据', 'Data'), t('结构', 'Columns'), 'SQL'].indexed)
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: i == section ? cs.primary : cs.onSurface),
                    onPressed: () => setState(() => section = i),
                    child: Text(label),
                  ),
                if (section == 0) ...[
                  if (wide) SizedBox(width: box.maxWidth - 505),
                  const VerticalDivider(indent: 8, endIndent: 8),
                  PopupMenuButton<int>(
                    tooltip: t('按列排序', 'Sort by column'),
                    onSelected: (i) {
                      descending = sort == i ? !descending : false;
                      sort = i < 0 ? null : i;
                      change(reset: true);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: -1, child: Text(t('原始顺序', 'Original order'))),
                      for (final (i, col) in columns.indexed) PopupMenuItem(value: i, child: Text(col.name)),
                    ],
                    child: Row(
                      children: [
                        const Icon(Icons.sort, size: 17),
                        const SizedBox(width: 4),
                        Text(sort == null ? t('排序', 'Sort') : '${columns[sort!].name} ${descending ? "↓" : "↑"}'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 186,
                    height: 28,
                    child: TextFormField(
                      initialValue: filter,
                      style: Theme.of(context).textTheme.bodySmall,
                      decoration: InputDecoration(
                        hintText: t('筛选当前结果', 'Filter results'),
                        prefixIcon: const Icon(Icons.search, size: 16),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (v) {
                        filter = v.toLowerCase();
                        change(reset: true);
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const PixelDivider(),
        Expanded(
          child: switch (section) {
            1 => ListView.builder(
              itemCount: columns.length,
              itemBuilder: (_, i) => ListTile(
                dense: true,
                leading: Text('${i + 1}'),
                title: SelectableText(columns[i].name),
                trailing: Text(columns[i].dataType().name),
              ),
            ),
            2 => SingleChildScrollView(padding: const EdgeInsets.all(12), child: SelectableText(model.query ?? '')),
            _ => DataGrid(
              key: ObjectKey(grid!),
              controller: grid!,
              rowOffset: start,
              onCellTap: (p) {
                if (p.columnIndex < 0) return;
                ref
                    .read(sessionDrawerServicesProvider(model.resultId.sessionId).notifier)
                    .showSQLResult(result: visible[p.rowIndex].values[p.columnIndex], column: columns[p.columnIndex]);
              },
            ),
          },
        ),
        if (section == 0) ...[
          const PixelDivider(),
          SizedBox(
            height: wide ? 48 : 34,
            child: Row(
              children: [
                if (wide)
                  IconButton(onPressed: page > 0 ? () => change() : null, icon: const Icon(Icons.first_page, size: 18)),
                IconButton(
                  onPressed: page > 0 ? () => change(next: page - 1) : null,
                  icon: const Icon(Icons.chevron_left, size: 17),
                ),
                if (wide)
                  for (int i = firstPage; i < pages && i < firstPage + 5; i++)
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(38, 30),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        backgroundColor: i == page ? cs.primary : null,
                        foregroundColor: i == page ? cs.onPrimary : cs.onSurface,
                      ),
                      onPressed: () => change(next: i),
                      child: Text('${i + 1}'),
                    )
                else
                  Text('${page + 1} / $pages'),
                IconButton(
                  onPressed: page + 1 < pages ? () => change(next: page + 1) : null,
                  icon: const Icon(Icons.chevron_right, size: 17),
                ),
                if (wide)
                  IconButton(
                    onPressed: page + 1 < pages ? () => change(next: pages - 1) : null,
                    icon: const Icon(Icons.last_page, size: 18),
                  ),
                const Spacer(),
                DropdownButton<int>(
                  value: size,
                  underline: const SizedBox.shrink(),
                  isDense: true,
                  items: [
                    for (final n in [50, 100, 200, 500])
                      DropdownMenuItem(value: n, child: Text('$n ${t("行", "rows")}')),
                  ],
                  onChanged: (n) {
                    if (n != null) {
                      size = n;
                      change();
                    }
                  },
                ),
                const SizedBox(width: 10),
                Text('${rows.length} ${t("行", "rows")}'),
                const SizedBox(width: 12),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
