import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/user_services.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Permission constants (mirrors backend AppPermissions)
// ─────────────────────────────────────────────────────────────────────────────
const _allPermissions = [
  // Sales
  'sales.create',
  'sales.view.own',
  'sales.view.branch',
  'sales.view.all',
  'sales.refund',
  // Products
  'products.view',
  'products.manage',
  // Reports
  'reports.view.own',
  'reports.view.branch',
  'reports.view.all',
  // Users
  'users.manage',
];

const _permissionLabels = {
  'sales.create': 'Créer des ventes',
  'sales.view.own': 'Voir ses propres ventes',
  'sales.view.branch': 'Voir les ventes de la boutique',
  'sales.view.all': 'Voir toutes les ventes',
  'sales.refund': 'Effectuer des remboursements',
  'products.view': 'Voir les produits',
  'products.manage': 'Gérer les produits',
  'reports.view.own': 'Voir ses propres rapports',
  'reports.view.branch': 'Voir les rapports de la boutique',
  'reports.view.all': 'Voir tous les rapports',
  'users.manage': 'Gérer les utilisateurs',
};

const _permissionGroups = {
  'Ventes': [
    'sales.create',
    'sales.view.own',
    'sales.view.branch',
    'sales.view.all',
    'sales.refund',
  ],
  'Produits': ['products.view', 'products.manage'],
  'Rapports': ['reports.view.own', 'reports.view.branch', 'reports.view.all'],
  'Administration': ['users.manage'],
};

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class EmployeeManagementPage extends ConsumerStatefulWidget {
  const EmployeeManagementPage({super.key});

  @override
  ConsumerState<EmployeeManagementPage> createState() =>
      _EmployeeManagementPageState();
}

class _EmployeeManagementPageState
    extends ConsumerState<EmployeeManagementPage> {
  List<Map<String, dynamic>> _employees = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchEmployees();
  }

  Future<void> _fetchEmployees() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final result = await getEmployees();
    if (!mounted) return;
    if (result.error != null) {
      setState(() {
        _isLoading = false;
        _errorMessage = result.error;
      });
      return;
    }

    final raw = result.data;
    List<Map<String, dynamic>> employees = [];
    if (raw is List) {
      employees = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } else if (raw is Map && raw['data'] is List) {
      employees = (raw['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }

    setState(() {
      _isLoading = false;
      _employees = employees;
    });
  }

  Future<void> _showAddEmployeeDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    String selectedRole = 'cashier';
    bool isLoading = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.person_add_outlined, size: 24),
                SizedBox(width: 10),
                Text('Nouvel employé'),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _field(nameCtrl, 'Nom complet', Icons.badge_outlined),
                    const SizedBox(height: 14),
                    _field(
                      phoneCtrl,
                      'Téléphone',
                      Icons.phone_outlined,
                      type: TextInputType.phone,
                    ),
                    const SizedBox(height: 14),
                    _field(
                      pinCtrl,
                      'Code PIN (4-6 chiffres)',
                      Icons.lock_outline,
                      type: TextInputType.number,
                      obscure: true,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: selectedRole,
                      decoration: InputDecoration(
                        labelText: 'Rôle',
                        prefixIcon: const Icon(Icons.work_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'cashier',
                          child: Text('Caissier'),
                        ),
                        DropdownMenuItem(
                          value: 'manager',
                          child: Text('Gérant'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedRole = v);
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: isLoading
                    ? null
                    : () async {
                        if (nameCtrl.text.trim().isEmpty ||
                            phoneCtrl.text.trim().isEmpty ||
                            pinCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Veuillez remplir tous les champs'),
                              backgroundColor: Colors.red,
                              duration: Duration(seconds: 3),
                            ),
                          );
                          return;
                        }
                        setDialogState(() => isLoading = true);
                        final res = await createEmployee(
                          name: nameCtrl.text.trim(),
                          phoneNumber: phoneCtrl.text.trim(),
                          pin: pinCtrl.text.trim(),
                          role: selectedRole,
                          branchId: '', // resolved server-side from token
                        );
                        if (!mounted) return;
                        Navigator.pop(dialogCtx);
                        if (res.error != null) {
                          _showSnackBar(res.error!, Colors.red);
                        } else {
                          _showSnackBar(
                            'Employé créé avec succès',
                            Colors.green,
                          );
                          _fetchEmployees();
                        }
                      },
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Créer'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteEmployee(Map<String, dynamic> employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: Colors.red),
            SizedBox(width: 10),
            Text('Supprimer l\'employé'),
          ],
        ),
        content: Text(
          'Êtes-vous sûr de vouloir supprimer "${employee['name']}" ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final res = await deleteEmployee(employee['id'].toString());
    if (!mounted) return;
    if (res.error != null) {
      _showSnackBar(res.error!, Colors.red);
    } else {
      _showSnackBar('Employé supprimé', Colors.green);
      _fetchEmployees();
    }
  }

  Future<void> _showPermissionsSheet(Map<String, dynamic> employee) async {
    final id = employee['id'].toString();

    // Load current permissions
    final res = await getEmployeePermissions(id);
    if (!mounted) return;

    List<String> current = [];
    if (res.error == null && res.data is List) {
      current = List<String>.from(res.data as List);
    }

    // Show modal with toggles
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _PermissionsSheet(
        employeeId: id,
        employeeName: employee['name']?.toString() ?? 'Employé',
        currentPermissions: current,
        onSaved: () {
          _showSnackBar('Permissions mises à jour', Colors.green);
        },
      ),
    );
  }

  void _showSnackBar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: Text(
          'Gestion des employés',
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _fetchEmployees,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddEmployeeDialog,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Ajouter un employé'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? _buildError(colors, text)
          : _employees.isEmpty
          ? _buildEmpty(colors, text)
          : _buildList(colors, text),
    );
  }

  Widget _buildError(ColorScheme colors, TextTheme text) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: colors.error),
          const SizedBox(height: 16),
          Text(
            'Erreur de chargement',
            style: text.titleMedium?.copyWith(color: colors.error),
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage ?? '',
            style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _fetchEmployees,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(ColorScheme colors, TextTheme text) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.primaryContainer.withOpacity(0.4),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.people_outline, size: 64, color: colors.primary),
          ),
          const SizedBox(height: 20),
          Text(
            'Aucun employé',
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez votre premier employé pour commencer',
            style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildList(ColorScheme colors, TextTheme text) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: _employees.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) => _EmployeeCard(
        employee: _employees[i],
        onDelete: () => _confirmDeleteEmployee(_employees[i]),
        onPermissions: () => _showPermissionsSheet(_employees[i]),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType type = TextInputType.text,
    bool obscure = false,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Employee card
// ─────────────────────────────────────────────────────────────────────────────

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({
    required this.employee,
    required this.onDelete,
    required this.onPermissions,
  });

  final Map<String, dynamic> employee;
  final VoidCallback onDelete;
  final VoidCallback onPermissions;

  String get _initials {
    final name = (employee['name'] ?? '').toString().trim();
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final role = employee['role']?.toString() ?? 'cashier';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline.withOpacity(0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colors.primary, colors.tertiary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  _initials,
                  style: text.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    employee['name']?.toString() ?? '–',
                    style: text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    employee['phoneNumber']?.toString() ??
                        employee['phone']?.toString() ??
                        '–',
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _roleColor(role, colors).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _roleLabel(role),
                      style: text.labelSmall?.copyWith(
                        color: _roleColor(role, colors),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Actions
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'permissions') onPermissions();
                if (v == 'delete') onDelete();
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'permissions',
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Gérer les droits'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Supprimer', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
              icon: Icon(
                Icons.more_vert_rounded,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _roleColor(String role, ColorScheme colors) {
    switch (role) {
      case 'manager':
        return Colors.orange;
      case 'admin':
        return colors.error;
      default:
        return colors.primary;
    }
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'manager':
        return 'Gérant';
      case 'admin':
        return 'Administrateur';
      default:
        return 'Caissier';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Permissions sheet
// ─────────────────────────────────────────────────────────────────────────────

class _PermissionsSheet extends StatefulWidget {
  const _PermissionsSheet({
    required this.employeeId,
    required this.employeeName,
    required this.currentPermissions,
    required this.onSaved,
  });

  final String employeeId;
  final String employeeName;
  final List<String> currentPermissions;
  final VoidCallback onSaved;

  @override
  State<_PermissionsSheet> createState() => _PermissionsSheetState();
}

class _PermissionsSheetState extends State<_PermissionsSheet> {
  late Set<String> _selected;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.currentPermissions);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final payload = _allPermissions
        .map((p) => {'permission': p, 'granted': _selected.contains(p)})
        .toList();

    final res = await updateEmployeePermissions(widget.employeeId, payload);
    if (!mounted) return;
    setState(() => _isSaving = false);
    Navigator.pop(context);
    widget.onSaved();

    if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.error!),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (ctx, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.shield_outlined,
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
                          'Droits d\'accès',
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          widget.employeeName,
                          style: text.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Permission groups
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: _permissionGroups.entries.map((group) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                        child: Text(
                          group.key.toUpperCase(),
                          style: text.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: colors.outlineVariant.withOpacity(0.4),
                          ),
                        ),
                        child: Column(
                          children: group.value.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final perm = entry.value;
                            final label = _permissionLabels[perm] ?? perm;
                            final isLast = idx == group.value.length - 1;

                            return Column(
                              children: [
                                SwitchListTile(
                                  value: _selected.contains(perm),
                                  onChanged: (v) {
                                    setState(() {
                                      if (v) {
                                        _selected.add(perm);
                                      } else {
                                        _selected.remove(perm);
                                      }
                                    });
                                  },
                                  title: Text(
                                    label,
                                    style: text.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  subtitle: Text(
                                    perm,
                                    style: text.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 11,
                                    ),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                      top: idx == 0
                                          ? const Radius.circular(14)
                                          : Radius.zero,
                                      bottom: isLast
                                          ? const Radius.circular(14)
                                          : Radius.zero,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                ),
                                if (!isLast)
                                  Divider(
                                    height: 1,
                                    indent: 16,
                                    color: colors.outlineVariant.withOpacity(
                                      0.3,
                                    ),
                                  ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                }).toList(),
              ),
            ),
            // Save button
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                12 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _isSaving ? 'Enregistrement...' : 'Enregistrer les droits',
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
