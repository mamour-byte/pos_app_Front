import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/offline/sync_manager.dart';
import '../../providers/providers.dart';

/// Badge compact à placer dans une AppBar ou un header.
/// Affiche :
///  - rien si tout est synchronisé
///  - une icône de sync animée si sync en cours
///  - un badge rouge avec le count si des ventes sont en attente
class SyncStatusWidget extends ConsumerWidget {
  const SyncStatusWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saleState = ref.watch(saleProvider);
    final colors = Theme.of(context).colorScheme;

    // Rien à afficher si tout est synced
    if (!saleState.hasPendingOffline && !saleState.isSyncing) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () => ref.read(saleProvider.notifier).syncNow(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Icône sync
            saleState.isSyncing
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.primary,
                    ),
                  )
                : Icon(
                    saleState.syncState == SyncState.error
                        ? Icons.sync_problem_outlined
                        : Icons.sync_outlined,
                    color: saleState.syncState == SyncState.error
                        ? colors.error
                        : colors.onSurfaceVariant,
                    size: 22,
                  ),

            // Badge count
            if (saleState.pendingOfflineCount > 0 && !saleState.isSyncing)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: saleState.syncState == SyncState.error
                        ? colors.error
                        : colors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${saleState.pendingOfflineCount}',
                    style: TextStyle(
                      color: colors.onPrimary,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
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

/// Bannière offline à afficher en haut de page quand pas de connexion
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saleState = ref.watch(saleProvider);
    if (!saleState.hasPendingOffline) return const SizedBox.shrink();

    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      color: colors.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.wifi_off_outlined, size: 16, color: colors.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${saleState.pendingOfflineCount} vente(s) en attente de synchronisation',
              style: text.bodySmall?.copyWith(color: colors.onErrorContainer),
            ),
          ),
          if (!saleState.isSyncing)
            TextButton(
              onPressed: () => ref.read(saleProvider.notifier).syncNow(),
              child: Text(
                'Sync',
                style: TextStyle(
                  color: colors.onErrorContainer,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
