import 'package:flutter/material.dart';

import '../domain/money.dart';

class WorksheetTotal extends StatelessWidget {
  const WorksheetTotal({
    super.key,
    required this.label,
    required this.amount,
    this.emphasized = false,
    this.caption,
  });

  final String label;
  final Money amount;
  final bool emphasized;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(emphasized ? 24 : 16),
      decoration: BoxDecoration(
        color: emphasized
            ? theme.colorScheme.secondary
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'THB ${amount.format()}',
            style:
                (emphasized
                        ? theme.textTheme.headlineMedium
                        : theme.textTheme.titleLarge)
                    ?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (caption != null) ...[
            const SizedBox(height: 8),
            Text(caption!, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class WorksheetSectionHeading extends StatelessWidget {
  const WorksheetSectionHeading({
    super.key,
    required this.title,
    required this.action,
  });

  final String title;
  final Widget action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final heading = Text(
        title,
        style: Theme.of(context).textTheme.titleLarge,
      );
      if (constraints.maxWidth < 340 ||
          MediaQuery.textScalerOf(context).scale(14) > 18) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [heading, action],
        );
      }
      return Row(
        children: [
          Expanded(child: heading),
          const SizedBox(width: 8),
          action,
        ],
      );
    },
  );
}

/// Keeps large amounts and long names readable without shrinking text.
class WorksheetRecordRow extends StatelessWidget {
  const WorksheetRecordRow({
    super.key,
    required this.name,
    required this.amount,
    required this.menu,
    this.details = const [],
  });

  final String name;
  final Money amount;
  final Widget menu;
  final List<Widget> details;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final title = Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium,
                  );
                  final value = Text(
                    'THB ${amount.format()}',
                    style: Theme.of(context).textTheme.titleSmall,
                  );
                  if (constraints.maxWidth < 250 ||
                      MediaQuery.textScalerOf(context).scale(14) > 18) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [title, const SizedBox(height: 6), value],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: 12),
                      Flexible(child: value),
                    ],
                  );
                },
              ),
              for (final detail in details) ...[
                const SizedBox(height: 6),
                detail,
              ],
            ],
          ),
        ),
        const SizedBox(width: 4),
        menu,
      ],
    ),
  );
}

class WorksheetNotice extends StatelessWidget {
  const WorksheetNotice({super.key, required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(child: Text(message)),
      ],
    ),
  );
}
