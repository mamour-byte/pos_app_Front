import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/custom_loader.dart';
import '../../models/user.dart';
import '../../services/user_services.dart';
import '../auth/login.dart';
import 'SubscriptionPlan.dart';

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});

  Future<User?> fetchUser(BuildContext context) async {
    final response = await getUserDetail();
    if (response.error == null) {
      return response.data as User;
    } else {
      // Redirection vers LoginPage si erreur/token invalide
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      });
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: FutureBuilder<User?>(
        future: fetchUser(context),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CustomLoader());
          }

          final user = snapshot.data;
          if (user == null) {
            return const SizedBox();
          }

          return CustomScrollView(
            slivers: [
              _buildSliverAppBar(context, user, colors, text),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildInfoSection(context, user, colors, text),
                    const SizedBox(height: 24),
                    _buildCompanySection(context, user, colors, text),
                    const SizedBox(height: 24),
                    _buildActionsSection(context, user, colors, text),
                    const SizedBox(height: 40),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, User user, ColorScheme colors, TextTheme text) {
    return SliverAppBar(
      expandedHeight: 200,
      floating: false,
      pinned: true,
      backgroundColor: colors.primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.primary,
                colors.primary.withOpacity(0.8),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Hero(
                  tag: 'profile_avatar',
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: colors.surface,
                    child: Icon(
                      Icons.person,
                      size: 60,
                      color: colors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  user.name ?? "Utilisateur",
                  style: text.headlineSmall?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),

              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection(BuildContext context, User user, ColorScheme colors, TextTheme text) {
    return _buildSection(
      context,
      title: "Informations personnelles",
      icon: Icons.person_outline,
      colors: colors,
      text: text,
      children: [
        _buildModernInfoTile(
          context,
          icon: Icons.person,
          label: "Nom complet",
          value: user.name ?? "Non renseigné",
          colors: colors,
          text: text,
        ),
        _buildModernInfoTile(
          context,
          icon: Icons.email_outlined,
          label: "Adresse email",
          value: user.email ?? "Non renseigné",
          colors: colors,
          text: text,
        ),
        _buildModernInfoTile(
          context,
          icon: Icons.phone_outlined,
          label: "Téléphone",
          value: user.phone ?? "Non renseigné",
          colors: colors,
          text: text,
        ),
      ],
    );
  }

  Widget _buildCompanySection(BuildContext context, User user, ColorScheme colors, TextTheme text) {
    return _buildSection(
      context,
      title: "Entreprise",
      icon: Icons.business_outlined,
      colors: colors,
      text: text,
      children: [
        _buildModernInfoTile(
          context,
          icon: Icons.business,
          label: "Nom de l'entreprise",
          value: user.company?.name ?? "Non renseigné",
          colors: colors,
          text: text,
        ),
        _buildModernInfoTile(
          context,
          icon: Icons.location_on_outlined,
          label: "Adresse",
          value: user.company?.address ?? "Non renseigné",
          colors: colors,
          text: text,
        ),
        _buildModernInfoTile(
          context,
          icon: Icons.phone_outlined,
          label: "Téléphone",
          value: user.company?.phone ?? "Non renseigné",
          colors: colors,
          text: text,
        ),
      ],
    );
  }

  Widget _buildActionsSection(BuildContext context, User user, ColorScheme colors, TextTheme text) {
    return _buildSection(
      context,
      title: "Actions",
      icon: Icons.settings_outlined,
      colors: colors,
      text: text,
      children: [
        const SizedBox(height: 8),
        _buildActionTile(
          context,
          icon: Icons.edit_outlined,
          title: "Modifier le profil",
          subtitle: "Mettre à jour vos informations",
          colors: colors,
          text: text,
          onTap: () => showEditDialog(context, user),
        ),
        const SizedBox(height: 8),
        _buildActionTile(
          context,
          icon: Icons.logout_outlined,
          title: "Se déconnecter",
          subtitle: "Fermer votre session",
          colors: colors,
          text: text,
          isDestructive: true,
          onTap: () => _showLogoutDialog(context),
        ),

      ],
    );
  }

  Widget _buildSection(
      BuildContext context, {
        required String title,
        required IconData icon,
        required ColorScheme colors,
        required TextTheme text,
        required List<Widget> children,
      }) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: colors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
           Divider(height: 1 , color: Colors.grey,),
          ...children,
        ],
      ),
    );
  }

  Widget _buildModernInfoTile(
      BuildContext context, {
        required IconData icon,
        required String label,
        required String value,
        required ColorScheme colors,
        required TextTheme text,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Icon(icon, color: colors.primary, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurface.withOpacity(0.6),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: text.bodyLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
        required ColorScheme colors,
        required TextTheme text,
        required VoidCallback onTap,
        bool isDestructive = false,
      }) {
    final primaryColor = isDestructive ? colors.error : colors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: primaryColor.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: primaryColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: colors.onSurface.withOpacity(0.4),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.logout_outlined, color: colors.error),
            const SizedBox(width: 12),
            const Text("Déconnexion"),
          ],
        ),
        content: const Text("Êtes-vous sûr de vouloir vous déconnecter ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('token');
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            child: const Text("Déconnecter"),
          ),
        ],
      ),
    );
  }

  void showEditDialog(BuildContext context, User user) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final nameController = TextEditingController(text: user.name);
    final emailController = TextEditingController(text: user.email);
    final companyNameController = TextEditingController(text: user.company?.name ?? "");
    final companyAddressController = TextEditingController(text: user.company?.address ?? "");

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.edit_outlined, color: colors.primary),
              const SizedBox(width: 12),
              const Text("Modifier le profil"),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTextField(nameController, "Nom complet", Icons.person_outline),
                const SizedBox(height: 16),
                _buildTextField(emailController, "Email", Icons.email_outlined),
                const SizedBox(height: 16),
                _buildTextField(companyNameController, "Nom de l'entreprise", Icons.business_outlined),
                const SizedBox(height: 16),
                _buildTextField(companyAddressController, "Adresse de l'entreprise", Icons.location_on_outlined),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Annuler"),
            ),
            ElevatedButton(
              onPressed: () async {
                final success = await updateUserProfile(
                  name: nameController.text,
                  email: emailController.text,
                  companyName: companyNameController.text,
                  companyAddress: companyAddressController.text,
                );

                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(
                          success ? Icons.check_circle : Icons.error,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 12),
                        Text(success ? "Profil mis à jour avec succès" : "Échec de la mise à jour"),
                      ],
                    ),
                    backgroundColor: success ? Colors.green : colors.error,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text("Enregistrer"),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey.withOpacity(0.1),
      ),
    );
  }
}