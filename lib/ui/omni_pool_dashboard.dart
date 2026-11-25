part of '../main.dart';

WalletTheme _omniDashboardTheme(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? WalletTheme.dark
    : WalletTheme.light;

enum _OmniBatchState { all, needsBackup, ready, automatic, uploaded, abandoned }

enum _OmniPlatformSection { overview, operations }

class _OmniDashboardBadge extends StatelessWidget {
  const _OmniDashboardBadge(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _OmniDashboardMetric extends StatelessWidget {
  const _OmniDashboardMetric({
    required this.title,
    required this.value,
    required this.label,
    required this.secondary,
    required this.icon,
    required this.accent,
    this.selected = false,
    this.onTap,
    this.warning,
    super.key,
  });

  final String title, value, label;
  final List<Widget> secondary;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback? onTap;
  final String? warning;

  @override
  Widget build(BuildContext context) {
    final theme = _omniDashboardTheme(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: onTap != null,
      selected: onTap == null ? null : selected,
      child: Material(
        color: theme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? accent : theme.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: theme.isDark ? .18 : .09,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, size: 17, color: accent),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: text.labelLarge?.copyWith(
                          color: theme.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (onTap != null)
                      Icon(Icons.chevron_right, size: 16, color: theme.muted),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      value,
                      style: text.headlineSmall?.copyWith(
                        color: theme.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(label, style: text.bodySmall),
                    if (warning case final warning?)
                      _OmniDashboardBadge(warning, theme.danger),
                  ],
                ),
                const SizedBox(height: 5),
                DefaultTextStyle(
                  style: (text.bodySmall ?? const TextStyle()).copyWith(
                    color: theme.isDark ? theme.muted : const Color(0xFF5E6A83),
                  ),
                  child: Wrap(spacing: 12, runSpacing: 4, children: secondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
