import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/native_bridge.dart';

/// One-time setup of a child's tablet (Del I5): which of Android's special
/// permissions are still missing, with a button to the system page for each.
/// The status is read again whenever the app comes back to the foreground,
/// so it changes as soon as a permission has been granted.
///
/// "Restricted settings" and the maker's autostart setting cannot be read
/// by the app; they are only explained, with a button to the app's info page.
class SetupScreen extends StatefulWidget {
  final NativeBridge native;

  const SetupScreen({super.key, required this.native});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> with WidgetsBindingObserver {
  PermissionStatus? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final status = await widget.native.permissions();
    if (mounted) setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = _status;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.setupTitle)),
      body: status == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(l10n.setupIntro),
                    const SizedBox(height: 16),
                    // Android 13+ greys out the next two switches for apps
                    // that are not from an app store until this is allowed.
                    if (status.sdk == 0 || status.sdk >= 33)
                      _InfoTile(
                        title: l10n.setupRestricted,
                        help: l10n.setupRestrictedHelp,
                        onOpen: () =>
                            widget.native.openPermission(PermissionKind.appInfo),
                      ),
                    _PermissionTile(
                      title: l10n.setupUsageAccess,
                      help: l10n.setupUsageAccessHelp,
                      granted: status.usageAccess,
                      onOpen: () =>
                          widget.native.openPermission(PermissionKind.usageAccess),
                    ),
                    _PermissionTile(
                      title: l10n.setupOverlay,
                      help: l10n.setupOverlayHelp,
                      granted: status.overlay,
                      onOpen: () =>
                          widget.native.openPermission(PermissionKind.overlay),
                    ),
                    _PermissionTile(
                      title: l10n.setupNotifications,
                      help: l10n.setupNotificationsHelp,
                      granted: status.notifications,
                      onOpen: () => widget.native
                          .openPermission(PermissionKind.notifications),
                    ),
                    _PermissionTile(
                      title: l10n.setupBattery,
                      help: l10n.setupBatteryHelp,
                      granted: status.batteryUnrestricted,
                      onOpen: () => widget.native
                          .openPermission(PermissionKind.batteryUnrestricted),
                    ),
                    _InfoTile(
                      title: l10n.setupAutostart,
                      help: l10n.setupAutostartHelp,
                      onOpen: () =>
                          widget.native.openPermission(PermissionKind.appInfo),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final String title;
  final String help;
  final bool granted;
  final VoidCallback onOpen;

  const _PermissionTile({
    required this.title,
    required this.help,
    required this.granted,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Icon(
          granted ? Icons.check_circle : Icons.error_outline,
          color: granted ? Colors.green : colors.error,
        ),
        title: Text(title),
        subtitle: Text(
          '${granted ? l10n.setupGranted : l10n.setupMissing}\n$help',
        ),
        isThreeLine: true,
        trailing: granted
            ? null
            : FilledButton(onPressed: onOpen, child: Text(l10n.setupOpen)),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String title;
  final String help;
  final VoidCallback onOpen;

  const _InfoTile({required this.title, required this.help, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text(title),
        subtitle: Text(help),
        isThreeLine: true,
        trailing: OutlinedButton(
          onPressed: onOpen,
          child: Text(context.l10n.setupAppInfo),
        ),
      ),
    );
  }
}
