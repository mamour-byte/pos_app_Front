import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../presentation/providers/providers.dart';
import '../views/pages/SubscriptionPlan.dart';

class SettingsDrawer extends ConsumerWidget {
  const SettingsDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final isDarkMode = theme.brightness == Brightness.dark;
    final width = MediaQuery.of(context).size.width * 0.75;

    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        elevation: 12,
        color: colors.surface,
        child: Container(
          width: width,
          height: double.infinity,
          padding: const EdgeInsets.all(24),
          child: ListView(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Paramètres".tr(),
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 32),
              Text(
                "Abonnement".tr(),
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              ListTile(
                leading: const Icon(Icons.add_box),
                title: const Text("Abonnement"),
                subtitle: const Text("gerer votre abonemant"),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SubscriptionPage()),
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                "Apparence".tr(),
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Mode sombre"),
                value: isDarkMode,
                onChanged: (_) =>
                    ref.read(themeProvider.notifier).toggleTheme(),
                secondary: const Icon(Icons.dark_mode),
              ),
              const SizedBox(height: 24),
              Text(
                "Préférences".tr(),
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text("language".tr()),
                subtitle: Text(
                  context.locale.languageCode == 'fr'
                      ? "french".tr()
                      : "english".tr(),
                ),
                onTap: () {
                  final newLocale = context.locale.languageCode == 'fr'
                      ? const Locale('en')
                      : const Locale('fr');
                  context.setLocale(newLocale);
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications),
                title: const Text("Notifications"),
                subtitle: const Text("Activées"),
                onTap: () {
                  // TODO: gérer les notifications
                },
              ),
              const SizedBox(height: 24),
              Text(
                "À propos".tr(),
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text("Version de l'application"),
                subtitle: const Text("v1.0.0"),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip),
                title: const Text("Politique de confidentialité"),
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
