import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../providers/room_provider.dart';

/// Inline so a room error never hides books on Home or Notifications.
class RoomStatus extends StatelessWidget {
  const RoomStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RoomProvider>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: state.error == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.error!, textAlign: TextAlign.center),
                TextButton(
                  onPressed: state.retry,
                  child: const Text('Try Again'),
                ),
              ],
            ),
    );
  }
}
