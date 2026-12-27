import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../presentation/providers/providers.dart';
import '../views/pages/SubscriptionPlan.dart';
import '../views/pages/EmployeeManagementPage.dart';

class SettingsDrawer extends ConsumerWidget {
  const SettingsDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final isDarkMode = theme.brightness == Brightness.dark;
    final authState = ref.watch(authProvider);
    final isAdmin = authState.user?.role == 'admin';

    return Material(
      color: colors.surface,
      elevation: 0,
      child: Container(
        height: double.infinity,
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(
            left: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Header fixe ──────────────────────────
              _DrawerHeader(colors: colors, text: text),

              // ── Contenu scrollable ───────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    // ── Administration (visible uniquement pour les admins) ───
                    if (isAdmin) ...[
                      _SectionLabel(
                        label: "Administration",
                        text: text,
                        colors: colors,
                      ),
                      const SizedBox(height: 6),
                      _SettingsCard(
                        colors: colors,
                        children: [
                          _SettingsTile(
                            icon: Icons.people_alt_outlined,
                            title: "Gestion des employés",
                            subtitle:
                                "Ajouter, supprimer, configurer les droits",
                            colors: colors,
                            text: text,
                            onTap: () {
                              Navigator.of(context).pop();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const EmployeeManagementPage(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],

                    // ── Abonnement ───────────────────────
                    _SectionLabel(
                      label: "Abonnement".tr(),
                      text: text,
                      colors: colors,
                    ),
                    const SizedBox(height: 6),
                    _SubscriptionBanner(
                      colors: colors,
                      text: text,
                      context: context,
                    ),
                    const SizedBox(height: 24),

                    // ── Apparence ────────────────────────
                    _SectionLabel(
                      label: "Apparence".tr(),
                      text: text,
                      colors: colors,
                    ),
                    const SizedBox(height: 6),
                    _SettingsCard(
                      colors: colors,
                      children: [
                        _ThemeToggleTile(
                          isDarkMode: isDarkMode,
                          colors: colors,
                          text: text,
                          onToggle: () =>
                              ref.read(themeProvider.notifier).toggleTheme(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── Préférences ──────────────────────
                    _SectionLabel(
                      label: "Préférences".tr(),
                      text: text,
                      colors: colors,
                    ),
                    const SizedBox(height: 6),
                    _SettingsCard(
                      colors: colors,
                      children: [
                        _SettingsTile(
                          icon: Icons.language_outlined,
                          title: "language".tr(),
                          subtitle: context.locale.languageCode == 'fr'
                              ? "french".tr()
                              : "english".tr(),
                          colors: colors,
                          text: text,
                          onTap: () {
                            final newLocale =
                                context.locale.languageCode == 'fr'
                                ? const Locale('en')
                                : const Locale('fr');
                            context.setLocale(newLocale);
                          },
                        ),
                        _Divider(colors: colors),
                        _SettingsTile(
                          icon: Icons.notifications_outlined,
                          title: "Notifications",
                          subtitle: "Activées",
                          colors: colors,
                          text: text,
                          onTap: () {
                            // TODO: gérer les notifications
                          },
                        ),
                        _Divider(colors: colors),
                        _SettingsTile(
                          icon: Icons.picture_as_pdf_outlined,
                          title: "Export PDF",
                          subtitle: "Partager les factures en PDF",
                          colors: colors,
                          text: text,
                          onTap: () {
                            // TODO: implémenter les préférences d'export PDF
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── À propos ─────────────────────────
                    _SectionLabel(
                      label: "À propos".tr(),
                      text: text,
                      colors: colors,
                    ),
                    const SizedBox(height: 6),
                    _SettingsCard(
                      colors: colors,
                      children: [
                        _SettingsTile(
                          icon: Icons.info_outline_rounded,
                          title: "Version de l'application",
                          subtitle: "v1.0.0",
                          colors: colors,
                          text: text,
                          showChevron: false,
                        ),
                        _Divider(colors: colors),
                        _SettingsTile(
                          icon: Icons.privacy_tip_outlined,
                          title: "Politique de confidentialité",
                          colors: colors,
                          text: text,
                          onTap: () {},
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.colors, required this.text});

  final ColorScheme colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.tune_rounded, size: 18, color: colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Paramètres".tr(),
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
                letterSpacing: -0.2,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.close_rounded,
              color: colors.onSurfaceVariant,
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
            style: IconButton.styleFrom(
              backgroundColor: colors.surfaceContainerLow,
              minimumSize: const Size(36, 36),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Section label
// ─────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.label,
    required this.text,
    required this.colors,
  });

  final String label;
  final TextTheme text;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: text.labelSmall?.copyWith(
        color: colors.onSurfaceVariant,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        fontSize: 10,
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Card container
// ─────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.colors, required this.children});

  final ColorScheme colors;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

// ─────────────────────────────────────────────
// Subscription banner
// ─────────────────────────────────────────────

class _SubscriptionBanner extends StatelessWidget {
  const _SubscriptionBanner({
    required this.colors,
    required this.text,
    required this.context,
  });

  final ColorScheme colors;
  final TextTheme text;
  final BuildContext context;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SubscriptionPage()),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.primaryContainer,
              colors.primaryContainer.withValues(alpha: 0.7),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                color: colors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Mon abonnement",
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Gérer votre plan",
                    style: text.bodySmall?.copyWith(
                      color: colors.onPrimaryContainer.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: colors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Theme toggle tile
// ─────────────────────────────────────────────

class _ThemeToggleTile extends StatelessWidget {
  const _ThemeToggleTile({
    required this.isDarkMode,
    required this.colors,
    required this.text,
    required this.onToggle,
  });

  final bool isDarkMode;
  final ColorScheme colors;
  final TextTheme text;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
              color: colors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Mode sombre",
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                Text(
                  isDarkMode ? "Activé" : "Désactivé",
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: isDarkMode, onChanged: (_) => onToggle()),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Generic settings tile
// ─────────────────────────────────────────────

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.colors,
    required this.text,
    this.subtitle,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final ColorScheme colors;
  final TextTheme text;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: colors.primary, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (showChevron && onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                size: 18,
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Internal divider
// ─────────────────────────────────────────────

class _Divider extends StatelessWidget {
  const _Divider({required this.colors});
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 52,
      color: colors.outlineVariant.withValues(alpha: 0.4),
    );
  }
}
