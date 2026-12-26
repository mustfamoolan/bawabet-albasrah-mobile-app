import 'package:flutter/material.dart';
import '../auth/auth_service.dart';

/// Single source of truth for mobile navigation destinations (Primary Dock + Launcher Grid).
class MobileDestination {
  final String id;
  final IconData icon;
  final IconData activeIcon;
  final String labelAr;
  final String labelEn;
  final String? permission;
  final bool devOnly;
  final bool primaryDock;

  const MobileDestination({
    required this.id,
    required this.icon,
    required this.activeIcon,
    required this.labelAr,
    required this.labelEn,
    this.permission,
    this.devOnly = false,
    this.primaryDock = false,
  });

  String label(bool isAr) => isAr ? labelAr : labelEn;
}

class MobileDestinations {
  static const List<MobileDestination> all = [
    // Primary Floating Bottom Dock (4 core tabs)
    MobileDestination(
      id: 'home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      labelAr: 'الرئيسية',
      labelEn: 'Home',
      primaryDock: true,
    ),
    MobileDestination(
      id: 'contracts',
      icon: Icons.description_outlined,
      activeIcon: Icons.description_rounded,
      labelAr: 'العقود',
      labelEn: 'Contracts',
      permission: 'contracts.view',
      primaryDock: true,
    ),
    MobileDestination(
      id: 'invoices',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      labelAr: 'الفواتير',
      labelEn: 'Invoices',
      permission: 'invoices.view',
      primaryDock: true,
    ),
    MobileDestination(
      id: 'accounts',
      icon: Icons.account_balance_outlined,
      activeIcon: Icons.account_balance_rounded,
      labelAr: 'الحسابات',
      labelEn: 'Accounts',
      permission: 'reports.invoices.view',
      primaryDock: true,
    ),

    // Launcher Grid Modules (opened by the detached circular button)
    MobileDestination(
      id: 'tree',
      icon: Icons.account_tree_outlined,
      activeIcon: Icons.account_tree_rounded,
      labelAr: 'الشجرة',
      labelEn: 'Tree',
      permission: 'invoices.tree.view',
    ),
    MobileDestination(
      id: 'call_offs',
      icon: Icons.assignment_outlined,
      activeIcon: Icons.assignment_rounded,
      labelAr: 'أوامر العمل',
      labelEn: 'Call-Offs',
      permission: 'call_offs.view',
    ),
    MobileDestination(
      id: 'storage',
      icon: Icons.folder_outlined,
      activeIcon: Icons.folder_rounded,
      labelAr: 'الأرشيف',
      labelEn: 'Archive',
      permission: 'storage.view',
    ),
    MobileDestination(
      id: 'hr',
      icon: Icons.groups_outlined,
      activeIcon: Icons.groups_rounded,
      labelAr: 'الموظفون',
      labelEn: 'HR',
      permission: 'hr.employees.view',
    ),
    MobileDestination(
      id: 'fleet',
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping_rounded,
      labelAr: 'الآليات',
      labelEn: 'Fleet',
      permission: 'fleet.vehicles.view',
    ),
    MobileDestination(
      id: 'expenses',
      icon: Icons.payments_outlined,
      activeIcon: Icons.payments_rounded,
      labelAr: 'المصروفات',
      labelEn: 'Expenses',
      permission: 'expenses.view',
    ),
    MobileDestination(
      id: 'treasury',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
      labelAr: 'الخزينة',
      labelEn: 'Treasury',
      permission: 'finance.treasury.view',
    ),
    MobileDestination(
      id: 'finance_gl',
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      labelAr: 'اليومية',
      labelEn: 'Ledger',
      permission: 'finance.journals.view',
    ),
    MobileDestination(
      id: 'users',
      icon: Icons.admin_panel_settings_outlined,
      activeIcon: Icons.admin_panel_settings_rounded,
      labelAr: 'المستخدمون',
      labelEn: 'Users',
      permission: 'users.view',
    ),
    MobileDestination(
      id: 'backups',
      icon: Icons.backup_outlined,
      activeIcon: Icons.backup_rounded,
      labelAr: 'النسخ',
      labelEn: 'Backups',
      permission: 'backups.view',
    ),
  ];

  static bool _allowed(MobileDestination d, AuthController auth) {
    if (d.devOnly) return auth.user?.isProtected == true;
    if (d.permission == null) return true;
    return auth.hasPermission(d.permission!);
  }

  static List<MobileDestination> dockItems(AuthController auth) {
    return all.where((d) => d.primaryDock && _allowed(d, auth)).toList();
  }

  static List<MobileDestination> launcherItems(AuthController auth) {
    return all.where((d) => !d.primaryDock && _allowed(d, auth)).toList();
  }

  static MobileDestination findById(String id) {
    return all.firstWhere((d) => d.id == id, orElse: () => all.first);
  }
}
