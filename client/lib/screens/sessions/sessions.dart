import 'package:client/models/sessions.dart';
import 'package:client/screens/desktop_frame.dart';
import 'package:client/screens/instances/instance_add.dart';
import 'package:client/screens/instances/instance_update.dart';
import 'package:client/screens/sessions/session_drawer_metadata.dart';
import 'package:client/services/instances/instances.dart';
import 'package:client/services/sessions/session_controller.dart';
import 'package:client/services/sessions/session_drawer.dart';
import 'package:client/widgets/split_view.dart';
import 'package:client/widgets/divider.dart';
import 'package:db_driver/db_driver.dart';
import 'package:client/screens/page_skeleton.dart';
import 'package:client/screens/sessions/session_add.dart';
import 'package:client/screens/sessions/session_body.dart';
import 'package:client/screens/sessions/session_status.dart';
import 'package:client/screens/sessions/session_tabs.dart';
import 'package:client/services/sessions/sessions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SessionsPage extends ConsumerWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(selectedSessionDetailProvider);
    final ready = session?.instanceId != null;
    final cs = Theme.of(context).colorScheme;
    final workspace = Column(
      children: [
        Container(height: 44, color: cs.surfaceContainer, child: const SessionTabs()),
        const PixelDivider(),
        Expanded(child: ready ? const SessionBodyPage() : const AddSession()),
      ],
    );
    return PageSkeleton(
      bottomBar: const SessionStatusTab(),
      child: ready
          ? SplitView(
              controller: ref.watch(selectedSessionControllerProvider).leftSidebarSplitViewCtrl,
              reverse: true,
              showSecond: ref.watch(sessionDrawerProvider).isMetadataTreeOpen,
              second: const ConnectionPane(),
              first: workspace,
            )
          : Row(
              children: [
                const SizedBox(width: 282, child: ConnectionPane()),
                const PixelVerticalDivider(),
                Expanded(child: workspace),
              ],
            ),
    );
  }
}

final _connections = Provider((ref) {
  ref.watch(instancesServicesProvider);
  return ref.read(instancesServicesProvider.notifier).instances('', pageSize: 100000).instances;
});

class ConnectionPane extends ConsumerWidget {
  const ConnectionPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final session = ref.watch(selectedSessionDetailProvider);
    final items = ref.watch(_connections);
    final active = session?.instanceId;
    final ordered = items.where((i) => i.id != active).toList();
    final current = items.where((i) => i.id == active).firstOrNull;
    return ColoredBox(
      color: cs.surfaceContainerLow,
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    desktopLabel(context, '连接', 'Connections'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 19),
                  tooltip: desktopLabel(context, '新建连接', 'New connection'),
                  onPressed: () => showAddInstanceDialog(context),
                ),
              ],
            ),
          ),
          const PixelDivider(),
          if (session?.instanceName != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  if (session!.dbType != null)
                    Image.asset(connectionMetaMap[session.dbType]!.logoAssertPath, width: 20),
                  const SizedBox(width: 5),
                  Icon(
                    Icons.circle,
                    size: 9,
                    color: SQLConnectState.isConnected(session.connState) ? Colors.green : cs.outline,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      session.instanceName!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (current != null)
                    IconButton(
                      tooltip: desktopLabel(context, '编辑连接', 'Edit connection'),
                      onPressed: () => showUpdateInstanceDialog(context, ref, current),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                    ),
                ],
              ),
            ),
          if (active != null) const Expanded(flex: 3, child: SessionDrawerMetadata()),
          if (active != null) const PixelDivider(),
          if (ordered.isNotEmpty)
            Flexible(
              fit: active == null ? FlexFit.tight : FlexFit.loose,
              flex: active == null ? 3 : 1,
              child: ListView.builder(
                shrinkWrap: active != null,
                itemCount: ordered.length,
                itemBuilder: (context, index) {
                  final item = ordered[index];

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        final service = ref.read(sessionsServicesProvider.notifier);
                        if (active != null) service.newSession();
                        service.addSession(item);
                      },
                      child: SizedBox(
                        height: 40,
                        child: Row(
                          children: [
                            const SizedBox(width: 10),
                            Image.asset(connectionMetaMap[item.dbType]!.logoAssertPath, width: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(item.name, overflow: TextOverflow.ellipsis)),
                            IconButton(
                              tooltip: desktopLabel(context, '编辑连接', 'Edit connection'),
                              onPressed: () => showUpdateInstanceDialog(context, ref, item),
                              icon: const Icon(Icons.edit_outlined, size: 15),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
