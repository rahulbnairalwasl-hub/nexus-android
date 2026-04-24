import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../data/models/app_settings_model.dart';
import '../../shared/widgets/mesh_background.dart';
import '../../shared/widgets/nexus_bottom_nav.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import '../ai_assistant/briefing_screen.dart';
import '../export/export_center_screen.dart';
import '../search/global_search_screen.dart';
import '../sections/sections_manager_screen.dart';
import '../settings/settings_screen.dart';
import '../calendar/chronos_screen.dart';
import '../analytics/analytics_dashboard_screen.dart';
import '../reminders/reminders_center_screen.dart';
import '../entries/highlights_board_screen.dart';
import 'home_dashboard_screen.dart';

class NexusShell extends ConsumerStatefulWidget {
  const NexusShell({super.key});

  @override
  ConsumerState<NexusShell> createState() => _NexusShellState();
}

class _NexusShellState extends ConsumerState<NexusShell> {
  int _index = 0;

  final _items = const <NexusNavItem>[
    NexusNavItem(icon: Icons.dashboard_rounded, label: 'Home'),
    NexusNavItem(icon: Icons.grid_view_rounded, label: 'Workspace'),
    NexusNavItem(icon: Icons.alarm_rounded, label: 'Watchtower'),
    NexusNavItem(icon: Icons.auto_awesome_rounded, label: 'Mind'),
    NexusNavItem(icon: Icons.more_horiz_rounded, label: 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final screens = <Widget>[
      const HomeDashboardScreen(),
      const SectionsManagerScreen(),
      const RemindersCenterScreen(),
      const AiAssistantScreen(),
      const SizedBox.shrink(),
    ];

    return Scaffold(
      body: MeshBackground(
        amoled: settings.themeMode == AppThemeMode.amoled,
        child: SafeArea(
          child: IndexedStack(index: _index.clamp(0, screens.length - 1), children: screens),
        ),
      ),
      bottomNavigationBar: NexusBottomNav(
        items: _items,
        index: _index,
        onTap: (i) async {
          if (i == 4) {
            await _openMore(context);
            return;
          }
          setState(() => _index = i);
        },
      ),
    );
  }

  Future<void> _openMore(BuildContext context) async {
    final scheme = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(15),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: scheme.primary.withAlpha(64)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _MoreItem(
                icon: Icons.calendar_month_rounded,
                label: 'Chronos (Calendar)',
                onTap: () => _push(context, const ChronosScreen()),
              ),
              _MoreItem(
                icon: Icons.record_voice_over_rounded,
                label: 'Morning Briefing (TTS)',
                onTap: () => _push(context, const BriefingScreen()),
              ),
              _MoreItem(
                icon: Icons.star_rounded,
                label: 'Spotlight (Highlights)',
                onTap: () => _push(context, const HighlightsBoardScreen()),
              ),
              _MoreItem(
                icon: Icons.analytics_rounded,
                label: 'Oracle (Analytics)',
                onTap: () => _push(context, const AnalyticsDashboardScreen()),
              ),
              _MoreItem(
                icon: Icons.search_rounded,
                label: 'Finder (Search)',
                onTap: () => _push(context, const GlobalSearchScreen()),
              ),
              _MoreItem(
                icon: Icons.ios_share_rounded,
                label: 'Broadcast (Export)',
                onTap: () => _push(context, const ExportCenterScreen()),
              ),
              _MoreItem(
                icon: Icons.settings_rounded,
                label: 'Control Panel (Settings)',
                onTap: () => _push(context, const SettingsScreen()),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _push(BuildContext context, Widget screen) async {
    Navigator.of(context).pop();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}

class _MoreItem extends StatelessWidget {
  const _MoreItem({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: Icon(icon, color: scheme.primary),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      trailing: Icon(Icons.chevron_right_rounded, color: Colors.white.withAlpha(153)),
    );
  }
}
