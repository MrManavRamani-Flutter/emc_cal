import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/user_activity_log.dart';
import '../../providers/production_provider.dart';
import '../../services/auth_service.dart';
import '../../services/backup/auto_backup_scheduler.dart';
import '../../services/backup/drive_sync_manager.dart';
import '../../services/drive/google_drive_auth_service.dart';
import '../../widgets/app_snack_bar.dart';

/// Desktop-only Admin screen for:
/// 1. Connecting the dedicated personal Google Drive & running Live + Daily/Weekly/Monthly/Yearly backups.
/// 2. Managing registered users, roles, Khata scopes, and device locks.
/// 3. Viewing Mobile user login & active-time audit logs (hidden on Mobile).
class DesktopDriveUsersScreen extends StatefulWidget {
  final bool isEmbedded;
  const DesktopDriveUsersScreen({super.key, this.isEmbedded = false});

  @override
  State<DesktopDriveUsersScreen> createState() => _DesktopDriveUsersScreenState();
}

class _DesktopDriveUsersScreenState extends State<DesktopDriveUsersScreen> {
  bool _driveConnected = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _initState();
  }

  Future<void> _initState() async {
    await AuthService.instance.loadLocalCache();
    await DriveSyncManager.instance.loadLocalSyncMeta();
    final signedIn = await GoogleDriveAuthService.instance.isSignedIn();
    if (mounted) {
      setState(() => _driveConnected = signedIn);
    }
    if (signedIn) {
      await DriveSyncManager.instance.pullActivityLogsOnDesktop();
    }
  }

  Future<void> _connectDrive() async {
    setState(() => _busy = true);
    try {
      await GoogleDriveAuthService.instance.connectInteractive();
      AutoBackupScheduler.instance.start();
      if (mounted) {
        setState(() => _driveConnected = true);
        AppSnackBar.showSuccess(context, message: 'Google Drive connected successfully.');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, message: 'Drive connect failed: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runBackup({bool mergeRemoteFirst = false}) async {
    setState(() => _busy = true);
    try {
      await DriveSyncManager.instance.backupDesktopToDrive(mergeRemoteFirst: mergeRemoteFirst);
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          message: 'Drive backup complete (LiveSync + Daily/Weekly/Monthly/Yearly archives updated).',
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, message: 'Backup failed: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshLogs() async {
    setState(() => _busy = true);
    try {
      await DriveSyncManager.instance.pullActivityLogsOnDesktop();
      if (mounted) {
        AppSnackBar.showSuccess(context, message: 'Mobile login & activity logs refreshed.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showUserDialog({AppUser? existing, required List<String> allKhatas}) async {
    final userCtrl = TextEditingController(text: existing?.username ?? '');
    final nameCtrl = TextEditingController(text: existing?.displayName ?? '');
    final passCtrl = TextEditingController();
    var role = existing?.role ?? UserRole.mobileViewer;
    var isActive = existing?.isActive ?? true;
    var allKhataAccess = existing?.hasAllKhatas ?? true;
    final selectedKhatas = <String>{
      if (existing != null && !existing.hasAllKhatas) ...existing.allowedKhatas,
    };
    var clearDevice = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Register New User' : 'Edit User (${existing.displayName})'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: userCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Username or Phone *',
                      hintText: 'e.g. 9876543210 or ramesh',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Display Name *',
                      hintText: 'e.g. Rameshbhai',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: existing == null ? 'PIN / Password *' : 'New PIN / Password (leave blank to keep)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<UserRole>(
                    initialValue: role,
                    decoration: const InputDecoration(labelText: 'Role', isDense: true),
                    items: UserRole.values
                        .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDlg(() => role = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  if (role == UserRole.mobileKhataViewer) ...[
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('All Khatas'),
                      value: allKhataAccess,
                      onChanged: (v) => setDlg(() => allKhataAccess = v),
                    ),
                    if (!allKhataAccess)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: allKhatas.map((k) {
                          final sel = selectedKhatas.contains(k);
                          return FilterChip(
                            label: Text(k),
                            selected: sel,
                            onSelected: (v) => setDlg(() {
                              if (v) {
                                selectedKhatas.add(k);
                              } else {
                                selectedKhatas.remove(k);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                  ],
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Account Active (Allow Login)'),
                    value: isActive,
                    onChanged: (v) => setDlg(() => isActive = v),
                  ),
                  if (existing?.boundDeviceId != null && existing!.boundDeviceId!.isNotEmpty)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Unbind Locked Phone'),
                      subtitle: Text('Current: ${existing.boundDeviceId}'),
                      value: clearDevice,
                      onChanged: (v) => setDlg(() => clearDevice = v ?? false),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (userCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) return;
                if (existing == null && passCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Save User'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      try {
        await AuthService.instance.upsertUser(
          existingUserId: existing?.userId,
          username: userCtrl.text.trim(),
          displayName: nameCtrl.text.trim(),
          newPassword: passCtrl.text.trim(),
          role: role,
          allowedKhatas: (role == UserRole.mobileKhataViewer && !allKhataAccess && selectedKhatas.isNotEmpty)
              ? selectedKhatas.toList()
              : const ['ALL'],
          isActive: isActive,
          clearBoundDevice: clearDevice,
        );
        if (_driveConnected) {
          await _runBackup(mergeRemoteFirst: false);
        }
      } catch (e) {
        if (mounted) AppSnackBar.showError(context, message: e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.boldHighlight(context);
    final provider = context.watch<ProductionProvider>();
    final allKhatas = provider.accounts.map((a) => a.name).toList();

    return AnimatedBuilder(
      animation: Listenable.merge([AuthService.instance, DriveSyncManager.instance]),
      builder: (context, _) {
        final syncStatus = DriveSyncManager.instance.status;
        final users = AuthService.instance.users;
        final logs = AuthService.instance.activityLogs;
        final activeNow = logs.where((l) => l.isRecentlyActive).map((l) => l.userId).toSet();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Google Drive Sync Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.cloud_done_rounded, color: _driveConnected ? AppTheme.successGreen : accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Google Drive Private Sync (Desktop Master -> Mobile Read-Only)',
                            style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: AppTheme.pillDecoration(
                            context,
                            color: _driveConnected ? AppTheme.successGreen : AppTheme.amberAccent,
                          ),
                          child: Text(
                            _driveConnected ? '2h Smart Auto-Backup ON' : 'Not Connected',
                            style: TextStyle(
                              fontSize: AppTheme.fontXsPlus,
                              fontWeight: FontWeight.bold,
                              color: _driveConnected ? AppTheme.successGreen : AppTheme.amberAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Encrypted snapshots are organized into LiveSync, Daily, Weekly, Monthly, and Yearly folders on your dedicated Gmail Drive. Drive archives are never deleted even if local app data is cleared.',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                    ),
                    if (syncStatus.lastSyncedAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Last Backup: ${DateFormat('dd-MM-yyyy hh:mm a').format(syncStatus.lastSyncedAt!)} • ${syncStatus.lastRecordCount} records',
                        style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: accent),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (!_driveConnected)
                          ElevatedButton.icon(
                            onPressed: _busy ? null : _connectDrive,
                            icon: const Icon(Icons.login_rounded, size: 16),
                            label: const Text('Connect Google Drive'),
                          )
                        else ...[
                          ElevatedButton.icon(
                            onPressed: (_busy || syncStatus.isSyncing) ? null : () => _runBackup(mergeRemoteFirst: false),
                            icon: const Icon(Icons.backup_rounded, size: 16),
                            label: const Text('Backup Now (All Tiers)'),
                          ),
                          OutlinedButton.icon(
                            onPressed: (_busy || syncStatus.isSyncing) ? null : () => _runBackup(mergeRemoteFirst: true),
                            icon: const Icon(Icons.merge_type_rounded, size: 16),
                            label: const Text('Merge Remote & Backup'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () async {
                                    await GoogleDriveAuthService.instance.signOut();
                                    if (mounted) setState(() => _driveConnected = false);
                                  },
                            icon: const Icon(Icons.logout_rounded, size: 16),
                            label: const Text('Disconnect Drive'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. Registered Users & Roles
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.manage_accounts_rounded, color: accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Registered Users & Roles (${users.length})',
                            style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _showUserDialog(allKhatas: allKhatas),
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                          label: const Text('Add User'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (users.isEmpty)
                      Text(
                        'No registered users yet. Add at least one Admin or Mobile Viewer account.',
                        style: TextStyle(color: AppTheme.textMuted(context)),
                      )
                    else
                      ...users.map((u) {
                        final isOnline = activeNow.contains(u.userId);
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 14,
                            backgroundColor: u.isActive ? accent.withValues(alpha: 0.16) : AppTheme.dangerRed.withValues(alpha: 0.16),
                            child: Icon(
                              isOnline ? Icons.circle : Icons.person_outline_rounded,
                              size: isOnline ? 10 : 16,
                              color: isOnline ? AppTheme.successGreen : (u.isActive ? accent : AppTheme.dangerRed),
                            ),
                          ),
                          title: Text(
                            '${u.displayName} (${u.username})',
                            style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                          ),
                          subtitle: Text(
                            '${u.role.label} • Khatas: ${u.hasAllKhatas ? "All" : u.allowedKhatas.join(", ")} • ${u.isActive ? "Active" : "DISABLED"}',
                            style: TextStyle(fontSize: AppTheme.fontXsPlus, color: u.isActive ? AppTheme.textSecondary(context) : AppTheme.dangerRed),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.edit_rounded, size: 18),
                            onPressed: () => _showUserDialog(existing: u, allKhatas: allKhatas),
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3. Desktop-Only Login & Activity Audit
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.history_toggle_off_rounded, color: accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Mobile Login & Active User Audit (Desktop Only)',
                            style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: (_busy || !_driveConnected) ? null : _refreshLogs,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Refresh Logs'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (logs.isEmpty)
                      Text(
                        'No user login or activity events recorded yet.',
                        style: TextStyle(color: AppTheme.textMuted(context)),
                      )
                    else
                      ...logs.take(30).map((l) {
                        final color = l.eventType == ActivityEventType.loginBlocked
                            ? AppTheme.dangerRed
                            : (l.isRecentlyActive ? AppTheme.successGreen : accent);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${l.displayName} [${l.roleCode}] • ${l.eventType.label} • ${l.deviceName}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                ),
                              ),
                              Text(
                                DateFormat('dd/MM hh:mm a').format(l.lastActiveAt),
                                style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textMuted(context)),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
