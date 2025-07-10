import 'package:flutter/material.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final String managerName = "Mamadou Ndiaye";
  final String email = "mamadou@exemple.com";
  final String phone = "+221 77 123 45 67";

  final String companyName = "Ma Quincaillerie";
  final String address = "123 Rue de l'Industrie, Dakar";
  final String ninea = "SN123456789";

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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _sectionTitle("Informations personnelles", text),
            _buildCard([
              _buildClickableTile(Icons.person, "Nom", managerName, onTap: () {
                // TODO: Modifier le nom
              }),
              _buildClickableTile(Icons.email, "Email", email, onTap: () {
                // TODO: Modifier l'email
              }),
              _buildClickableTile(Icons.phone, "Téléphone", phone, onTap: () {
                // TODO: Modifier le téléphone
              }),
            ]),

            const SizedBox(height: 24),
            _sectionTitle("Entreprise", text),
            _buildCard([
              _buildClickableTile(Icons.business, "Nom de l’entreprise", companyName, onTap: () {
                // TODO: Modifier le nom de l'entreprise
              }),
              _buildClickableTile(Icons.location_on, "Adresse", address, onTap: () {
                // TODO: Modifier l'adresse
              }),
              _buildClickableTile(Icons.numbers, "Ninea", ninea, onTap: () {
                // TODO: Modifier le NINEA
              }),
            ]),

            const SizedBox(height: 24),
            _sectionTitle("Actions", text),
            _buildCard([
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text("Modifier le profil"),
                onTap: () {
                  // TODO: Modifier tout le profil
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text("Se déconnecter"),
                onTap: () {
                  // TODO: Déconnexion
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, TextTheme text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: text.titleMedium,
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(children: children),
    );
  }

  Widget _buildClickableTile(IconData icon, String label, String value, {VoidCallback? onTap}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;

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
}
