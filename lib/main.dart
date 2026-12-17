import 'package:flutter/material.dart';
import 'core/models/incident_report.dart';
import 'core/services/device_hardware_service.dart';
import 'core/services/emergency_service.dart';
import 'core/services/mock_emergency_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/evidence/report_evidence_screen.dart';
import 'features/logs_directory/logs_directory_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/sos/home_sos_screen.dart';
import 'features/tracking/live_tracking_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    FuwEmergencyApp(
      service: MockEmergencyService(hardware: RealDeviceHardwareService()),
    ),
  );
}

class FuwEmergencyApp extends StatefulWidget {
  const FuwEmergencyApp({
    super.key,
    required this.service,
  });

  final EmergencyService service;

  @override
  State<FuwEmergencyApp> createState() => _FuwEmergencyAppState();
}

class _FuwEmergencyAppState extends State<FuwEmergencyApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FUW Smart Emergency Response',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: _RootCoordinator(
        service: widget.service,
        themeMode: _themeMode,
        onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
      ),
    );
  }
}

class _RootCoordinator extends StatefulWidget {
  const _RootCoordinator({
    required this.service,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final EmergencyService service;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<_RootCoordinator> createState() => _RootCoordinatorState();
}

class _RootCoordinatorState extends State<_RootCoordinator> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.service,
      builder: (context, _) {
        if (widget.service.currentUser == null) {
          return AuthScreen(
            service: widget.service,
            onAuthenticated: () => setState(() {}),
          );
        }
        return MainAppShell(
          service: widget.service,
          themeMode: widget.themeMode,
          onThemeModeChanged: widget.onThemeModeChanged,
        );
      },
    );
  }
}

class MainAppShell extends StatefulWidget {
  const MainAppShell({
    super.key,
    required this.service,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
  });

  final EmergencyService service;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  int _currentTab = 0;
  IncidentCategory _selectedCategory = IncidentCategory.medical;

  void _openEvidenceWithCategory(IncidentCategory category) {
    setState(() {
      _selectedCategory = category;
      _currentTab = 1;
    });
  }

  void _openLiveTracking(IncidentReport report) {
    widget.service.setActiveIncident(report);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListenableBuilder(
          listenable: widget.service,
          builder: (context, _) {
            final latest = widget.service.incidentHistory.firstWhere(
              (e) => e.id == report.id,
              orElse: () => report,
            );
            return LiveTrackingScreen(
              service: widget.service,
              incident: latest,
              onBackToHome: () {
                Navigator.of(context).pop();
                setState(() => _currentTab = 0);
              },
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeSosScreen(
        service: widget.service,
        onCategorySelected: _openEvidenceWithCategory,
        onSosDispatched: _openLiveTracking,
        onOpenActiveTracking: () {
          final active = widget.service.activeIncident;
          if (active != null) _openLiveTracking(active);
        },
      ),
      ReportEvidenceScreen(
        service: widget.service,
        initialCategory: _selectedCategory,
        onSubmitted: _openLiveTracking,
      ),
      LogsDirectoryScreen(
        service: widget.service,
        onOpenIncident: _openLiveTracking,
      ),
      ProfileScreen(
        service: widget.service,
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
        onLoggedOut: () => setState(() => _currentTab = 0),
      ),
    ];

    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: IndexedStack(
        index: _currentTab,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.card,
          border: isDark
              ? Border(top: BorderSide(color: palette.border, width: 1))
              : null,
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentTab,
          backgroundColor: palette.card,
          indicatorColor: isDark
              ? palette.elevated
              : AppColors.navy.withValues(alpha: 0.1),
          elevation: 0,
          height: 68,
          onDestinationSelected: (index) => setState(() => _currentTab = index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: palette.textPrimary),
              label: 'Home',
            ),
            NavigationDestination(
              icon: const Icon(Icons.add_alert_outlined),
              selectedIcon: Icon(Icons.add_alert_rounded, color: palette.textPrimary),
              label: 'Report',
            ),
            NavigationDestination(
              icon: const Icon(Icons.contacts_outlined),
              selectedIcon: Icon(Icons.contacts_rounded, color: palette.textPrimary),
              label: 'Directory',
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: palette.textPrimary),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
