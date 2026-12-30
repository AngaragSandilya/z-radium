import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/feed_controller.dart';
import '../../state/publications_controller.dart';
import '../theme.dart';
import '../widgets/publication_badge.dart';

/// Publications that have closed or paused, and the switch into their feed.
class TimeMachineScreen extends StatelessWidget {
  const TimeMachineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<FeedController>();
    final publications = context.watch<PublicationsController>();
    final scheme = Theme.of(context).colorScheme;
    final inTimeMachine = feed.mode == FeedMode.timeMachine;
    final archived = publications.archived;

    return Scaffold(
      appBar: AppBar(title: const Text('Time Machine Feed')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            'Publications that have shut down or paused. Their archives are still online, so they get a feed of '
            'their own.',
            style: AppText.ui(14, color: scheme.onSurfaceVariant, height: 1.5),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () {
              feed.setMode(inTimeMachine ? FeedMode.current : FeedMode.timeMachine);
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            icon: const Icon(Icons.history),
            label: Text(inTimeMachine ? 'Back to today’s feed' : 'Open the Time Machine feed'),
          ),
          const SizedBox(height: 14),
          for (final publication in archived)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: PublicationBadge(publication: publication, size: 34),
                title: Text(publication.name),
                subtitle: Text([publication.domain, if (publication.note != null) publication.note!].join(' · ')),
                trailing: Switch(
                  value: publications.isOn(publication.id),
                  onChanged: (value) => publications.setOn(publication.id, value),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
