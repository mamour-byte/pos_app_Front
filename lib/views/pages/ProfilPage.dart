import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user.dart';
import '../../services/user_services.dart';
import '../auth/login.dart';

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
      appBar: AppBar(
        title: const Text("Mon Profil"),
        centerTitle: true,
      ),
      body: FutureBuilder<User?>(
        future: fetchUser(context),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data;
          if (user == null) {
            return const SizedBox(); // Evite les erreurs d'affichage pendant redirection
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _sectionTitle("Informations personnelles", text),
                _buildCard([
                  _buildClickableTile(Icons.person, "Nom", user.name ?? "Non renseigné", context),
                  _buildClickableTile(Icons.email, "Email", user.email ?? "Non renseigné", context),
                  _buildClickableTile(Icons.phone, "Téléphone", user.phone ?? "Non renseigné", context),
                ]),
                const SizedBox(height: 24),
                _sectionTitle("Entreprise", text),
                _buildCard([
                  _buildClickableTile(Icons.business, "Nom de l’entreprise", user.company?.name ?? "renseigné", context),
                  _buildClickableTile(Icons.location_on, "Adresse", user.company?.address ?? "renseigné", context),
                  _buildClickableTile(Icons.phone, "Téléphone", user.company?.phone ?? "Non renseigné", context),
                ]),
                const SizedBox(height: 24),
                _sectionTitle("Actions", text),
                _buildCard([
                  ListTile(
                    leading: const Icon(Icons.edit),
                    title: const Text("Modifier le profil"),
                    onTap: () => showEditDialog(context, user),
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text("Se déconnecter"),
                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.remove('token');
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                            (route) => false,
                      );
                    },
                  ),
                ]),
              ],
            ),
          );
        },
      ),
    );

  }

  Widget _sectionTitle(String title, TextTheme text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(title, style: text.titleMedium),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(children: children),
    );
  }

  Widget _buildClickableTile(
      IconData icon,
      String label,
      String value,
      BuildContext context, {
        VoidCallback? onTap,
      }) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: ListTile(
        leading: Icon(icon, color: colors.primary),
        title: Text(label, style: text.bodySmall?.copyWith(color: colors.outline)),
        subtitle: Text(value, style: text.bodyLarge),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }


  void showEditDialog(BuildContext context, User user) {
    final nameController = TextEditingController(text: user.name);
    final emailController = TextEditingController(text: user.email);
    final companyNameController = TextEditingController(text: user.company?.name ?? "");
    final companyAddressController = TextEditingController(text: user.company?.address ?? "");

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Modifier le profil"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: "Nom"),
                ),
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: "Email"),
                ),
                TextField(
                  controller: companyNameController,
                  decoration: const InputDecoration(labelText: "Nom de l’entreprise"),
                ),
                TextField(
                  controller: companyAddressController,
                  decoration: const InputDecoration(labelText: "Adresse de l’entreprise"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text("Annuler"),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: const Text("Enregistrer"),
              onPressed: () async {
                final success = await updateUserProfile(
                  name: nameController.text,
                  email: emailController.text,
                  companyName: companyNameController.text,
                  companyAddress: companyAddressController.text,
                );
                if (success) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Profil mis à jour")),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Échec de la mise à jour")),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }


}
