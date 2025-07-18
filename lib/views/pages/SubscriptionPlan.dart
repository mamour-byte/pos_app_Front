import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../constant.dart';
import 'PaymentWebViewPage.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  int selectedDuration = 1; // en mois
  final int pricePerMonth = 2000;
  final TextEditingController phoneController = TextEditingController();


  int get totalPrice => selectedDuration * pricePerMonth;

  String get planType {
    switch (selectedDuration) {
      case 1:
        return 'monthly';
      case 3:
        return 'quarterly';
      case 12:
        return 'yearly';
      default:
        return 'monthly';
    }
  }

  void subscribe(String planType, String phoneNumber) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final url = Uri.parse('$baseURL/subscription/subscribe');

    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'planType': planType,
          'paymentMethod': 'wave',
          'phoneNumber': phoneNumber,
        }),
      );

       print('Response status code: ${response.statusCode}');
       print('token recuperer $token');
       print('userId recuperer ${prefs.getInt('userId')} ');

      final body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final redirectUrl = body['paymentResult']?['wave_launch_url'];
        if (redirectUrl != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PaymentWebViewPage(url: redirectUrl),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erreur: URL de redirection non reçue')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(body['message'] ?? 'Erreur de souscription')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur réseau: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Souscription'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Offre Basique',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              '2000 FCFA / mois',
              style: TextStyle(fontSize: 18, color: Colors.green),
            ),
            const SizedBox(height: 16),
            const Text(
              'Fonctionnalités incluses :',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            ...[
              'Accès à toutes les fonctionnalités',
              'Gestion complète des ventes',
              'Rapports détaillés',
              'Génération de tickets de caisse',
              'Historique complet des ventes',
              'Support technique inclus',
            ].map(
                  (f) => Row(
                children: [
                  const Icon(Icons.check, color: Colors.green, size: 20),
                  const SizedBox(width: 6),
                  Expanded(child: Text(f)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Durée de souscription :',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _durationButton(1, '1 Mois'),
                const SizedBox(width: 10),
                _durationButton(3, '3 Mois'),
                const SizedBox(width: 10),
                _durationButton(12, '1 An'),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Numéro de téléphone',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
            ),
            const Spacer(),
            Center(
              child: Column(
                children: [
                  Text(
                    'Total : $totalPrice FCFA',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      final phone = phoneController.text.trim();
                      if (phone.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Veuillez entrer un numéro')),
                        );
                        return;
                      }
                      subscribe(planType, phone);
                    },
                    icon: const Icon(Icons.payment),
                    label: const Text('Souscrire maintenant'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _durationButton(int duration, String label) {
    final bool isSelected = selectedDuration == duration;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() => selectedDuration = duration);
      },
      selectedColor: Colors.green,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
