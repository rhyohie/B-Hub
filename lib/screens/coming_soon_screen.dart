import 'package:flutter/material.dart';

import '../widgets/common.dart';

/// Placeholder for screens that are built in later steps.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bhAppBar(context, title, subtitle: subtitle, showSignOut: true),
      body: const MessageView(
        'This screen is planned for a later build step.',
        icon: Icons.construction,
      ),
    );
  }
}
