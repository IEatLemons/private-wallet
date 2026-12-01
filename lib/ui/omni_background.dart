part of '../main.dart';

Future<void> _showOmniBackgroundControl(
  BuildContext context, {
  required WalletVault vault,
  required String grantId,
  required OmniJobKind kind,
  required Future<void> Function(WalletApproval) enable,
}) => showDialog<void>(
  context: context,
  builder: (_) => _OmniBackgroundControl(
    vault: vault,
    grantId: grantId,
    kind: kind,
    enable: enable,
  ),
);

class _OmniBackgroundControl extends StatefulWidget {
  const _OmniBackgroundControl({
    required this.vault,
    required this.grantId,
    required this.kind,
    required this.enable,
  });

  final WalletVault vault;
  final String grantId;
  final OmniJobKind kind;
  final Future<void> Function(WalletApproval) enable;

  @override
  State<_OmniBackgroundControl> createState() => _OmniBackgroundControlState();
}

class _OmniBackgroundControlState extends State<_OmniBackgroundControl> {
  Timer? _poll;
  Map<Object?, Object?> _data = const {};
  bool _working = false;
  String? _error;

  bool get _granted => (_data['grants'] as List? ?? const []).any(
    (row) => (row as Map)['id'] == widget.grantId,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_working) unawaited(_refresh());
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final data = await widget.vault.background.status();
      if (mounted) setState(() => _data = data);
    } catch (error) {
      if (mounted) setState(() => _error = _fundError(context, error));
    }
  }

  Future<void> _change({bool register = false}) async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      if (register) {
        await widget.vault.background.install();
      } else if (_granted) {
        await widget.vault.background.revoke(widget.grantId);
      } else {
        final approval = await _reviewWalletOperation(
          context,
          widget.vault.protection!,
          WalletApprovalPurpose.configure,
          widget.grantId,
        );
        if (!mounted || approval == null) return;
        await widget.enable(approval);
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error =
              error is FundsException &&
                  error.code == 'background_install_failed'
              ? AppLocalizations.of(context).backgroundInstallFailed
              : _fundError(context, error),
        );
      }
    } finally {
      if (mounted) {
        await _refresh();
        if (mounted) setState(() => _working = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final service = _data['service'];
    final run = (_data['runs'] as List? ?? const [])
        .whereType<Map>()
        .where((row) => row['id'] == widget.grantId)
        .firstOrNull;
    return AlertDialog(
      title: Text(switch (widget.kind) {
        OmniJobKind.presence => s.backgroundPresence,
        OmniJobKind.refill => s.backgroundRefill,
        OmniJobKind.sweep => s.backgroundSweep,
      }),
      content: SizedBox(
        width: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(switch (widget.kind) {
              OmniJobKind.presence => s.backgroundPresenceHint,
              OmniJobKind.refill => s.backgroundRefillHint,
              OmniJobKind.sweep => s.backgroundSweepHint,
            }),
            const SizedBox(height: 16),
            Text(switch (service) {
              'enabled' => s.backgroundEnabled,
              'approval' => s.backgroundApproval,
              'off' => s.backgroundOff,
              'unavailable' => s.backgroundUnavailable,
              'missing' => s.backgroundMissing,
              _ => s.msgSyncing,
            }),
            if (_data['${widget.kind.name}Paused'] == true)
              Text(s.omniLockPaused),
            if (run?['updated_at'] case final int millis)
              Text(
                DateFormat.yMd().add_jm().format(
                  DateTime.fromMillisecondsSinceEpoch(millis),
                ),
              ),
            if (run?['status'] case final String code)
              Text(
                code == 'heartbeat_sent'
                    ? s.backgroundPresenceSent
                    : _ft(context, code) == '—'
                    ? code
                    : _ft(context, code),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_working) const LinearProgressIndicator(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _working ? null : () => Navigator.pop(context),
          child: Text(s.msgClose),
        ),
        if (service == 'approval')
          TextButton(
            onPressed: _working ? null : widget.vault.background.openSettings,
            child: Text(s.backgroundSettings),
          ),
        if (_granted && service == 'off')
          TextButton(
            onPressed: _working ? null : () => _change(register: true),
            child: Text(s.backgroundInstallRetry),
          ),
        FilledButton(
          onPressed:
              _working ||
                  service == null ||
                  service == 'unavailable' ||
                  service == 'missing'
              ? null
              : _change,
          child: Text(_granted ? s.backgroundRevoke : s.backgroundAuthorize),
        ),
      ],
    );
  }
}

String _omniJobLabel(AppLocalizations s, OmniJobKind kind) => switch (kind) {
  OmniJobKind.presence => s.omniLockPresence,
  OmniJobKind.refill => s.omniLockRefill,
  OmniJobKind.sweep => s.omniLockSweep,
};

String _omniJobStatus(AppLocalizations s, OmniJobState? status) =>
    switch (status) {
      OmniJobState.off => s.omniLockOff,
      OmniJobState.online => s.omniLockOnline,
      OmniJobState.approval => s.omniGuideApproval,
      OmniJobState.waiting => s.omniLockWaiting,
      OmniJobState.paused => s.omniLockPaused,
      null => s.omniLockUnknown,
    };

enum _OmniUnlockTarget { presence, refill, sweep, resume }

class _LockedOmniJobs extends StatefulWidget {
  const _LockedOmniJobs({
    required this.background,
    required this.showStatus,
    required this.onUnlock,
  });

  final OmniBackground background;
  final bool showStatus;
  final ValueChanged<_OmniUnlockTarget> onUnlock;

  @override
  State<_LockedOmniJobs> createState() => _LockedOmniJobsState();
}

class _LockedOmniJobsState extends State<_LockedOmniJobs> {
  final _overview = ValueNotifier<OmniLockOverview?>(null);
  Timer? _poll;
  bool _reading = false;
  bool _changing = false;

  @override
  void initState() {
    super.initState();
    if (widget.showStatus) {
      unawaited(_refresh());
      _poll = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _overview.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_reading || _changing) return;
    _reading = true;
    try {
      final overview = await widget.background.lockOverview();
      if (mounted && !_changing) _overview.value = overview;
    } catch (_) {
      if (mounted && !_changing) _overview.value = null;
    } finally {
      _reading = false;
    }
  }

  Future<void> _pause(OmniJobKind kind) async {
    _changing = true;
    try {
      await widget.background.pauseJob(kind);
    } finally {
      _changing = false;
      if (mounted && widget.showStatus) unawaited(_refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Center(
      child: ValueListenableBuilder(
        valueListenable: _overview,
        builder: (context, overview, _) {
          final phase = overview?.phase;
          final summary = widget.showStatus && phase != null
              ? _omniPhaseLabel(s, phase)
              : null;
          return TextButton(
            key: const ValueKey('lock-omni-controls'),
            style: TextButton.styleFrom(
              foregroundColor: colors.onSurfaceVariant,
              backgroundColor: colors.primary.withValues(alpha: .045),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            ),
            onPressed: () async {
              final target = await showDialog<_OmniUnlockTarget>(
                context: context,
                barrierColor: Colors.black.withValues(alpha: .19),
                builder: (_) => _OmniLockJobsDialog(
                  overview: _overview,
                  showStatus: widget.showStatus,
                  supportedJobs: widget.background.supportedJobs,
                  onPause: _pause,
                  openSystemSettings: widget.background.openSettings,
                ),
              );
              if (mounted && target != null) widget.onUnlock(target);
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    s.omniLockControls,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (summary != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.circle, size: 4, color: colors.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(summary, style: theme.textTheme.bodySmall),
                  ),
                ],
                const SizedBox(width: 5),
                const Icon(Icons.expand_more, size: 15),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _omniPhaseLabel(AppLocalizations s, OmniBackgroundPhase phase) =>
    switch (phase) {
      OmniBackgroundPhase.checkingInventory => s.omniActivityCheckingInventory,
      OmniBackgroundPhase.syncingAddresses => s.omniActivitySyncingAddresses,
      OmniBackgroundPhase.refilling => s.omniActivityRefilling,
      OmniBackgroundPhase.reconciling => s.omniActivityReconciling,
      OmniBackgroundPhase.checkingCollection =>
        s.omniActivityCheckingCollection,
      OmniBackgroundPhase.collecting => s.omniActivityCollecting,
    };

class _OmniLockOverviewPanel extends StatelessWidget {
  const _OmniLockOverviewPanel(this.overview);

  final OmniLockOverview? overview;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final snapshot = overview;
    final total = snapshot?.connectionCount;
    final checked = snapshot?.lastChecked;
    final heartbeat = snapshot?.lastHeartbeat;
    final phase = snapshot?.phase;
    final started = snapshot?.startedAt;
    final jobs = snapshot?.jobs;
    final connection = switch (total) {
      null => s.omniActivityNoConnectionRecord,
      0 => s.omniActivityNoConnections,
      _ when snapshot!.checkedCount == 0 => s.omniActivityNotChecked,
      _ => s.omniActivityConnected(snapshot.connectedCount, total),
    };
    final noAuthorizedJobs =
        jobs?.isNotEmpty == true &&
        jobs!.values.every((state) => state == OmniJobState.off);
    final activity = phase != null
        ? _omniPhaseLabel(s, phase)
        : snapshot?.idle == true || noAuthorizedJobs
        ? s.omniActivityIdle
        : s.omniActivityUnknown;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    String localTime(DateTime stamp) {
      final local = stamp.toLocal();
      final sameDay =
          local.year == now.year &&
          local.month == now.month &&
          local.day == now.day;
      final format = sameDay
          ? DateFormat.Hm(locale)
          : DateFormat.yMd(locale).add_Hm();
      return format.format(local);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Column(
        children: [
          _row(
            theme,
            Icons.link_rounded,
            s.omniActivityConnection,
            connection,
            heartbeat != null
                ? s.omniActivityLastHeartbeat(localTime(heartbeat))
                : checked != null
                ? s.omniActivityLastChecked(localTime(checked))
                : null,
          ),
          Divider(
            height: 13,
            color: colors.outlineVariant.withValues(alpha: .5),
          ),
          _row(
            theme,
            Icons.pending_actions_outlined,
            s.omniActivityCurrentTask,
            activity,
            phase == null || started == null
                ? null
                : s.omniActivityStarted(localTime(started)),
          ),
        ],
      ),
    );
  }

  Widget _row(
    ThemeData theme,
    IconData icon,
    String label,
    String value,
    String? time,
  ) {
    final colors = theme.colorScheme;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      horizontalTitleGap: 10,
      minLeadingWidth: 18,
      leading: Icon(icon, size: 18, color: colors.onSurfaceVariant),
      title: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: theme.textTheme.titleSmall),
          if (time != null)
            Text(
              time,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _OmniLockJobsDialog extends StatefulWidget {
  const _OmniLockJobsDialog({
    required this.overview,
    required this.showStatus,
    required this.supportedJobs,
    required this.onPause,
    required this.openSystemSettings,
  });

  final ValueListenable<OmniLockOverview?> overview;
  final bool showStatus;
  final List<OmniJobKind> supportedJobs;
  final Future<void> Function(OmniJobKind) onPause;
  final Future<void> Function() openSystemSettings;

  @override
  State<_OmniLockJobsDialog> createState() => _OmniLockJobsDialogState();
}

class _OmniLockJobsDialogState extends State<_OmniLockJobsDialog> {
  OmniJobKind? _pausing;
  String? _feedback;
  bool _failed = false;

  Future<void> _confirmPause(OmniJobKind kind, String label) async {
    final s = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(label),
        content: Text(s.omniLockPauseHint),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            key: const ValueKey('lock-confirm-pause'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.omniLockPauseAction),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _pausing = kind;
      _feedback = null;
    });
    try {
      await widget.onPause(kind);
      _failed = false;
      if (!widget.showStatus) {
        _feedback = s.omniLockPauseDone(_omniJobLabel(s, kind));
      }
    } catch (_) {
      _failed = true;
      _feedback = s.omniLockPauseFailed;
    } finally {
      if (mounted) setState(() => _pausing = null);
    }
  }

  Future<void> _openSystemSettings() async {
    try {
      await widget.openSystemSettings();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _feedback = AppLocalizations.of(context).omniGuideSettingsFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AlertDialog(
      title: Row(
        children: [
          Expanded(
            child: Text(
              s.omniLockControls,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('lock-omni-close'),
            tooltip: s.msgClose,
            icon: Icon(Icons.close, size: 19, color: colors.onSurfaceVariant),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      titlePadding: const EdgeInsetsDirectional.fromSTEB(20, 10, 10, 4),
      contentPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: ValueListenableBuilder(
          valueListenable: widget.overview,
          builder: (context, overview, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.showStatus) _OmniLockOverviewPanel(overview),
              if (!widget.showStatus)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.omniGuideHidden,
                          style: theme.textTheme.bodySmall,
                        ),
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(context, _OmniUnlockTarget.refill),
                          child: Text(s.omniGuideUnlockSetup),
                        ),
                      ],
                    ),
                  ),
                ),
              for (final kind in widget.supportedJobs) ...[
                if (kind != widget.supportedJobs.first)
                  const SizedBox(height: 6),
                _jobRow(context, kind, overview?.jobs[kind]),
              ],
              if (_feedback case final message?)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _failed
                              ? colors.error
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _jobRow(BuildContext context, OmniJobKind kind, OmniJobState? state) {
    final s = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final action = switch (kind) {
      OmniJobKind.presence => s.omniLockPausePresence,
      OmniJobKind.refill => s.omniLockPauseRefill,
      OmniJobKind.sweep => s.omniLockPauseSweep,
    };
    final status = widget.showStatus ? state : null;
    final setup = switch (kind) {
      OmniJobKind.presence => _OmniUnlockTarget.presence,
      OmniJobKind.refill => _OmniUnlockTarget.refill,
      OmniJobKind.sweep => _OmniUnlockTarget.sweep,
    };
    final showPause =
        !widget.showStatus ||
        status == OmniJobState.online ||
        status == OmniJobState.waiting ||
        status == OmniJobState.approval;
    final showGuide = widget.showStatus && status != OmniJobState.online;
    final guidance = !widget.showStatus
        ? null
        : status == OmniJobState.approval
        ? s.omniGuideAllowInSettings
        : _omniJobStatus(s, status);
    final details = Row(
      children: [
        Icon(
          switch (kind) {
            OmniJobKind.presence => Icons.link_rounded,
            OmniJobKind.refill => Icons.sync_rounded,
            OmniJobKind.sweep => Icons.call_merge_rounded,
          },
          size: 18,
          color: colors.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_omniJobLabel(s, kind), style: theme.textTheme.titleSmall),
              if (guidance != null) ...[
                const SizedBox(height: 3),
                Text(
                  guidance,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    final actions = [
      if (showGuide)
        TextButton(
          key: ValueKey('lock-guide-${kind.name}'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: _pausing != null
              ? null
              : status == OmniJobState.approval
              ? _openSystemSettings
              : () => Navigator.pop(
                  context,
                  status == OmniJobState.paused
                      ? _OmniUnlockTarget.resume
                      : setup,
                ),
          child: Text(switch (status) {
            OmniJobState.approval => s.omniGuideOpenSettings,
            OmniJobState.paused => s.omniGuideUnlockResume,
            _ => s.omniGuideUnlockSetup,
          }, textAlign: TextAlign.center),
        ),
      if (showPause)
        Tooltip(
          message: action,
          child: TextButton(
            key: ValueKey('lock-pause-${kind.name}'),
            style: TextButton.styleFrom(
              foregroundColor: colors.onSurface,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            ),
            onPressed: _pausing != null
                ? null
                : () => _confirmPause(kind, action),
            child: _pausing == kind
                ? const SizedBox.square(
                    dimension: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(s.omniLockPauseAction),
          ),
        ),
    ];
    final stack =
        MediaQuery.sizeOf(context).width < 420 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.25;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 6, 6),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .045),
        borderRadius: BorderRadius.circular(13),
      ),
      child: stack
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                Wrap(alignment: WrapAlignment.end, children: actions),
              ],
            )
          : Row(
              children: [
                Expanded(child: details),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: actions,
                  ),
                ),
              ],
            ),
    );
  }
}

class _OmniResumeSettings extends StatefulWidget {
  const _OmniResumeSettings({required this.vault, required this.onResumed});

  final WalletVault vault;
  final Future<void>? Function() onResumed;

  @override
  State<_OmniResumeSettings> createState() => _OmniResumeSettingsState();
}

class _OmniResumeSettingsState extends State<_OmniResumeSettings> {
  late Future<Map<OmniJobKind, OmniJobState>> _state = widget.vault.background
      .lockState();
  bool _resuming = false;

  Future<void> _resume() async {
    setState(() => _resuming = true);
    try {
      final approval = await _reviewWalletOperation(
        context,
        widget.vault.protection!,
        WalletApprovalPurpose.configure,
        OmniBackground.resumeScope,
      );
      if (!mounted || approval == null) return;
      await widget.vault.background.resumeJobs(approval);
      await widget.onResumed();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_fundError(context, error))));
      }
    } finally {
      if (mounted) {
        setState(() {
          _resuming = false;
          _state = widget.vault.background.lockState();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return FutureBuilder(
      future: _state,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text(s.omniLockUnknown);
        final states = snapshot.data;
        if (states == null) return const SizedBox.shrink();
        if (!states.containsValue(OmniJobState.paused)) {
          return Text(s.omniLockNoPauses);
        }
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            onPressed: _resuming ? null : _resume,
            child: Text(s.omniLockResume),
          ),
        );
      },
    );
  }
}
