import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../controllers/app_navigation.dart';
import '../models/room.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// Color that represents a room status (paid, unpaid, overdue).
Color statusColor(RoomStatus status) {
  if (status == RoomStatus.paid) return AppTheme.paid;
  if (status == RoomStatus.unpaid) return AppTheme.unpaid;
  return AppTheme.overdue;
}

/// Navy gradient app bar with rounded bottom corners and a soft shadow, so it
/// stays visibly separate from the blue cards that scroll up beneath it.
AppBar bhAppBar(
  BuildContext context,
  String title, {
  String? subtitle,
  bool showSignOut = false,
}) {
  final navigation = context.read<AppNavigation>();
  // select() makes the screen rebuild when the tab changes. With read() the
  // tabs kept alive in the tab stack never noticed the change, so the back
  // button was missing (for example on Log Meter Readings).
  final canReturnToHome = context.select<AppNavigation, bool>(
    (n) => n.canReturnToHome,
  );
  final isRootRoute = ModalRoute.of(context)?.isFirst ?? false;
  final showTabBack = isRootRoute && canReturnToHome;

  return AppBar(
    toolbarHeight: 68,
    // The home tab shows the app mark where the other tabs show a back arrow,
    // so every tab title starts at the same place.
    leading: showTabBack
        ? IconButton(
            tooltip: 'Back to main tab',
            icon: const Icon(Icons.arrow_back),
            onPressed: navigation.returnToHomeTab,
          )
        : isRootRoute
        ? const Center(
            child: Icon(Icons.home_work_outlined, color: Colors.white, size: 26),
          )
        : null,
    // A solid color underneath is needed for the elevation shadow; the
    // gradient is painted over it by flexibleSpace.
    backgroundColor: AppTheme.blueDark,
    surfaceTintColor: Colors.transparent,
    foregroundColor: Colors.white,
    elevation: 10,
    scrolledUnderElevation: 10,
    shadowColor: const Color(0x99102A43),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
    ),
    systemOverlayStyle: SystemUiOverlayStyle.light,
    flexibleSpace: Container(
      decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
    ),
    title: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        if (subtitle != null)
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFFD6E4F0)),
          ),
      ],
    ),
    actions: [
      if (showSignOut)
        IconButton(
          tooltip: 'Sign out',
          icon: const Icon(Icons.logout_rounded),
          onPressed: () {
            context.read<AppNavigation>().reset();
            context.read<AuthService>().signOut();
          },
        ),
      const SizedBox(width: 4),
    ],
  );
}

/// Input decoration shared by all text fields.
InputDecoration fieldDecoration(
  String label, {
  String? hint,
  String? errorText,
  Widget? suffix,
  IconData? icon,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: errorText,
    suffixIcon: suffix,
    prefixIcon: icon == null
        ? null
        : Icon(icon, color: AppTheme.muted, size: 20),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    border: border(AppTheme.border),
    enabledBorder: border(AppTheme.border),
    focusedBorder: border(AppTheme.blue, 1.6),
    errorBorder: border(AppTheme.overdue),
    focusedErrorBorder: border(AppTheme.overdue, 1.6),
  );
}

/// Keeps content readable on wide screens (for example Edge on a laptop) by
/// limiting its width and centering it. Phones are not affected.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// White rounded card with a soft shadow. Pass [accentColor] to show a colored
/// strip on the left edge (used for room status).
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.accentColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: const BorderSide(color: AppTheme.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: accentColor == null
              ? content
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 5, color: accentColor),
                      Expanded(child: content),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// Bold heading above a group of cards, with an optional trailing widget.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A label on the left and a value on the right.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.bold = true});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppTheme.muted)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill-shaped label for a room status (Paid, Unpaid, Overdue). Pass [label]
/// to show different text with the same colors, such as "Due in 2 days".
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.label});

  final RoomStatus status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color foreground;
    final IconData icon;
    final String text;
    if (status == RoomStatus.paid) {
      background = AppTheme.paidLight;
      foreground = AppTheme.paid;
      icon = Icons.check_circle_rounded;
      text = 'Paid';
    } else if (status == RoomStatus.unpaid) {
      background = AppTheme.unpaidLight;
      foreground = AppTheme.unpaid;
      icon = Icons.schedule_rounded;
      text = 'Unpaid';
    } else {
      background = AppTheme.overdueLight;
      foreground = AppTheme.overdue;
      icon = Icons.error_rounded;
      text = 'Overdue';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Text(
            label ?? text,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Centered message for empty and error states, with an icon in a soft circle.
class MessageView extends StatelessWidget {
  const MessageView(this.message, {super.key, this.icon, this.title});

  final String message;
  final IconData? icon;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: AppTheme.blueLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 38, color: AppTheme.blue),
              ),
            if (icon != null) const SizedBox(height: 16),
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  title!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
