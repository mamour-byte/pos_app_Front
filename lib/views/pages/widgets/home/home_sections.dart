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
    this.trend,       // +12%, -3%, etc. — nullable = pas de tendance affichée
    this.trendUp,     // true = vert, false = rouge, null = neutre
  });

  final String title;
  final String value;
  final IconData icon;
  final String? trend;
  final bool? trendUp;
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

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Bonjour';
    if (hour < 18) return 'Bon après-midi';
    return 'Bonsoir';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final company = user.company;
    final firstName = user.name?.split(' ').first ?? '';
    final nameInitial = firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U';

    final topPadding = MediaQuery.of(context).padding.top;
    final expandedHeight = topPadding + 118.0;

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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── Avatar avec ring ────────────────────
                    GestureDetector(
                      onTap: onProfileTap,
                      child: Hero(
                        tag: 'profile_avatar',
                        child: _Avatar(
                          user: user,
                          nameInitial: nameInitial,
                          size: 46,
                          colors: colors,
                          text: text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ── Greeting + entreprise ───────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Greeting subtil
                          Text(
                            firstName.isNotEmpty
                                ? '${_greeting()}, $firstName'
                                : _greeting(),
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          // Nom entreprise mis en avant
                          Text(
                            company?.name ?? 'Entreprise',
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (company?.address != null) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 12,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    company!.address!,
                                    style: text.labelSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    // ── Notification + Settings ──────────────
                    _HeaderIconButton(
                      icon: Icons.settings_outlined,
                      onTap: onSettingsTap,
                      tooltip: 'Paramètres'.tr(),
                      colors: colors,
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

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    required this.colors,
    this.badgeCount,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final ColorScheme colors;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    Widget iconWidget = Icon(icon, color: colors.onSurfaceVariant, size: 22);

    if (badgeCount != null && badgeCount! > 0) {
      iconWidget = Badge(
        label: Text('$badgeCount'),
        child: iconWidget,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: iconWidget,
        onPressed: onTap,
        tooltip: tooltip,
        style: IconButton.styleFrom(
          minimumSize: const Size(40, 40),
          padding: EdgeInsets.zero,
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
            color: colors.primary.withValues(alpha: 0.28),
            blurRadius: 12,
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
        ? (todayRevenue != null ? formattedAmount : '—')
        : '• • • • •';

    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                colors.primaryContainer,
                colors.primaryContainer.withValues(alpha: 0.80),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.10),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              // ── Icône ───────────────────────────────
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.trending_up_rounded,
                  size: 24,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 16),

              // ── Montant + label ─────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Revenus du jour",
                      style: text.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer.withValues(alpha: 0.65),
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.15),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: Text(
                        displayText,
                        key: ValueKey('$showRevenue$todayRevenue'),
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colors.onPrimaryContainer,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Sous-label date
                    Text(
                      DateFormat('EEEE d MMMM', 'fr').format(DateTime.now()),
                      style: text.labelSmall?.copyWith(
                        color: colors.onPrimaryContainer.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Toggle ──────────────────────────────
              IconButton(
                onPressed: onToggleVisibility,
                icon: Icon(
                  showRevenue
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: colors.primary,
                  size: 20,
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
            _SectionHeader(title: 'Statistiques', colors: colors, text: text),
            const SizedBox(height: 12),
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

    final trendColor = stat.trendUp == null
        ? colors.onSurfaceVariant
        : stat.trendUp!
        ? const Color(0xFF2E7D32)
        : colors.error;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icône avec fond teinté
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(stat.icon, color: colors.primary, size: 18),
          ),
          const SizedBox(height: 10),

          // Valeur
          Text(
            stat.value,
            style: text.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),

          // Label
          Text(
            stat.title,
            style: text.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          // Trend optionnel
          if (stat.trend != null) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  stat.trendUp == true
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 11,
                  color: trendColor,
                ),
                const SizedBox(width: 2),
                Text(
                  stat.trend!,
                  style: text.labelSmall?.copyWith(
                    color: trendColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _SectionHeader(
                  title: 'Historique'.tr(),
                  colors: colors,
                  text: text,
                ),
                if (sales.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${sales.length} vente${sales.length > 1 ? 's' : ''}',
                      style: text.labelSmall?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _HomeHistoryList(
              sales: sales,
              visibleCount: visibleCount,
              onSaleTap: onSaleTap,
              onShowMore: onShowMore,
            ),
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

  /// Groupe les ventes par date (aujourd'hui / hier / date)
  Map<String, List<Sale>> _groupByDate(List<Sale> sales) {
    final map = <String, List<Sale>>{};
    final now = DateTime.now();

    for (final sale in sales) {
      final d = sale.date;
      String label;
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        label = "Aujourd'hui";
      } else if (d.year == now.year &&
          d.month == now.month &&
          d.day == now.day - 1) {
        label = "Hier";
      } else {
        label = DateFormat('EEEE d MMMM', 'fr').format(d);
      }
      map.putIfAbsent(label, () => []).add(sale);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    // ── État vide ────────────────────────────
    if (sales.isEmpty) {
      return _EmptyHistoryState(colors: colors, text: text);
    }

    final displayed = sales.take(visibleCount).toList();
    final grouped = _groupByDate(displayed);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Groupes par date
        ...grouped.entries.map((entry) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Séparateur de date
              Padding(
                padding: const EdgeInsets.only(bottom: 8, top: 4),
                child: Text(
                  entry.key,
                  style: text.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ),

              // Cartes de ventes
              Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                clipBehavior: Clip.hardEdge,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: entry.value.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    indent: 68,
                    color: colors.outlineVariant.withValues(alpha: 0.4),
                  ),
                  itemBuilder: (context, index) {
                    final sale = entry.value[index];
                    return _SaleTile(
                      sale: sale,
                      colors: colors,
                      text: text,
                      onTap: () => onSaleTap(sale),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          );
        }),

        // ── Voir plus ────────────────────────
        if (visibleCount < sales.length)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onShowMore,
              icon: const Icon(Icons.expand_more_rounded, size: 18),
              label: Text(
                'Voir ${sales.length - visibleCount} vente${(sales.length - visibleCount) > 1 ? 's' : ''} de plus',
                style: const TextStyle(fontSize: 13),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Sale Tile
// ─────────────────────────────────────────────

class _SaleTile extends StatelessWidget {
  const _SaleTile({
    required this.sale,
    required this.colors,
    required this.text,
    required this.onTap,
  });

  final Sale sale;
  final ColorScheme colors;
  final TextTheme text;
  final VoidCallback onTap;

  // Couleur de l'avatar basée sur l'id de vente (stable)
  Color _avatarColor(BuildContext context) {
    final hue = (sale.id.hashCode % 360).abs().toDouble();
    return HSLColor.fromAHSL(1.0, hue, 0.5, 0.45).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final avatarColor = _avatarColor(context);
    final shortId = sale.id.substring(0, 6).toUpperCase();

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            // ── Avatar coloré ───────────────────
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: avatarColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Center(
                child: Text(
                  shortId.substring(0, 2),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: avatarColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // ── Infos vente ─────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '#$shortId',
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Badge articles
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${sale.products.length} art.',
                          style: text.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DateFormat('HH:mm', 'fr').format(sale.date),
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),

            // ── Montant ──────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${NumberFormat.decimalPattern().format(sale.total.round())} F',
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.primary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurfaceVariant.withValues(alpha: 0.4),
                  size: 16,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Empty History State
// ─────────────────────────────────────────────

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState({required this.colors, required this.text});

  final ColorScheme colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icône dans un container teinté
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 36,
              color: colors.primary.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Aucune vente pour le moment',
            style: text.bodyLarge?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Les ventes effectuées apparaîtront ici.',
            style: text.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Shared helper widgets
// ─────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.colors,
    required this.text,
  });

  final String title;
  final ColorScheme colors;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: text.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: colors.onSurface,
        letterSpacing: -0.2,
      ),
    );
  }
}