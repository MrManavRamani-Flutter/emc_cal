import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/backup/drive_sync_manager.dart';

/// Mandatory Login Screen on Mobile whenever Google Drive is connected.
/// Only registered, active users approved on Desktop can proceed to the Dashboard.
class MobileLoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  final VoidCallback? onReconnectDrive;

  const MobileLoginScreen({
    super.key,
    required this.onLoginSuccess,
    this.onReconnectDrive,
  });

  @override
  State<MobileLoginScreen> createState() => _MobileLoginScreenState();
}

class _MobileLoginScreenState extends State<MobileLoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final u = _userCtrl.text.trim();
    final p = _passCtrl.text.trim();
    if (u.isEmpty || p.isEmpty) {
      setState(() => _error = 'Enter username/phone and PIN.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final res = await AuthService.instance.login(
      username: u,
      password: p,
      isMobilePlatform: true,
      enforceDeviceLock: true,
    );

    if (!mounted) return;

    if (!res.success) {
      setState(() {
        _loading = false;
        _error = res.message;
      });
      return;
    }

    // Push general login/active timestamp to Drive (non-blocking).
    await DriveSyncManager.instance.pushUserActivityHeartbeat();

    if (!mounted) return;
    setState(() => _loading = false);
    widget.onLoginSuccess();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.boldHighlight(context);
    final syncStatus = DriveSyncManager.instance.status;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: accent.withValues(alpha: 0.14),
                          child: Icon(Icons.lock_person_rounded, color: accent),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Production Viewer Login',
                                style: TextStyle(
                                  fontSize: AppTheme.fontLg,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary(context),
                                ),
                              ),
                              Text(
                                'Read-Only Mobile Access',
                                style: TextStyle(
                                  fontSize: AppTheme.fontXsPlus,
                                  color: AppTheme.textMuted(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (syncStatus.isSyncing)
                      const LinearProgressIndicator(minHeight: 2),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerRed.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.dangerRed.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppTheme.dangerRed,
                            fontSize: AppTheme.fontSmPlus,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextField(
                      controller: _userCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Username or Phone',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'PIN / Password',
                        prefixIcon: const Icon(Icons.key_rounded),
                        isDense: true,
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, size: 18),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        _loading ? 'Verifying...' : 'Login to Dashboard',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (widget.onReconnectDrive != null) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _loading ? null : widget.onReconnectDrive,
                        icon: const Icon(Icons.cloud_sync_rounded, size: 16),
                        label: const Text('Sync / Reconnect Google Drive'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
