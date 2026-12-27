import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/credit_note.dart';
import '../../services/credit_note_service.dart';

class CreditNotesListPage extends StatefulWidget {
  const CreditNotesListPage({super.key});

  @override
  State<CreditNotesListPage> createState() => _CreditNotesListPageState();
}

class _CreditNotesListPageState extends State<CreditNotesListPage> {
  final List<CreditNote> _creditNotes = [];
  bool _isLoading = true;
  String? _error;
  int _currentPage = 1;
  int _totalPages = 1;
  String _selectedStatus = 'ALL';
  final List<String> _statusOptions = ['ALL', 'OPEN', 'USED', 'CANCELLED'];

  @override
  void initState() {
    super.initState();
    _fetchCreditNotes();
  }

  Future<void> _fetchCreditNotes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final statusFilter = _selectedStatus == 'ALL' ? null : _selectedStatus;
      final response = await fetchCreditNotes(
        status: statusFilter,
        page: _currentPage,
        limit: 20,
      );

      if (!mounted) return;

      setState(() {
        _creditNotes.clear();
        _creditNotes.addAll(response.data);
        _totalPages = response.meta.totalPages;
        _isLoading = false;
      });
    } on CreditNoteException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Erreur: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _cancelCreditNote(CreditNote creditNote) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Annuler l\'avoir'),
        content: Text(
          'Voulez-vous vraiment annuler l\'avoir ${creditNote.number} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Non'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await cancelCreditNote(creditNote.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Avoir annulé avec succès'),
          backgroundColor: Colors.green,
        ),
      );
      _fetchCreditNotes();
    } on CreditNoteException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Avoirs'),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _fetchCreditNotes,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filtre par statut
          Container(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _statusOptions.map((status) {
                  final isSelected = _selectedStatus == status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(_getStatusLabel(status)),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedStatus = status;
                          _currentPage = 1;
                        });
                        _fetchCreditNotes();
                      },
                      selectedColor: colors.primaryContainer,
                      checkmarkColor: colors.primary,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Liste des avoirs
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 48, color: colors.error),
                            const SizedBox(height: 16),
                            Text(
                              _error!,
                              style: text.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _fetchCreditNotes,
                              child: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      )
                    : _creditNotes.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.receipt_long_outlined, size: 48, color: colors.onSurfaceVariant),
                                const SizedBox(height: 16),
                                Text(
                                  'Aucun avoir trouvé',
                                  style: text.bodyLarge,
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _creditNotes.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final creditNote = _creditNotes[index];
                              return _CreditNoteCard(
                                creditNote: creditNote,
                                onCancel: () => _cancelCreditNote(creditNote),
                              );
                            },
                          ),
          ),

          // Pagination
          if (_totalPages > 1)
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _currentPage > 1
                        ? () {
                            setState(() => _currentPage--);
                            _fetchCreditNotes();
                          }
                        : null,
                  ),
                  Text(
                    'Page $_currentPage / $_totalPages',
                    style: text.bodyMedium,
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _currentPage < _totalPages
                        ? () {
                            setState(() => _currentPage++);
                            _fetchCreditNotes();
                          }
                        : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'ALL':
        return 'Tous';
      case 'OPEN':
        return 'Ouverts';
      case 'USED':
        return 'Utilisés';
      case 'CANCELLED':
        return 'Annulés';
      default:
        return status;
    }
  }
}

class _CreditNoteCard extends StatelessWidget {
  final CreditNote creditNote;
  final VoidCallback onCancel;

  const _CreditNoteCard({
    required this.creditNote,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      creditNote.number,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('dd/MM/yyyy • HH:mm').format(creditNote.createdAt),
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusBadge(status: creditNote.status),
            ],
          ),

          const SizedBox(height: 12),

          // Motif
          if (creditNote.reason.isNotEmpty) ...[
            Text(
              creditNote.reason,
              style: text.bodyMedium?.copyWith(
                color: colors.onSurface,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
          ],

          // Montants
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Montant total',
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${creditNote.totalAmount.toStringAsFixed(0)} F',
                    style: text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
              if (creditNote.status == 'OPEN')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Disponible',
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${creditNote.remainingAmount.toStringAsFixed(0)} F',
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Articles
          if (creditNote.items.isNotEmpty) ...[
            Text(
              '${creditNote.items.length} article(s)',
              style: text.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            ...creditNote.items.take(3).map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Text(
                      '• ${item.product.name} x${item.quantity}',
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (creditNote.items.length > 3)
              Text(
                '... et ${creditNote.items.length - 3} autre(s)',
                style: text.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],

          const SizedBox(height: 12),

          // Actions
          if (creditNote.status == 'OPEN')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onCancel,
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Annuler'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                      side: BorderSide(color: colors.error),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Color backgroundColor;
    Color textColor;
    String label;

    switch (status) {
      case 'OPEN':
        backgroundColor = Colors.green.shade100;
        textColor = Colors.green.shade700;
        label = 'Ouvert';
        break;
      case 'USED':
        backgroundColor = Colors.blue.shade100;
        textColor = Colors.blue.shade700;
        label = 'Utilisé';
        break;
      case 'CANCELLED':
        backgroundColor = Colors.red.shade100;
        textColor = Colors.red.shade700;
        label = 'Annulé';
        break;
      default:
        backgroundColor = colors.surfaceVariant;
        textColor = colors.onSurfaceVariant;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: text.bodySmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
