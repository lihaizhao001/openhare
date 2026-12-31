import 'package:client/screens/tasks/export_data.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:client/models/sessions.dart';
import 'package:client/screens/instances/instance_add.dart';
import 'package:client/screens/page_skeleton.dart';
import 'package:client/screens/sessions/session_operation_bar.dart';
import 'package:client/screens/settings/settings.dart';
import 'package:client/services/sessions/session_controller.dart';
import 'package:client/services/sessions/session_drawer.dart';
import 'package:client/services/sessions/session_sql_result.dart';
import 'package:client/services/sessions/sessions.dart';
import 'package:client/widgets/divider.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sql_editor/re_editor.dart';

String desktopLabel(BuildContext context, String zh, String en) =>
    Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

class DesktopFrame extends HookConsumerWidget {
  final Widget child;
  final Widget windowControls;
  const DesktopFrame({super.key, required this.child, this.windowControls = const WindowButtons()});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final path = GoRouterState.of(context).uri.path;
    final drawer = ref.watch(sessionDrawerProvider);
    final session = ref.watch(selectedSessionProvider);
    final ready = session?.instanceId != null;
    final bar = ready ? ref.watch(sessionOpBarProvider) : null;
    final controller = ready ? ref.watch(selectedSessionControllerProvider) : null;
    final fallback = useState(false);
    final expanded = useValueListenable(controller?.expandResults ?? fallback);
    final selected = expanded ? ref.watch(selectedSQLResultProvider) : null;
    final ai = ready && drawer.isRightPageOpen && drawer.drawerPage == DrawerPage.aiChat && path == '/sessions';
    String t(String zh, String en) => desktopLabel(context, zh, en);
    void workspace() => context.go('/sessions');
    void newQuery() {
      ref.read(sessionsServicesProvider.notifier).newSession();
      workspace();
    }

    void assistant() {
      final service = ref.read(sessionDrawerServicesProvider(drawer.sessionId).notifier);
      if (ai) {
        service.hideRightPage();
      } else {
        service.showChat();
        service.showRightPage();
      }
      workspace();
    }

    void tables() {
      ref.read(sessionDrawerServicesProvider(drawer.sessionId).notifier).showMetadataTree();
      workspace();
    }

    void history() {
      final results = ref.read(selectedSQLResultTabProvider)?.results.reversed.toList() ?? [];
      final service = ref.read(sQLResultsServicesProvider.notifier);
      showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(t('当前会话 · 查询历史', 'Session query history')),
          content: SizedBox(
            width: 620,
            height: 340,
            child: results.isEmpty
                ? Center(child: Text(t('当前会话没有打开的结果', 'No open results in this session')))
                : ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (_, i) {
                      final id = results[i].resultId;
                      final query = service.getSQLResult(id)?.query;
                      return ListTile(
                        leading: const Icon(Icons.history),
                        title: Text(query ?? '—', maxLines: 3, overflow: TextOverflow.ellipsis),
                        onTap: () {
                          Navigator.pop(dialog);
                          service.selectSQLResult(id);
                          workspace();
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(MaterialLocalizations.of(dialog).closeButtonLabel),
            ),
          ],
        ),
      );
    }

    final add = t('新建连接', 'New connection');
    final query = t('新建查询', 'New query');
    final settings = t('设置', 'Settings');
    final connections = t('管理连接', 'Connections');
    final run = path != '/sessions' || bar == null || controller == null || expanded
        ? null
        : () => sessionOpBarRunExecute(
            context: context,
            ref: ref,
            model: bar,
            codeController: controller.sqlEditorController,
          );
    final export =
        path != '/sessions' ||
            bar == null ||
            controller == null ||
            (expanded && (selected?.query == null || selected?.data?.columns.isNotEmpty != true))
        ? null
        : () {
            if (expanded) {
              showExportDataDialog(
                context,
                instanceId: session!.instanceId!,
                schema: bar.currentSchema,
                query: selected!.query!,
                dbType: bar.dbType!,
              );
            } else {
              sessionOpBarExportDownload(context: context, model: bar, codeController: controller.sqlEditorController);
            }
          };
    Widget menu(String title, Map<String, VoidCallback?> items) => MenuAnchor(
      menuChildren: [for (final item in items.entries) MenuItemButton(onPressed: item.value, child: Text(item.key))],
      builder: (_, ctrl, _) => TextButton(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(fontSize: 17),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        onPressed: () => ctrl.isOpen ? ctrl.close() : ctrl.open(),
        child: Text(title),
      ),
    );
    final compact = MediaQuery.sizeOf(context).width < 1190;
    Widget action(
      IconData icon,
      String label,
      VoidCallback? onTap, {
      Color? color,
      bool active = false,
      bool iconOnly = false,
    }) => Tooltip(
      message: label,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: active
              ? (icon == Icons.auto_awesome_outlined
                    ? Colors.deepPurpleAccent.withValues(alpha: 0.15)
                    : cs.primaryContainer)
              : null,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
          minimumSize: const Size(38, 38),
          padding: const EdgeInsets.symmetric(horizontal: 13),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 26, color: onTap == null ? cs.outline : color ?? cs.primary),
            if (!compact && !iconOnly) ...[const SizedBox(width: 6), Text(label)],
          ],
        ),
      ),
    );
    return Material(
      color: cs.surfaceContainerLowest,
      child: Column(
        children: [
          MoveWindows(
            child: Container(
              height: 40,
              color: cs.surfaceContainer,
              child: Row(
                children: [
                  SizedBox(width: kIsMacOS ? 82 : 12),
                  Image.asset('assets/icons/logo.png', width: 28),
                  const SizedBox(width: 7),
                  const Text('OpenHare', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 22),
                  menu(t('文件', 'File'), {
                    add: () => showAddInstanceDialog(context),
                    query: newQuery,
                    connections: () => context.go('/instances'),
                    t('保存', 'Save'): ready
                        ? () => ref.read(sessionsServicesProvider.notifier).saveCode(session!.sessionId)
                        : null,
                  }),
                  menu(t('编辑', 'Edit'), {
                    t('撤销', 'Undo'): expanded || path != '/sessions' ? null : controller?.sqlEditorController.undo,
                    t('重做', 'Redo'): expanded || path != '/sessions' ? null : controller?.sqlEditorController.redo,
                    t('全选', 'Select all'): expanded || path != '/sessions'
                        ? null
                        : controller?.sqlEditorController.selectAll,
                  }),
                  menu(t('视图', 'View'), {
                    t('查询工作台', 'Workspace'): workspace,
                    connections: () => context.go('/instances'),
                    t('对象树', 'Object tree'): ready ? tables : null,
                    t('AI 助手', 'AI assistant'): ready ? assistant : null,
                  }),
                  menu(t('查询', 'Query'), {
                    query: newQuery,
                    t('运行', 'Run'): run,
                    t('查询历史', 'Query history'): ready ? history : null,
                  }),
                  menu(t('工具', 'Tools'), {
                    t('导出', 'Export'): export,
                    t('任务', 'Tasks'): () => context.go('/tasks'),
                    settings: () => context.go('/settings'),
                  }),
                  menu(t('帮助', 'Help'), {
                    t('快捷键', 'Keyboard shortcuts'): () => showSqlEditorShortcutsDialog(context, ref),
                    t('关于', 'About'): () => context.go('/about'),
                  }),
                  const Spacer(),
                  if (!kIsMacOS) windowControls,
                ],
              ),
            ),
          ),
          const PixelDivider(),
          Container(
            height: 55,
            color: cs.surfaceContainerLow,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                action(Icons.add_link, add, () => showAddInstanceDialog(context), color: Colors.teal),
                action(
                  Icons.dns_outlined,
                  connections,
                  () => context.go('/instances'),
                  active: path.startsWith('/instances'),
                  iconOnly: true,
                ),
                const VerticalDivider(indent: 10, endIndent: 10),
                action(Icons.note_add_outlined, query, newQuery),
                if (path != '/sessions') action(Icons.terminal, t('工作台', 'Workspace'), workspace),
                action(Icons.table_chart_outlined, t('表', 'Tables'), ready ? tables : null),
                action(Icons.history, t('查询历史', 'History'), ready ? history : null),
                const VerticalDivider(indent: 10, endIndent: 10),
                action(Icons.ios_share, t('导出', 'Export'), export, color: Colors.green),
                action(
                  Icons.event_available,
                  t('任务', 'Tasks'),
                  () => context.go('/tasks'),
                  color: Colors.orange,
                  active: path == '/tasks',
                ),
                const Spacer(),
                action(
                  Icons.auto_awesome_outlined,
                  t('AI 助手', 'AI assistant'),
                  ready ? assistant : null,
                  color: Colors.deepPurpleAccent,
                  active: ai,
                ),
                action(
                  Icons.settings_outlined,
                  settings,
                  () => context.go('/settings'),
                  iconOnly: true,
                  color: cs.onSurface,
                  active: path == '/settings',
                ),
              ],
            ),
          ),
          const PixelDivider(),
          Expanded(child: child),
        ],
      ),
    );
  }
}
