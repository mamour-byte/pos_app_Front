import 'package:flutter/material.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/custom_loader.dart';
import '../../models/user.dart';
import '../../services/user_services.dart';
import 'CreditNotesListPage.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  late Future<User?> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = _fetchUser();
  }

  Future<User?> _fetchUser() async {
    final response = await getUserDetail();
    if (response.error == null) {
      return response.data as User;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) navigateToLogin(context);
    });
    return null;
  }

  String _initials(String? name) {
    if (name == null || name.isEmpty) return 'U';
    return name
        .trim()
        .split(' ')
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(title: const Text("Profil"), centerTitle: true),
      body: FutureBuilder<User?>(
        future: _userFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CustomLoader());
          }
          final user = snapshot.data;
          if (user == null) return const SizedBox.shrink();
          return _PageBody(user: user, initials: _initials(user.name));
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Page body
// ─────────────────────────────────────────────
class _PageBody extends StatelessWidget {
  const _PageBody({required this.user, required this.initials});
  final User user;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: _HeroSection(user: user, initials: initials),
        ),
        SliverToBoxAdapter(child: _StatusBar()),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
        SliverToBoxAdapter(
          child: _SectionGroup(
            label: 'Informations personnelles',
            children: [
              _InfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Nom complet',
                value: user.name ?? 'Non renseigné',
              ),
              _InfoRow(
                icon: Icons.mail_outline_rounded,
                label: 'Adresse email',
                value: user.email ?? 'Non renseigné',
                mono: true,
              ),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: 'Téléphone',
                value: user.phone ?? 'Non renseigné',
                mono: true,
                isLast: true,
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        SliverToBoxAdapter(
          child: _SectionGroup(
            label: 'Entreprise',
            children: [
              _InfoRow(
                icon: Icons.business_outlined,
                label: "Nom de l'entreprise",
                value: user.company?.name ?? 'Non renseigné',
              ),
              _InfoRow(
                icon: Icons.location_on_outlined,
                label: 'Adresse',
                value: user.company?.address ?? 'Non renseigné',
              ),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: 'Téléphone entreprise',
                value: user.company?.phone ?? 'Non renseigné',
                mono: true,
                isLast: true,
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        SliverToBoxAdapter(
          child: _SectionGroup(
            label: 'Compte',
            children: [
              _ActionRow(
                icon: Icons.edit_outlined,
                title: 'Modifier le profil',
                subtitle: 'Mettre à jour vos informations',
                onTap: () => _showEditSheet(context, user),
              ),
              _ActionRow(
                icon: Icons.receipt_long_outlined,
                title: 'Avoirs',
                subtitle: 'Voir les avoirs générés',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CreditNotesListPage(),
                    ),
                  );
                },
              ),
              _ActionRow(
                icon: Icons.logout_outlined,
                title: 'Se déconnecter',
                subtitle: 'Fermer votre session',
                isDestructive: true,
                isLast: true,
                onTap: () => _showLogoutDialog(context),
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }

  void _showEditSheet(BuildContext context, User user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditBottomSheet(user: user),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => _LogoutDialog());
  }
}

// ─────────────────────────────────────────────
// Hero section
// ─────────────────────────────────────────────
class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.user, required this.initials});
  final User user;
  final String initials;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      color: colors.surface,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          Stack(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.primary.withOpacity(0.25),
                    width: 2,
                  ),
                ),
                padding: const EdgeInsets.all(3),
                child: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Text(
                    initials,
                    style: text.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w500,
                      letterSpacing: .5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            user.name ?? 'Utilisateur',
            style: text.titleLarge?.copyWith(
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            user.company?.name ?? 'Aucune entreprise',
            style: text.bodyMedium?.copyWith(
              color: colors.onSurface.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 16),
          // Pills
          Wrap(
            spacing: 8,
            children: [
              _Pill(
                icon: Icons.store_outlined,
                label: 'POS Pro',
                colors: colors,
              ),
              _Pill(
                icon: Icons.verified_outlined,
                label: 'Vérifié',
                colors: colors,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.colors});
  final IconData icon;
  final String label;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colors.onSurface.withOpacity(0.5)),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.onSurface.withOpacity(0.55),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Status bar
// ─────────────────────────────────────────────
class _StatusBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: Colors.green.shade500,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Session active',
              style: TextStyle(
                fontSize: 13,
                color: colors.onSurface.withOpacity(0.55),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'En ligne',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Colors.green.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Section group
// ─────────────────────────────────────────────
class _SectionGroup extends StatelessWidget {
  const _SectionGroup({required this.label, required this.children});
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: .8,
                color: colors.onSurface.withOpacity(0.4),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.outlineVariant, width: 0.5),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Info row
// ─────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.mono = false,
    this.isLast = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool mono;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: colors.onSurface.withOpacity(0.45),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurface.withOpacity(0.45),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 14,
                        color: colors.onSurface,
                        fontFamily: mono ? 'monospace' : null,
                        letterSpacing: mono ? -.2 : null,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            thickness: 0.5,
            indent: 64,
            endIndent: 0,
            color: colors.outlineVariant,
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Action row
// ─────────────────────────────────────────────
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDestructive = false,
    this.isLast = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = isDestructive ? colors.error : colors.primary;

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: isLast
              ? const BorderRadius.vertical(bottom: Radius.circular(12))
              : BorderRadius.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurface.withOpacity(0.45),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colors.onSurface.withOpacity(0.3),
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            thickness: 0.5,
            indent: 64,
            endIndent: 0,
            color: colors.outlineVariant,
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Edit bottom sheet
// ─────────────────────────────────────────────
class _EditBottomSheet extends StatefulWidget {
  const _EditBottomSheet({required this.user});
  final User user;

  @override
  State<_EditBottomSheet> createState() => _EditBottomSheetState();
}

class _EditBottomSheetState extends State<_EditBottomSheet> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _companyName;
  late final TextEditingController _companyAddress;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.user.name);
    _email = TextEditingController(text: widget.user.email);
    _companyName = TextEditingController(text: widget.user.company?.name ?? '');
    _companyAddress = TextEditingController(
      text: widget.user.company?.address ?? '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _companyName.dispose();
    _companyAddress.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    final success = await updateUserProfile(
      name: _name.text,
      email: _email.text,
      companyName: _companyName.text,
      companyAddress: _companyAddress.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              success ? Icons.check_circle_outline : Icons.error_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Text(success ? 'Profil mis à jour' : 'Échec de la mise à jour'),
          ],
        ),
        backgroundColor: success
            ? Colors.green.shade600
            : Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: colors.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Row(
              children: [
                Text(
                  'Modifier le profil',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.5, color: colors.outlineVariant),
          _SheetField(
            controller: _name,
            label: 'Nom complet',
            icon: Icons.person_outline_rounded,
          ),
          Divider(
            height: 1,
            thickness: 0.5,
            indent: 20,
            color: colors.outlineVariant,
          ),
          _SheetField(
            controller: _email,
            label: 'Email',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
          ),
          Divider(
            height: 1,
            thickness: 0.5,
            indent: 20,
            color: colors.outlineVariant,
          ),
          _SheetField(
            controller: _companyName,
            label: "Nom de l'entreprise",
            icon: Icons.business_outlined,
          ),
          Divider(
            height: 1,
            thickness: 0.5,
            indent: 20,
            color: colors.outlineVariant,
          ),
          _SheetField(
            controller: _companyAddress,
            label: "Adresse entreprise",
            icon: Icons.location_on_outlined,
          ),
          Divider(height: 1, thickness: 0.5, color: colors.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Annuler'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _loading ? null : _save,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Enregistrer'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
  });
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colors.onSurface.withOpacity(0.35)),
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                labelText: label,
                labelStyle: TextStyle(
                  fontSize: 12,
                  color: colors.onSurface.withOpacity(0.45),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Logout dialog
// ─────────────────────────────────────────────
class _LogoutDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      actionsPadding: const EdgeInsets.all(16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colors.errorContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.logout_outlined, color: colors.error, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            'Se déconnecter ?',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            'Votre session sera fermée. Vous devrez vous reconnecter pour accéder à votre compte.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: colors.onSurface.withOpacity(0.55),
              height: 1.5,
            ),
          ),
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Annuler'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await logout();
                  if (!context.mounted) return;
                  navigateToLogin(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Déconnecter'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
