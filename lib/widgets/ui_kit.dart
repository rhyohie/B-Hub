import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'common.dart';

/// Round icon on a tinted background.
class IconCircle extends StatelessWidget {
  const IconCircle(
    this.icon, {
    super.key,
    this.color = AppTheme.blue,
    this.background = AppTheme.blueLight,
    this.size = 44,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// Round avatar with the initials of a name. The color depends on the name, so
/// the same person always gets the same color.
class AvatarBadge extends StatelessWidget {
  const AvatarBadge(this.name, {super.key, this.size = 44});

  final String name;
  final double size;

  static const List<List<Color>> _palette = [
    [Color(0xFFE3EDF7), Color(0xFF1F4E78)],
    [Color(0xFFE6F4EA), Color(0xFF2E7D32)],
    [Color(0xFFFBEBDD), Color(0xFFC55A11)],
    [Color(0xFFEDE7F6), Color(0xFF5E35B1)],
    [Color(0xFFE0F2F1), Color(0xFF00796B)],
  ];

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final seed = name.codeUnits.fold<int>(0, (sum, c) => sum + c);
    final colors = _palette[seed % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors[0], shape: BoxShape.circle),
      child: Text(
        _initials,
        style: TextStyle(
          color: colors[1],
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

/// Summary tile with an icon, a big number, and a label (dashboard).
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.valueSuffix,
    this.color = AppTheme.blue,
    this.background = AppTheme.blueLight,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final String? valueSuffix;
  final Color color;
  final Color background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconCircle(icon, color: color, background: background, size: 32),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (valueSuffix != null) ...[
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    valueSuffix!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Square-ish button with an icon above a label (dashboard quick actions).
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppTheme.blue,
    this.background = AppTheme.blueLight,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color background;

  /// The one main action of a screen: a filled navy tile with white content.
  final bool primary;

  @override
  Widget build(BuildContext context) {
    if (primary) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          boxShadow: AppTheme.softShadow,
        ),
        child: Material(
          color: AppTheme.blue,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconCircle(
                    icon,
                    color: Colors.white,
                    background: const Color(0x26FFFFFF),
                    size: 46,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return InfoCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconCircle(icon, color: color, background: background, size: 46),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Card with a title, a progress bar, and a caption.
class ProgressCard extends StatelessWidget {
  const ProgressCard({
    super.key,
    required this.title,
    required this.caption,
    required this.value,
    this.color = AppTheme.paid,
  });

  final String title;
  final String caption;

  /// Progress from 0 to 1.
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                '${(value * 100).round()}%',
                style: TextStyle(fontWeight: FontWeight.w800, color: color),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 10,
              backgroundColor: AppTheme.blueLight,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            caption,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

/// Large gradient card used for the main balance and the room header.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.onTap});

  final Widget child;

  /// When set, the whole card is tappable.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    final card = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x331F4E78),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      ),
    );
    // A tappable card is announced as one button by screen readers.
    return onTap == null
        ? card
        : MergeSemantics(child: Semantics(button: true, child: card));
  }
}

/// Collapsible card that explains, in plain words, how the balance is made up.
/// It describes what the app does today, so keep it in sync with the billing
/// code in BackendRepository.
class BillingHelpCard extends StatelessWidget {
  const BillingHelpCard({super.key, this.forTenant = false});

  final bool forTenant;

  Widget _point(IconData icon, String title, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconCircle(icon, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: const TextStyle(
                    color: AppTheme.muted,
                    height: 1.35,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        // Removes the default divider lines of ExpansionTile.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: const Icon(Icons.help_outline_rounded, color: AppTheme.blue),
          title: const Text(
            'How is the balance computed?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _point(
              Icons.home_outlined,
              'Rent',
              'The balance starts with one month of rent when the room is added, '
                  'due one month after the move-in date. After that, a new month '
                  'of rent is added automatically on each monthly date.',
            ),
            _point(
              Icons.bolt_outlined,
              'Electricity and water',
              forTenant
                  ? 'After the landlord enters the meter readings, your share of the '
                        'electricity or water bill is added to the balance. It is based '
                        'on your own usage.'
                  : 'Electricity and water are split separately. When you apply '
                        'meter readings, each room share (its usage times the rate '
                        'per unit) is added to the balance.',
            ),
            _point(
              Icons.payments_outlined,
              'Payments',
              'Each recorded payment is subtracted from the balance and produces a receipt. '
                  'The room is Paid when the balance reaches zero.',
            ),
            _point(
              Icons.event_outlined,
              'Due date',
              'Rent is added automatically every month on the move-in date. '
                  'Electricity and water charges are due 7 days after the '
                  'readings are applied. A room is Unpaid until its earliest '
                  'due date and Overdue after it.',
            ),
          ],
        ),
      ),
    );
  }
}
