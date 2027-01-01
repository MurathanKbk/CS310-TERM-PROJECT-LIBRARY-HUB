import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../providers/room_provider.dart';
import '../../core/widgets/stale_data_banner.dart';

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

class RoomCacheNotice extends StatelessWidget {
  const RoomCacheNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final cached = context.select<RoomProvider, bool>(
      (p) => p.showingSavedData,
    );
    // Firestore gives us the source of a snapshot, not its last sync time.
    return cached
        ? const StaleDataBanner(savedAt: null)
        : const SizedBox.shrink();
  }
}
