import 'package:material_ui/material_ui.dart';
import 'pages/dashboard_page.dart';
import 'pages/schedule_page.dart';
import 'theme/app_theme.dart';
import 'pages/calendar_page.dart';
import 'pages/reminders_page.dart';
import 'pages/analytics_page.dart';
import 'pages/settings_page.dart';
/// One entry in the navigation (sidebar or bottom bar).
class NavItem {
  const NavItem(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The six main pages, in order.
const navItems = [
  NavItem('Dashboard', Icons.dashboard_outlined, Icons.dashboard),
  NavItem('My Schedule', Icons.view_list_outlined, Icons.view_list),
  NavItem('Calendar', Icons.calendar_month_outlined, Icons.calendar_month),
  NavItem('Reminders', Icons.notifications_outlined, Icons.notifications),
  NavItem('Analytics', Icons.bar_chart_outlined, Icons.bar_chart),
  NavItem('Settings', Icons.settings_outlined, Icons.settings),
];

/// Screens at least this wide get the sidebar layout.
const double wideBreakpoint = 800;

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _select(int i) => setState(() => _index = i);

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
              builder: (_) => const SettingsPage(),
      ),
    );
  }

  /// Picks the page for a navigation index. Pages that are built
  /// for real are listed here; the rest are still placeholders.
  Widget _buildPage(int index, {VoidCallback? onSettingsPressed}) {
    if (index == 0) {
      return DashboardPage(onSettingsPressed: onSettingsPressed);
    }
        if (index == 1) {
      return SchedulePage(onSettingsPressed: onSettingsPressed);
    }
        if (index == 2) {
      return CalendarPage(onSettingsPressed: onSettingsPressed);
    }
        if (index == 3) {
      return RemindersPage(onSettingsPressed: onSettingsPressed);
    }
        if (index == 4) {
      return AnalyticsPage(onSettingsPressed: onSettingsPressed);
    }
        if (index == 5) {
      return const SettingsPage();
    }
    return PlaceholderPage(
      item: navItems[index],
      onSettingsPressed: onSettingsPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= wideBreakpoint;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: true,
              minExtendedWidth: 220,
              backgroundColor: AppColors.surface,
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: [
                for (final item in navItems)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: Text(item.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: _buildPage(_index)),
          ],
        ),
      );
    }

    // Phone layout: the bottom bar only has the first five pages.
    final mobileIndex = _index > 4 ? 0 : _index;

    return Scaffold(
      body: _buildPage(mobileIndex, onSettingsPressed: _openSettings),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.surface,
        selectedIndex: mobileIndex,
        onDestinationSelected: _select,
        destinations: [
          for (final item in navItems.take(5))
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }
}

/// Temporary empty page, replaced by real screens in later steps.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.item,
    this.onSettingsPressed,
  });

  final NavItem item;
  final VoidCallback? onSettingsPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(item.label),
        actions: [
          if (onSettingsPressed != null)
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: onSettingsPressed,
            ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.selectedIcon, size: 56, color: AppColors.primarySoft),
            const SizedBox(height: 12),
            Text(item.label, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            const Text(
              'Coming soon',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}