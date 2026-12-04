import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../manage_alarm/alarm_provider.dart';
import '../manage_alarm/alarm_ringing_screen.dart';
import '../manage_alarm/manage_alarm_screen.dart';
import '../manage_medicine/manage_medicine_screen.dart';
import '../medication_history/medication_history_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';

/// The main screen after login: the tabs plus the bottom icon bar.
/// It also opens the Alarm Ringing screen when a dose is due.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final AlarmProvider _alarms;
  bool _ringingOpen = false;

  @override
  void initState() {
    super.initState();
    _alarms = context.read<AlarmProvider>();
    _alarms.addListener(_checkRinging);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkRinging());
  }

  @override
  void dispose() {
    _alarms.removeListener(_checkRinging);
    super.dispose();
  }

  /// Opens the ringing page when a dose is ringing and it is not open yet.
  void _checkRinging() {
    if (!mounted || _ringingOpen || _alarms.ringingDose == null) return;

    _ringingOpen = true;
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const AlarmRingingScreen(),
          ),
        )
        .whenComplete(() {
      _ringingOpen = false;
      _checkRinging(); // another dose may be ringing right after
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          ManageMedicineScreen(),
          ManageAlarmScreen(),
          MedicationHistoryScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.line)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Inventory',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications),
              label: 'Alarm',
            ),
            NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}