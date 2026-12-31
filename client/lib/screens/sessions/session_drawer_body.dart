import 'package:client/services/sessions/sessions.dart';
import 'package:client/screens/desktop_frame.dart';
import 'package:client/screens/sessions/session_operation_bar.dart';
import 'package:client/models/sessions.dart';
import 'package:client/screens/sessions/session_drawer_chat.dart';
import 'package:client/screens/sessions/session_drawer_sql_result.dart';
import 'package:client/services/sessions/session_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SessionDrawerBody extends ConsumerWidget {
  const SessionDrawerBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionDrawer = ref.watch(sessionDrawerProvider);
    final session = ref.watch(selectedSessionDetailProvider);
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          height: 46,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          padding: const EdgeInsets.only(left: 10),
          child: Row(
            children: [
              if (sessionDrawer.drawerPage == DrawerPage.aiChat)
                const Icon(Icons.auto_awesome, size: 17, color: Colors.deepPurpleAccent),
              const SizedBox(width: 6),
              Text(
                sessionDrawer.drawerPage == DrawerPage.aiChat
                    ? desktopLabel(context, 'AI 助手', 'AI assistant')
                    : desktopLabel(context, '单元格', 'Cell'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const Expanded(child: SessionDrawerBar()),
            ],
          ),
        ),
        const Divider(height: 1),
        if (sessionDrawer.drawerPage == DrawerPage.aiChat && session != null)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Row(
              children: [
                Icon(Icons.storage_outlined, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      if (session.instanceName != null) session.instanceName!,
                      if (session.currentSchema != null) session.currentSchema.toString(),
                    ].join('  /  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

        Expanded(
          child: switch (sessionDrawer.drawerPage) {
            DrawerPage.aiChat => const SessionDrawerChat(),
            _ => const SessionDrawerSqlResult(),
          },
        ),
      ],
    );
  }
}
