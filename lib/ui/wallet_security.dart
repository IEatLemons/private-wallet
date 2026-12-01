part of '../main.dart';

class _CancelledWalletApproval implements Exception {
  const _CancelledWalletApproval();
}

String _protectionError(BuildContext context, Object error) {
  final s = AppLocalizations.of(context);
  if (error is! WalletProtectedException) return s.securityStorageError;
  return switch (error.error) {
    WalletProtectionError.password => s.securityWrongPassword,
    WalletProtectionError.passwordLength => s.securityPasswordLength,
    WalletProtectionError.locked => s.securityLocked,
    WalletProtectionError.code => s.securityInvalidCode,
    WalletProtectionError.replay => s.securityUsedCode,
    WalletProtectionError.retry => s.securityRetry,
    WalletProtectionError.storage => s.securityStorageError,
  };
}

class _WalletLockPage extends StatefulWidget {
  const _WalletLockPage({
    required this.configured,
    required this.onSubmit,
    required this.omni,
    required this.showOmniStatus,
    required this.onOmniUnlock,
  });

  final bool configured, showOmniStatus;
  final Future<void> Function(String) onSubmit;
  final OmniBackground? omni;
  final ValueChanged<_OmniUnlockTarget> onOmniUnlock;

  @override
  State<_WalletLockPage> createState() => _WalletLockPageState();
}

class _WalletLockPageState extends State<_WalletLockPage> {
  final _passwordFocus = FocusNode();

  @override
  void dispose() {
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final configured = widget.configured;
    final s = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final background = theme.scaffoldBackgroundColor;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.34),
            radius: .75,
            colors: [
              Color.alphaBlend(
                colors.primary.withValues(alpha: .055),
                background,
              ),
              background,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 392),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 24,
                ),
                shrinkWrap: true,
                children: [
                  Center(
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colors.surface,
                            Color.alphaBlend(
                              colors.primary.withValues(alpha: .085),
                              colors.surface,
                            ),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: .16),
                        ),
                      ),
                      child: const Center(child: BrandMark()),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    configured ? s.securityLocked : s.securityCreatePassword,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!configured) ...[
                    const SizedBox(height: 8),
                    Text(
                      s.securitySetupHint,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _WalletVerificationForm<void>(
                    confirmation: !configured,
                    allowPasswordReveal: configured,
                    inlineSubmit: configured,
                    submitLabel: configured
                        ? s.securityUnlock
                        : s.securityCreatePassword,
                    passwordFocus: _passwordFocus,
                    onSubmit: (password, _, _) => widget.onSubmit(password),
                    onSuccess: (_) {},
                  ),
                  if (widget.omni case final jobs?) ...[
                    const SizedBox(height: 16),
                    _LockedOmniJobs(
                      background: jobs,
                      showStatus: widget.showOmniStatus,
                      onUnlock: (target) {
                        widget.onOmniUnlock(target);
                        _passwordFocus.requestFocus();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

typedef _VerificationSubmit<T> =
    Future<T> Function(String password, String code, String extra);

class _WalletVerificationForm<T> extends StatefulWidget {
  const _WalletVerificationForm({
    required this.submitLabel,
    required this.onSubmit,
    required this.onSuccess,
    this.factor = false,
    this.confirmation = false,
    this.allowPasswordReveal = false,
    this.inlineSubmit = false,
    this.passwordFocus,
    this.extraLabel,
    this.recovery = false,
    super.key,
  });

  final String submitLabel;
  final _VerificationSubmit<T> onSubmit;
  final ValueChanged<T> onSuccess;
  final bool factor, confirmation, recovery, allowPasswordReveal, inlineSubmit;
  final String? extraLabel;
  final FocusNode? passwordFocus;

  @override
  State<_WalletVerificationForm<T>> createState() =>
      _WalletVerificationFormState<T>();
}

class _WalletVerificationFormState<T>
    extends State<_WalletVerificationForm<T>> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _extra = TextEditingController();
  final _confirmation = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_password, _code, _extra, _confirmation]) {
      controller.clear();
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final password = _password.text;
    if (widget.confirmation && _confirmation.text != password) {
      setState(
        () => _error = AppLocalizations.of(context).securityPasswordMismatch,
      );
      return;
    }
    setState(() {
      _busy = true;
      _showPassword = false;
      _error = null;
    });
    try {
      final result = await widget.onSubmit(
        password,
        _code.text.trim(),
        _extra.text,
      );
      if (mounted) widget.onSuccess(result);
    } catch (error) {
      if (mounted) setState(() => _error = _protectionError(context, error));
    } finally {
      if (mounted) {
        _password.clear();
        _confirmation.clear();
        _code.clear();
        _extra.clear();
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const ValueKey('wallet-password-field'),
          controller: _password,
          focusNode: widget.passwordFocus,
          autofocus: true,
          obscureText: !_showPassword,
          enableSuggestions: false,
          autocorrect: false,
          enabled: !_busy,
          textInputAction:
              widget.factor || widget.confirmation || widget.extraLabel != null
              ? TextInputAction.next
              : TextInputAction.done,
          onSubmitted:
              widget.factor || widget.confirmation || widget.extraLabel != null
              ? null
              : (_) => _submit(),
          decoration: _passwordDecoration(context, s),
        ),
        if (widget.confirmation) ...[
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('wallet-password-confirmation'),
            controller: _confirmation,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(labelText: s.securityConfirmPassword),
          ),
        ],
        if (widget.factor) ...[
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('wallet-code-field'),
            controller: _code,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            enabled: !_busy,
            onSubmitted: widget.extraLabel == null ? (_) => _submit() : null,
            decoration: InputDecoration(labelText: s.securityCode),
          ),
        ],
        if (widget.extraLabel case final label?) ...[
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('wallet-extra-field'),
            controller: _extra,
            obscureText: widget.recovery || !widget.factor,
            enableSuggestions: false,
            autocorrect: false,
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(labelText: label),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (!widget.inlineSubmit) ...[
          const SizedBox(height: 20),
          _submitButton(),
          if (_busy) const LinearProgressIndicator(),
        ],
      ],
    );
  }

  InputDecoration _passwordDecoration(
    BuildContext context,
    AppLocalizations s,
  ) {
    final colors = Theme.of(context).colorScheme;
    final visibility = widget.allowPasswordReveal
        ? IconButton(
            tooltip: _showPassword
                ? s.securityHidePassword
                : s.securityShowPassword,
            iconSize: 19,
            color: colors.onSurfaceVariant,
            icon: Icon(
              _showPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: _busy
                ? null
                : () => setState(() => _showPassword = !_showPassword),
          )
        : null;
    if (!widget.inlineSubmit) {
      return InputDecoration(
        labelText: s.securityPassword,
        suffixIcon: visibility,
      );
    }
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: colors.outlineVariant.withValues(alpha: .65),
      ),
    );
    return InputDecoration(
      labelText: s.securityPassword,
      hintText: s.securityPassword,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      fillColor: colors.surface,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 14, 0, 14),
      enabledBorder: outline,
      disabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: BorderSide(
          color: colors.primary.withValues(alpha: .45),
          width: 1.5,
        ),
      ),
      suffixIcon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?visibility,
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(0, 6, 6, 6),
            child: _submitButton(),
          ),
        ],
      ),
    );
  }

  Widget _submitButton() => FilledButton(
    key: const ValueKey('wallet-verify-submit'),
    style: widget.inlineSubmit
        ? FilledButton.styleFrom(
            minimumSize: const Size(64, 42),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          )
        : null,
    onPressed: _busy ? null : _submit,
    child: widget.inlineSubmit && _busy
        ? const SizedBox.square(
            dimension: 15,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(widget.submitLabel),
  );
}

Future<T?> _verifyWallet<T>(
  BuildContext context, {
  required String title,
  required _VerificationSubmit<T> onSubmit,
  bool factor = false,
  String? extraLabel,
  bool recovery = false,
  Widget? instructions,
}) => showDialog<T>(
  context: context,
  barrierDismissible: false,
  builder: (context) {
    final s = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ?instructions,
              _WalletVerificationForm<T>(
                submitLabel: s.securityVerify,
                factor: factor,
                extraLabel: extraLabel,
                recovery: recovery,
                onSubmit: onSubmit,
                onSuccess: (value) => Navigator.pop(context, value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.manageCancel),
        ),
      ],
    );
  },
);

Future<bool> _bindWalletFactor(
  BuildContext context,
  WalletProtection protection,
) async {
  final s = AppLocalizations.of(context);
  final enrollment = protection.newEnrollment();
  final codes = await _verifyWallet<List<String>>(
    context,
    title: protection.hasFactor
        ? s.securityReplaceFactor
        : s.securityBindFactor,
    factor: protection.hasFactor,
    extraLabel: s.securityNewCode,
    instructions: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.securityScanFactor),
        const SizedBox(height: 12),
        Center(
          child: QrImageView(
            data: enrollment.uri.toString(),
            size: 184,
            backgroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        SelectableText(enrollment.secret),
        const SizedBox(height: 20),
      ],
    ),
    onSubmit: (password, code, extra) => protection.bindFactor(
      enrollment,
      password,
      extra.trim(),
      currentCode: code,
    ),
  );
  if (codes == null || !context.mounted) return false;
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(s.securityRecoveryCodes),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.securitySaveCodes),
                const SizedBox(height: 16),
                SelectableText(codes.join('\n')),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.securityCodesSaved),
            ),
          ],
        ),
      ) ==
      true;
}

Future<WalletApproval?> _reviewWalletOperation(
  BuildContext context,
  WalletProtection protection,
  WalletApprovalPurpose purpose,
  String intent,
) async {
  final s = AppLocalizations.of(context);
  final factor = purpose != WalletApprovalPurpose.transfer;
  if (factor && !protection.hasFactor) {
    final bound = await _bindWalletFactor(context, protection);
    if (!bound || !context.mounted) return null;
  }
  return _verifyWallet<WalletApproval>(
    context,
    title: factor ? s.securityConfirmSensitive : s.securityConfirmTransfer,
    factor: factor,
    onSubmit: (password, code, _) => protection.authorize(
      password,
      purpose,
      intent,
      code: factor ? code : null,
    ),
  );
}

class _WalletSecretDialog extends StatefulWidget {
  const _WalletSecretDialog({
    required this.secret,
    required this.mnemonic,
    required this.checkSession,
  });

  final String secret;
  final bool mnemonic;
  final VoidCallback checkSession;

  @override
  State<_WalletSecretDialog> createState() => _WalletSecretDialogState();
}

class _WalletSecretDialogState extends State<_WalletSecretDialog> {
  bool _visible = false;
  bool _copying = false;
  bool? _copied;

  bool _hasSession() {
    try {
      widget.checkSession();
      return true;
    } on WalletProtectedException {
      Navigator.of(context).pop();
      return false;
    }
  }

  void _toggleVisibility() {
    if (_hasSession()) setState(() => _visible = !_visible);
  }

  Future<void> _copy() async {
    if (_copying || !_hasSession()) return;
    setState(() => _copying = true);
    var copied = false;
    try {
      await Clipboard.setData(ClipboardData(text: widget.secret));
      copied = true;
    } catch (_) {
      // Keep the secret out of error messages from the platform clipboard.
    }
    if (!mounted) return;
    setState(() {
      _copying = false;
      _copied = copied;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final copyStatus = switch (_copied) {
      true => widget.mnemonic ? s.omniPoolSeedCopied : s.walletPrivateKeyCopied,
      false => s.walletSecretCopyFailed,
      null => null,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.mnemonic ? s.manageRevealPhrase : s.walletRevealPrivateKey,
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _visible
                  ? SelectableText(widget.secret)
                  : Text(s.walletSecretHidden),
            ),
            if (copyStatus != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    copyStatus,
                    style: TextStyle(
                      color: _copied == true
                          ? colors.onSurfaceVariant
                          : colors.error,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.msgClose),
        ),
        TextButton(
          onPressed: _toggleVisibility,
          child: Text(_visible ? s.walletHideSecret : s.walletShowSecret),
        ),
        FilledButton.icon(
          onPressed: _copying ? null : _copy,
          icon: const Icon(Icons.copy_outlined, size: 16),
          label: Text(
            widget.mnemonic ? s.omniPoolCopyMnemonic : s.walletCopyPrivateKey,
          ),
        ),
      ],
    );
  }
}

class _WalletSecuritySettings extends StatefulWidget {
  const _WalletSecuritySettings({required this.protection});
  final WalletProtection protection;

  @override
  State<_WalletSecuritySettings> createState() =>
      _WalletSecuritySettingsState();
}

class _WalletSecuritySettingsState extends State<_WalletSecuritySettings> {
  @override
  Widget build(BuildContext context) {
    final protection = widget.protection;
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (protection.hasLegacyCopies)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: Text(s.securityLegacyCopies),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.lock_outline),
          title: Text(s.securityChangePassword),
          onTap: () => _verifyWallet<bool>(
            context,
            title: s.securityChangePassword,
            factor: protection.hasFactor,
            extraLabel: s.securityNewPassword,
            recovery: true,
            onSubmit: (password, code, next) async {
              await protection.changePassword(password, next, code: code);
              return true;
            },
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.phonelink_lock_outlined),
          title: Text(
            protection.hasFactor
                ? s.securityReplaceFactor
                : s.securityBindFactor,
          ),
          subtitle: Text(
            protection.hasFactor
                ? s.securityFactorEnabled
                : s.securityFactorHint,
          ),
          onTap: () async {
            await _bindWalletFactor(context, protection);
            if (mounted) setState(() {});
          },
        ),
        if (protection.hasFactor)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.securityRecoverFactor),
            onTap: () async {
              final recovered = await _verifyWallet<bool>(
                context,
                title: s.securityRecoverFactor,
                extraLabel: s.securityRecoveryCode,
                recovery: true,
                onSubmit: (password, _, code) async {
                  await protection.recoverFactor(password, code);
                  return true;
                },
              );
              if (recovered == true && context.mounted) {
                await _bindWalletFactor(context, protection);
              }
              if (mounted) setState(() {});
            },
          ),
      ],
    );
  }
}
