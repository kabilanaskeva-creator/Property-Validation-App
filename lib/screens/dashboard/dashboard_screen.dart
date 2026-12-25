import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../core/widgets/app_header.dart';
import '../../providers/auth_provider.dart';
import '../../providers/employee_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/push_notification_banner.dart';
import 'home_view.dart';
import '../tasks/tasks_screen.dart';
import '../expenses/expense_screen.dart';
import '../history/history_screen.dart';
import '../alerts/alerts_screen.dart';
import '../profile/profile_screen.dart';
import '../employees/employee_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final AuthProvider authProvider;
  final EmployeeProvider employeeProvider;

  const DashboardScreen({
    super.key,
    required this.authProvider,
    required this.employeeProvider,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentIndex = 0;
  final List<int> _tabHistory = [0];
  DateTime? _lastBackPressTime;

  // Push notification state
  bool _showPushBanner = false;
  String _pushTitle = '';
  String _pushMessage = '';
  String? _pushFileNo;

  @override
  void initState() {
    super.initState();

    // Trigger demo push notification only when running offline demo mode
    if (!widget.employeeProvider.useLiveBackend) {
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted && !widget.employeeProvider.useLiveBackend) {
          _triggerPushNotification(
            title: 'New site assignment',
            message: 'VAL/2026/0105 — Green Meadows Villa, OMR. Visit on 05 Nov.',
            fileNo: 'VAL/2026/0103',
          );
        }
      });
    }
  }

  void _triggerPushNotification({
    required String title,
    required String message,
    String? fileNo,
  }) {
    widget.employeeProvider.triggerPushNotification(
      title: title,
      description: message,
      fileNo: fileNo,
    );

    setState(() {
      _pushTitle = title;
      _pushMessage = message;
      _pushFileNo = fileNo;
      _showPushBanner = true;
    });
  }

  void _onSelectTab(int index) {
    if (_currentIndex != index) {
      setState(() {
        _currentIndex = index;
        _tabHistory.remove(index);
        _tabHistory.add(index);
      });
    }
  }

  void _handleBackPress() {
    // 1. If drawer is open, close it
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
      return;
    }

    // 2. If push notification banner is showing, dismiss it
    if (_showPushBanner) {
      setState(() {
        _showPushBanner = false;
      });
      return;
    }

    // 3. If there is tab history, go to the previous tab
    if (_tabHistory.length > 1) {
      setState(() {
        _tabHistory.removeLast();
        _currentIndex = _tabHistory.last;
      });
      return;
    }

    // 4. If current tab is not Home, go to Home tab
    if (_currentIndex != 0) {
      setState(() {
        _currentIndex = 0;
        _tabHistory.clear();
        _tabHistory.add(0);
      });
      return;
    }

    // 5. At Home screen: Double-press back to exit app
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Exit app on second back press
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.authProvider.isDarkMode;
    final unreadAlerts = widget.employeeProvider.unreadAlertsCount;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Stack(
        children: [
          Scaffold(
            key: _scaffoldKey,
            backgroundColor: isDark
                ? AppColors.darkScaffold
                : AppColors.scaffoldBackground,
            drawer: AppDrawer(
              currentIndex: _currentIndex,
              onSelectTab: _onSelectTab,
              authProvider: widget.authProvider,
              employeeProvider: widget.employeeProvider,
            ),
            appBar: AppHeader(
              isDarkMode: isDark,
              unreadNotificationCount: unreadAlerts,
              showShadow: _currentIndex != 0 && _currentIndex != 5,
              subtitle:
                  '${widget.authProvider.currentUser?.role ?? 'Site Engineer'} · ${widget.authProvider.currentUser?.name ?? 'Ravi Shankar'}',
              initials: widget.authProvider.currentUser?.initials ?? 'RS',
              profileImagePath: widget.authProvider.currentUser?.profileImagePath,
              onMenuTap: () {
                _scaffoldKey.currentState?.openDrawer();
              },
              onDarkModeToggle: () {
                widget.authProvider.toggleDarkMode();
                setState(() {});
              },
              onNotificationTap: () {
                _onSelectTab(4); // Switch to Alerts view
              },
              onProfileTap: () {
                _onSelectTab(5); // Switch to Profile view
              },
            ),
            body: SafeArea(
              top: false,
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  // 0: Home / Dashboard
                  HomeView(
                    provider: widget.employeeProvider,
                    onNavigateTab: _onSelectTab,
                  ),

                  // 1: My Tasks
                  TasksScreen(provider: widget.employeeProvider),

                  // 2: Expense & Claims
                  ExpenseScreen(provider: widget.employeeProvider),

                  // 3: Task History
                  HistoryScreen(provider: widget.employeeProvider),

                  // 4: Alerts & Notifications
                  AlertsScreen(
                    provider: widget.employeeProvider,
                    onNavigateTab: _onSelectTab,
                    onTriggerPush: (title, desc, fileNo) {
                      _triggerPushNotification(
                        title: title,
                        message: desc,
                        fileNo: fileNo,
                      );
                    },
                  ),

                  // 5: Profile
                  ProfileScreen(
                    authProvider: widget.authProvider,
                    employeeProvider: widget.employeeProvider,
                    onDarkModeToggle: () {
                      widget.authProvider.toggleDarkMode();
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),
          ),

          // Heads-up Push Notification Banner Overlay
          if (_showPushBanner)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: PushNotificationBanner(
                title: _pushTitle,
                message: _pushMessage,
                onDismiss: () {
                  setState(() => _showPushBanner = false);
                },
                onTap: () {
                  setState(() => _showPushBanner = false);
                  if (_pushFileNo != null) {
                    final match = widget.employeeProvider.allTasks.firstWhere(
                      (t) => t.fileNo == _pushFileNo,
                      orElse: () => widget.employeeProvider.allTasks.first,
                    );
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EmployeeDetailScreen(
                          task: match,
                          provider: widget.employeeProvider,
                        ),
                      ),
                    );
                  } else {
                    _onSelectTab(4); // Go to Alerts
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}
