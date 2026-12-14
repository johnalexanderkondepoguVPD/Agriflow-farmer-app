import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/repositories/farmer_repository.dart';
import '../../account/presentation/account_screen.dart';
import '../../crops/presentation/crops_screen.dart';
import '../../grain_sales/presentation/grain_sales_screen.dart';
import '../../seeds/presentation/seed_catalog_screen.dart';
import 'home_screen.dart';

class MainLayoutScreen extends StatefulWidget {
  final int initialIndex;
  final String? initialSubTab;
  final String? initialCropId;
  final bool showNotificationsOnLoad;

  const MainLayoutScreen({
    super.key,
    this.initialIndex = 0,
    this.initialSubTab,
    this.initialCropId,
    this.showNotificationsOnLoad = false,
  });

  @override
  State<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends State<MainLayoutScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final Set<int> _activatedTabs = {};
  String _seedInitialTab = 'browse';
  String? _cropInitialId;
  String? _accountInitialSubView;
  final _repo = FarmerRepository();
  final _homeKey = GlobalKey<HomeScreenState>();
  final _seedKey = GlobalKey();
  final _cropsKey = GlobalKey();
  final _grainSalesKey = GlobalKey<GrainSalesScreenState>();
  final _accountKey = GlobalKey();
  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService().unreadCount.addListener(_onNotificationStateChanged);
    NotificationService().notifications.addListener(_onNotificationStateChanged);
    _notifications = NotificationService().notifications.value;
    _unreadCount = NotificationService().unreadCount.value;

    ApiClient.globalSessionExpiredHandler = () {
      if (mounted) {
        context.go('/login');
      }
    };

    _currentIndex = widget.initialIndex;
    _activatedTabs.add(_currentIndex);
    if (widget.initialSubTab != null) {
      if (widget.initialIndex == 1) {
        _seedInitialTab = widget.initialSubTab!;
      } else if (widget.initialIndex == 4) {
        _accountInitialSubView = widget.initialSubTab!;
      }
    }
    if (widget.initialCropId != null) {
      _cropInitialId = widget.initialCropId;
    }
    NotificationService().refreshNotifications();
    if (widget.showNotificationsOnLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showNotificationModal();
      });
    }
  }

  @override
  void dispose() {
    if (ApiClient.globalSessionExpiredHandler != null) {
      ApiClient.globalSessionExpiredHandler = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    NotificationService().unreadCount.removeListener(_onNotificationStateChanged);
    NotificationService().notifications.removeListener(_onNotificationStateChanged);
    super.dispose();
  }

  void _onNotificationStateChanged() {
    if (mounted) {
      setState(() {
        _notifications = NotificationService().notifications.value;
        _unreadCount = NotificationService().unreadCount.value;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _repo.hasValidToken().then((hasToken) {
        if (hasToken) {
          NotificationService().registerTokenWithBackend();
          NotificationService().refreshNotifications();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant MainLayoutScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialIndex != widget.initialIndex ||
        oldWidget.initialSubTab != widget.initialSubTab ||
        oldWidget.initialCropId != widget.initialCropId) {
      setState(() {
        _currentIndex = widget.initialIndex;
        _activatedTabs.add(_currentIndex);
        if (widget.initialSubTab != null) {
          if (widget.initialIndex == 1) {
            _seedInitialTab = widget.initialSubTab!;
          } else if (widget.initialIndex == 4) {
            _accountInitialSubView = widget.initialSubTab!;
          }
        }
        if (widget.initialCropId != null) {
          _cropInitialId = widget.initialCropId;
        }
      });
    }
    if (widget.showNotificationsOnLoad && !oldWidget.showNotificationsOnLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showNotificationModal();
      });
    }
  }

  void _navigateTab(int index, [String? subTab]) {
    setState(() {
      _currentIndex = index;
      _activatedTabs.add(index);
      if (index == 1 && subTab != null) {
        _seedInitialTab = subTab;
      } else if (index == 2 && subTab != null) {
        _cropInitialId = subTab;
      } else if (index == 4 && subTab != null) {
        _accountInitialSubView = subTab;
      }
    });
    if (index == 0) {
      _homeKey.currentState?.refreshDashboard();
    }
  }

  List<Widget> get _screens => [
        HomeScreen(key: _homeKey, onNavigateTab: _navigateTab),
        _activatedTabs.contains(1)
            ? SeedCatalogScreen(key: _seedKey, initialTab: _seedInitialTab)
            : const SizedBox.shrink(),
        _activatedTabs.contains(2)
            ? CropsScreen(key: _cropsKey, initialCropId: _cropInitialId)
            : const SizedBox.shrink(),
        _activatedTabs.contains(3)
            ? GrainSalesScreen(key: _grainSalesKey)
            : const SizedBox.shrink(),
        _activatedTabs.contains(4)
            ? AccountScreen(key: _accountKey, initialSubView: _accountInitialSubView)
            : const SizedBox.shrink(),
      ];

  void _showNotificationModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final currentNotifications = NotificationService().notifications.value.isNotEmpty
                ? NotificationService().notifications.value
                : _notifications;
            final unreadList = currentNotifications.where((n) => !(n['is_read'] as bool? ?? false)).toList();

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetContext).size.height * 0.8,
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        sheetContext.tr('notifications'),
                        style: GoogleFonts.fraunces(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      Row(
                        children: [
                          if (unreadList.isNotEmpty)
                            TextButton(
                              onPressed: () async {
                                await NotificationService().markAllNotificationsRead();
                                if (modalContext.mounted) {
                                  setModalState(() {});
                                }
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                              ),
                              child: Text(
                                sheetContext.tr('markAllRead'),
                                style: GoogleFonts.manrope(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.canopy,
                                ),
                              ),
                            ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20, color: Color(0xFF64748B)),
                            onPressed: () => Navigator.pop(sheetContext),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (currentNotifications.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                        child: Text(
                          sheetContext.tr('noNewNotifications'),
                          style: GoogleFonts.manrope(
                            fontSize: 13.5,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: currentNotifications.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (ctx, idx) {
                          final n = currentNotifications[idx];
                          final isRead = n['is_read'] as bool? ?? false;
                          final title = n['title'] as String? ?? 'Notification';
                          final message = n['message'] as String? ?? n['body'] as String? ?? '';
                          final sub = n['created_at'] != null ? _relativeTime(n['created_at'] as String) : '';

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              if (!isRead && n['id'] != null) {
                                await NotificationService().markNotificationRead(n['id'].toString());
                                if (modalContext.mounted) {
                                  setModalState(() {});
                                }
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isRead ? const Color(0xFFF9FAFB) : const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isRead ? const Color(0xFFE2E8F0) : const Color(0xFFBFDBFE),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (!isRead) ...[
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF2563EB),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: GoogleFonts.manrope(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.forest,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (message.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      message,
                                      style: GoogleFonts.manrope(
                                        fontSize: 12.5,
                                        color: const Color(0xFF64748B),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                  if (sub.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      sub,
                                      style: GoogleFonts.manrope(
                                        fontSize: 10,
                                        color: const Color(0xFF94A3B8),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _relativeTime(String iso) {
    try {
      final dt = DateTime.parse(iso);
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} hours ago';
      return '${diff.inDays} days ago';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _unreadCount > 0
        ? _unreadCount
        : _notifications.where((n) => !(n['is_read'] as bool? ?? false)).length;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerTextColor = isDark ? AppColors.darkTextMain : AppColors.forest;
    final headerSubColor = isDark ? AppColors.darkCanopy : AppColors.canopy;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipOval(
              child: Image.asset('assets/images/logo.jpeg', width: 34, height: 34, fit: BoxFit.cover),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.appName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: headerTextColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  'FARMER PORTAL',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: headerSubColor,
                        fontSize: 10,
                        letterSpacing: 1,
                      ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final mode = ref.watch(themeProvider);
              final darkActive = mode == ThemeMode.dark;
              return IconButton(
                tooltip: darkActive ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.85, end: 1.0).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Icon(
                    darkActive ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    key: ValueKey<bool>(darkActive),
                    color: darkActive ? AppColors.amber : AppColors.forest,
                  ),
                ),
                onPressed: () {
                  ref.read(themeProvider.notifier).toggleTheme();
                },
              );
            },
          ),
          Consumer(
            builder: (context, ref, _) {
              return PopupMenuButton<String>(
                offset: const Offset(0, 42),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                icon: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'A',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.forest,
                        ),
                      ),
                      Text(
                        'अ',
                        style: GoogleFonts.manrope(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                tooltip: 'Language / భాష / भाषा',
                onSelected: (langCode) {
                  ref.read(localeProvider.notifier).setLocale(langCode);
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'en',
                    child: Text('English', style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
                  ),
                  PopupMenuItem(
                    value: 'te',
                    child: Text('తెలుగు', style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
                  ),
                  PopupMenuItem(
                    value: 'hi',
                    child: Text('हिंदी', style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
                  ),
                ],
              );
            },
          ),
          IconButton(
            icon: Badge(
              label: unreadCount > 0 ? Text('$unreadCount') : null,
              isLabelVisible: unreadCount > 0,
              child: Icon(Icons.notifications_none_outlined, color: headerTextColor),
            ),
            onPressed: _showNotificationModal,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() {
            _currentIndex = idx;
            _activatedTabs.add(idx);
          });
          if (idx == 0) {
            _homeKey.currentState?.refreshDashboard();
          }
        },
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
        indicatorColor: isDark ? AppColors.darkSurfaceAlt : AppColors.surfaceAlt,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: headerTextColor),
            label: context.tr('navHome'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag, color: headerTextColor),
            label: context.tr('navSeeds'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grass_outlined),
            selectedIcon: Icon(Icons.grass, color: headerTextColor),
            label: context.tr('navCrops'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.warehouse_outlined),
            selectedIcon: Icon(Icons.warehouse, color: headerTextColor),
            label: context.tr('navGrain'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: headerTextColor),
            label: context.tr('navAccount'),
          ),
        ],
      ),
    );
  }
}
