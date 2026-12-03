import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/app_navigation.dart';
import '../models/room.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// App bar styled like the blue wireframe headers.
AppBar bhAppBar(
  BuildContext context,
  String title, {
  String? subtitle,
  bool showSignOut = false,
}) {
  return AppBar(
    backgroundColor: AppTheme.blue,
    foregroundColor: Colors.white,
    title: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        if (subtitle != null)
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: Color(0xFFD6E4F0)),
          ),
      ],
    ),
    actions: [
      if (showSignOut)
        IconButton(
          tooltip: 'Sign out',
          icon: const Icon(Icons.logout),
          onPressed: () {
            context.read<AppNavigation>().reset();
            context.read<AuthService>().signOut();
          },
        ),
    ],
  );
}

/// Input decoration shared by all text fields.
InputDecoration fieldDecoration(
  String label, {
  String? hint,
  String? errorText,
  Widget? suffix,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: errorText,
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    border: const OutlineInputBorder(),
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

/// White card with a thin border, used for the summary and room cards.
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      ),
    );
  }
}

/// Bold heading above a group of cards.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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
      padding: const EdgeInsets.symmetric(vertical: 5),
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
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner that marks a feature as mock behavior. Shown on every screen that
/// uses MockStore so the demo clearly separates mock from connected features.
class MockNotice extends StatelessWidget {
  const MockNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        border: Border.all(color: AppTheme.unpaid),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.science_outlined, size: 18, color: AppTheme.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'MOCK DATA: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: message),
                ],
              ),
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small colored label for a room status (Paid, Unpaid, Overdue).
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.label});

  final RoomStatus status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String text;
    if (status == RoomStatus.paid) {
      color = AppTheme.paid;
      text = 'Paid';
    } else if (status == RoomStatus.unpaid) {
      color = AppTheme.unpaid;
      text = 'Unpaid';
    } else {
      color = AppTheme.overdue;
      text = 'Overdue';
    }
    final onColor = status == RoomStatus.unpaid ? Colors.black87 : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label ?? text,
        style: TextStyle(
          color: onColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Centered message used for empty and error states.
class MessageView extends StatelessWidget {
  const MessageView(this.message, {super.key, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) Icon(icon, size: 40, color: AppTheme.muted),
            if (icon != null) const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}
