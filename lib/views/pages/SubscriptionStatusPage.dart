import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../services/subscription_services.dart';

class Subscriptionstatuspage extends StatefulWidget {
  const Subscriptionstatuspage({super.key});

  @override
  State<Subscriptionstatuspage> createState() => _SubscriptionstatuspageState();
}

class _SubscriptionstatuspageState extends State<Subscriptionstatuspage> {
  @override
  void initState() {
    super.initState();
    // Récupérer le statut de l'abonnement dès le chargement de la page
    Provider.of<SubscriptionProvider>(context, listen: false).fetchStatus();
  }

  @override
  Widget build(BuildContext context) {
    // Récupère l'état de la souscription depuis le provider
    final subscription = Provider.of<SubscriptionProvider>(context);

    if (subscription.isLoading) {
      // Affiche un loader pendant le chargement des données
      return Scaffold(
        appBar: AppBar(
          title: const Text('Mon Abonnement'),
          centerTitle: true,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Si l'abonnement n'est pas actif
    if (subscription.isActive == false) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Mon Abonnement'),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Column(
              children: [
                const Text(
                  'Votre abonnement est expiré.',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                ElevatedButton(
                  onPressed: () {
                    // Rediriger vers la page de souscription
                    Navigator.pushNamed(context, '/subscriptionPlan');
                  },
                  child: const Text('Renouveler l\'abonnement'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Si l'abonnement est actif
    final dateFormat = DateFormat('dd MMMM yyyy', 'fr_FR');
    final String offerName = 'Offre ${subscription.plan ?? "Inconnue"}';
    final DateTime startDate = subscription.startDate!;
    final DateTime endDate = subscription.endDate!;
    final bool isActive = subscription.isActive!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Abonnement'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
          color: isActive ? Colors.white : Colors.grey[100],
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Détails de l’abonnement',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                _infoRow('Offre', offerName),
                _infoRow('Statut', isActive ? 'Actif' : 'Expiré', valueColor: isActive ? Colors.green : Colors.red),
                _infoRow('Début', dateFormat.format(startDate)),
                _infoRow('Fin', dateFormat.format(endDate)),
                _infoRow('Durée', '${subscription.durationInMonths} mois'),
                _infoRow('Montant payé', '${subscription.totalPrice} FCFA'),
                const SizedBox(height: 30),
                Center(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // Rediriger vers la page de souscription si l'abonnement est expiré
                      Navigator.pushNamed(context, '/subscriptionPlan');
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Renouveler l’abonnement'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
              flex: 3,
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              )),
          Expanded(
            flex: 5,
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: valueColor ?? Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
