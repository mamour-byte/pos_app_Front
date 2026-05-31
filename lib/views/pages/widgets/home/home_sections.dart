import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../../models/sale.dart';
import '../../../../models/user.dart';

// ─────────────────────────────────────────────
// Data model
// ─────────────────────────────────────────────

class HomeStatItem {
  const HomeStatItem({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;
}

// ─────────────────────────────────────────────
// Header Sliver
// ─────────────────────────────────────────────

class HomeHeaderSliver extends StatelessWidget {
  const HomeHeaderSliver({
    super.key,
    required this.user,
    required this.fadeAnimation,
    required this.slideAnimation,
    required this.onProfileTap,
    required this.onSettingsTap,
  });

  final User user;
  final Animation<double> fadeAnimation;
  final Animation<Offset> slideAnimation;
  final VoidCallback onProfileTap;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final company = user.company;
    final nameInitial = (user.name?.isNotEmpty ?? false)
        ? user.name![0].toUpperCase()
        : 'U';

    // Hauteur adaptée à la safe area
    final topPadding = MediaQuery.of(context).padding.top;
    final expandedHeight = topPadding + 110.0;

    return SliverAppBar(
      expandedHeight: expandedHeight,
      floating: false,
      pinned: true,
      backgroundColor: colors.surface,
      surfaceTintColor: colors.surface,
      elevation: 0,
      scrolledUnderElevation: 1,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: SafeArea(
          child: FadeTransition(
            opacity: fadeAnimation,
            child: SlideTransition(
              position: slideAnimation,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── Avatar ──────────────────────────────
                    GestureDetector(
                      onTap: onProfileTap,
                      child: Hero(
                        tag: 'profile_avatar',
                        child: _Avatar(
                          user: user,
                          nameInitial: nameInitial,
                          size: 48,
                          colors: colors,
                          text: text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ── Infos entreprise ─────────────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            company?.name ?? 'Entreprise',
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  company?.address ?? 'Adresse non définie',
                                  style: text.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ── Settings button ──────────────────────
                    IconButton(
                      icon: Icon(
                        Icons.settings_outlined,
                        color: colors.onSurfaceVariant,
                        size: 24,
                      ),
                      onPressed: onSettingsTap,
                      tooltip: 'Paramètres'.tr(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.user,
    required this.nameInitial,
    required this.size,
    required this.colors,
    required this.text,
  });

  final User user;
  final String nameInitial;
  final double size;
  final ColorScheme colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [colors.primary, colors.primary.withValues(alpha: 0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: (user.image?.isNotEmpty ?? false)
          ? ClipOval(
              child: Image.network(
                user.image!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _AvatarInitial(
                  initial: nameInitial,
                  colors: colors,
                  text: text,
                ),
              ),
            )
          : _AvatarInitial(initial: nameInitial, colors: colors, text: text),
    );
  }
}

class _AvatarInitial extends StatelessWidget {
  const _AvatarInitial({
    required this.initial,
    required this.colors,
    required this.text,
  });

  final String initial;
  final ColorScheme colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initial,
        style: text.titleMedium?.copyWith(
          color: colors.onPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Revenue Card
// ─────────────────────────────────────────────

class HomeRevenueCard extends StatelessWidget {
  const HomeRevenueCard({
    super.key,
    required this.fadeAnimation,
    required this.slideAnimation,
    required this.showRevenue,
    required this.todayRevenue,
    required this.formattedAmount,
    required this.onToggleVisibility,
  });

  final Animation<double> fadeAnimation;
  final Animation<Offset> slideAnimation;
  final bool showRevenue;
  final double? todayRevenue;
  final String formattedAmount;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final displayText = showRevenue
        ? (todayRevenue != null ? formattedAmount : 'Chargement...')
        : '• • • • • •';

    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                colors.primaryContainer,
                colors.primaryContainer.withValues(alpha: 0.85),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Icône
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.currency_franc,
                  size: 26,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 16),

              // Textes
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Revenus d'aujourd'hui",
                      style: text.bodySmall?.copyWith(
                        color: colors.onPrimaryContainer.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        displayText,
                        key: ValueKey('$showRevenue$todayRevenue'),
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Toggle visibility
              IconButton(
                onPressed: onToggleVisibility,
                icon: Icon(
                  showRevenue
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: colors.primary,
                  size: 22,
                ),
                tooltip: showRevenue ? 'Masquer' : 'Afficher',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Stats Section
// ─────────────────────────────────────────────

class HomeStatsSection extends StatelessWidget {
  const HomeStatsSection({
    super.key,
    required this.fadeAnimation,
    required this.slideAnimation,
    required this.stats,
  });

  final Animation<double> fadeAnimation;
  final Animation<Offset> slideAnimation;
  final List<HomeStatItem> stats;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistiques',
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            // Utiliser Row + Expanded pour éviter l'overflow du GridView
            Row(
              children: stats.asMap().entries.map((entry) {
                final isLast = entry.key == stats.length - 1;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: isLast ? 0 : 10),
                    child: _HomeStatCard(stat: entry.value),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeStatCard extends StatelessWidget {
  const _HomeStatCard({required this.stat});

  final HomeStatItem stat;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(stat.icon, color: colors.primary, size: 22),
          const SizedBox(height: 8),
          Text(
            stat.value,
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            stat.title,
            style: text.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// History Section
// ─────────────────────────────────────────────

class HomeHistorySection extends StatelessWidget {
  const HomeHistorySection({
    super.key,
    required this.fadeAnimation,
    required this.slideAnimation,
    required this.sales,
    required this.visibleCount,
    required this.totalCount,
    required this.onSaleTap,
    required this.onShowMore,
  });

  final Animation<double> fadeAnimation;
  final Animation<Offset> slideAnimation;
  final List<Sale> sales;
  final int visibleCount;
  final int totalCount;
  final ValueChanged<Sale> onSaleTap;
  final VoidCallback onShowMore;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ─────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Historique'.tr(),
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                if (sales.isNotEmpty)
                  Text(
                    '${sales.length} vente${sales.length > 1 ? 's' : ''}',
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Liste ───────────────────────────────
            _HomeHistoryList(
              sales: sales,
              visibleCount: visibleCount,
              onSaleTap: onSaleTap,
              onShowMore: onShowMore,
            ),

            // Espacement bas de page
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _HomeHistoryList extends StatelessWidget {
  const _HomeHistoryList({
    required this.sales,
    required this.visibleCount,
    required this.onSaleTap,
    required this.onShowMore,
  });

  final List<Sale> sales;
  final int visibleCount;
  final ValueChanged<Sale> onSaleTap;
  final VoidCallback onShowMore;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    // ── État vide ───────────────────────────────
    if (sales.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
           border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 44,
              color: colors.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 12),
            Text(
              'Aucune vente récente',
              style: text.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Les ventes apparaîtront ici une fois effectuées.',
              style: text.bodySmall?.copyWith(
                color: colors.onSurfaceVariant.withValues(alpha: 0.65),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // ── Liste ───────────────────────────────────
    final displayedSales = sales.take(visibleCount).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            // border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
          ),
          clipBehavior: Clip.hardEdge,
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayedSales.length,
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: colors.outlineVariant.withValues(alpha: 0.5)),
            itemBuilder: (context, index) {
              final sale = displayedSales[index];
              return InkWell(
                onTap: () => onSaleTap(sale),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      // Icône
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.receipt_outlined,
                          color: colors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Infos vente
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vente #${sale.id.substring(0, 8).toUpperCase()}',
                              style: text.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              DateFormat('dd MMM yyyy • HH:mm', 'fr').format(sale.date),
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Montant + produits
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${NumberFormat.decimalPattern().format(sale.total.round())} F',
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${sale.products.length} article${sale.products.length > 1 ? 's' : ''}',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right,
                        color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                        size: 18,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // ── Voir plus ───────────────────────────
        if (visibleCount < sales.length) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onShowMore,
              icon: const Icon(Icons.expand_more, size: 20),
              label: Text(
                'Voir plus (${sales.length - visibleCount} restante${(sales.length - visibleCount) > 1 ? 's' : ''})',
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
