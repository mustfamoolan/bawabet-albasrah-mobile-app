import 'package:flutter/material.dart';

/// Describes a navigable ERP module inside Bawabet Al-Basrah Mobile.
class MobileDestination {
  final String id;
  final String labelAr;
  final String labelEn;
  final IconData icon;
  final IconData activeIcon;
  final String? permission;
  final bool inPrimaryDock;

  const MobileDestination({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.icon,
    required this.activeIcon,
    this.permission,
    this.inPrimaryDock = false,
  });

  String label(bool isAr) => isAr ? labelAr : labelEn;
}

/// Central RBAC-filtered registry of all mobile destinations.
class MobileDestinations {
  static const List<MobileDestination> all = [
    // Primary 4 items shown directly inside the floating bottom pill
    MobileDestination(
      id: 'home',
      labelAr: 'الرئيسية',
      labelEn: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      inPrimaryDock: true,
    ),
    MobileDestination(
      id: 'contracts',
      labelAr: 'العقود',
      labelEn: 'Contracts',
      icon: Icons.description_outlined,
      activeIcon: Icons.description_rounded,
      permission: 'contracts.view',
      inPrimaryDock: true,
    ),
    MobileDestination(
      id: 'invoices',
      labelAr: 'الفواتير',
      labelEn: 'Invoices',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      permission: 'invoices.view',
      inPrimaryDock: true,
    ),
    MobileDestination(
      id: 'accounts',
      labelAr: 'الحسابات',
      labelEn: 'Accounts',
      icon: Icons.account_balance_outlined,
      activeIcon: Icons.account_balance_rounded,
      permission: 'reports.view',
      inPrimaryDock: true,
    ),

    // Additional ERP modules shown inside the floating 4-column launcher grid
    MobileDestination(
      id: 'invoices_tree',
      labelAr: 'شجرة العقود',
      labelEn: 'Tree',
      icon: Icons.account_tree_outlined,
      activeIcon: Icons.account_tree_rounded,
      permission: 'invoices.tree.view',
    ),
    MobileDestination(
      id: 'treasury',
      labelAr: 'الخزينة',
      labelEn: 'Treasury',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
      permission: 'treasury.view',
    ),
    MobileDestination(
      id: 'expenses',
      labelAr: 'المصروفات',
      labelEn: 'Expenses',
      icon: Icons.payments_outlined,
      activeIcon: Icons.payments_rounded,
      permission: 'expenses.view',
    ),
    MobileDestination(
      id: 'finance',
      labelAr: 'المالية',
      labelEn: 'Finance',
      icon: Icons.balance_outlined,
      activeIcon: Icons.balance_rounded,
      permission: 'finance.view',
    ),
    MobileDestination(
      id: 'hr',
      labelAr: 'الموارد',
      labelEn: 'HR',
      icon: Icons.groups_outlined,
      activeIcon: Icons.groups_rounded,
      permission: 'hr.view',
    ),
    MobileDestination(
      id: 'fleet',
      labelAr: 'الأسطول',
      labelEn: 'Fleet',
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping_rounded,
      permission: 'fleet.view',
    ),
    MobileDestination(
      id: 'storage',
      labelAr: 'الأرشيف',
      labelEn: 'Archive',
      icon: Icons.folder_outlined,
      activeIcon: Icons.folder_rounded,
      permission: 'storage.view',
    ),
    MobileDestination(
      id: 'users',
      labelAr: 'المستخدمون',
      labelEn: 'Users',
      icon: Icons.manage_accounts_outlined,
      activeIcon: Icons.manage_accounts_rounded,
      permission: 'users.view',
    ),
    MobileDestination(
      id: 'roles',
      labelAr: 'الصلاحيات',
      labelEn: 'Roles',
      icon: Icons.admin_panel_settings_outlined,
      activeIcon: Icons.admin_panel_settings_rounded,
      permission: 'roles.view',
    ),
    MobileDestination(
      id: 'backups',
      labelAr: 'النسخ',
      labelEn: 'Backups',
      icon: Icons.cloud_done_outlined,
      activeIcon: Icons.cloud_done_rounded,
      permission: 'backups.view',
    ),
  ];

  static bool _allowed(MobileDestination d, bool Function(String) hasPermission) {
    if (d.permission == null) return true;
    return hasPermission(d.permission!);
  }

  static List<MobileDestination> dockItems(bool Function(String) hasPermission) =>
      all.where((d) => d.inPrimaryDock && _allowed(d, hasPermission)).toList();

  static List<MobileDestination> launcherItems(bool Function(String) hasPermission) =>
      all.where((d) => !d.inPrimaryDock && _allowed(d, hasPermission)).toList();

  static MobileDestination findById(String id) {
    return all.firstWhere(
      (d) => d.id == id,
      orElse: () => all.first,
    );
  }
}
