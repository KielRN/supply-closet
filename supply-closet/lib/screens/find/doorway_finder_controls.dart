import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/supply_item.dart';
import '../../models/supply_room.dart';
import '../../models/user_profile.dart';
import '../../services/doorway_scan.dart';
import '../room/room_initiation_screen.dart';

class SupplyDetailsSheet extends StatelessWidget {
  const SupplyDetailsSheet({
    super.key,
    required this.item,
    required this.room,
    required this.profile,
    required this.alreadyFound,
    required this.onPreview,
  });

  final SupplyItem item;
  final SupplyRoom room;
  final UserProfile? profile;
  final bool alreadyFound;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (RoomInitiationScreen.usesDoorwayScanner)
            DoorwayFinderControls(room: room, profile: profile, supply: item,
              onFound: alreadyFound ? null : () => Navigator.pop(context, true))
          else ...[
            Text(item.name, style: Theme.of(context).textTheme.titleLarge),
            Text(item.location.displayLabel, style: Theme.of(context).textTheme.headlineMedium),
            TextButton(onPressed: () {
              Navigator.pop(context);
              onPreview();
            }, child: const Text('Open room view')),
          ],
          const Divider(height: 24),
          FilledButton.icon(
            onPressed: alreadyFound ? null : () => Navigator.pop(context, true),
            icon: const Icon(Icons.check_rounded),
            label: Text(alreadyFound ? 'Marked as found' : 'Found it'),
            style: FilledButton.styleFrom(backgroundColor: SupplyClosetColors.tealDark,
              minimumSize: const Size.fromHeight(52)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('Report missing'),
          ),
        ]),
      ),
    );
  }
}

/// Finds the selected supply using only a measurement saved for its exact bin.
class DoorwayFinderControls extends StatefulWidget {
  final SupplyRoom room;
  final UserProfile? profile;
  final SupplyItem? supply;
  final bool featured;
  final VoidCallback? onFound;
  final DoorwayScanService? scanner;

  const DoorwayFinderControls({
    super.key,
    required this.room,
    required this.profile,
    required this.supply,
    this.featured = false,
    this.onFound,
    this.scanner,
  });

  @override
  State<DoorwayFinderControls> createState() => _DoorwayFinderControlsState();
}

class _DoorwayFinderControlsState extends State<DoorwayFinderControls> {
  late final _scanner = widget.scanner ?? DoorwayScanService();
  Future<DoorwayMap?>? _load;
  bool _wasCurrent = false;
  bool _finding = false;
  String _message = '';

  bool get _hasScope => widget.profile?.facilityId != null && widget.profile?.unitId != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current && !_wasCurrent && _hasScope) _load = _readMap();
    _wasCurrent = current;
  }

  @override
  void didUpdateWidget(DoorwayFinderControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.supply?.id != oldWidget.supply?.id) _message = '';
  }

  Future<DoorwayMap?> _readMap() => _scanner.load(
        uid: widget.profile!.uid,
        facilityId: widget.profile!.facilityId!,
        unitId: widget.profile!.unitId!,
        roomId: widget.room.id,
      );

  Future<void> _setup() async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => RoomInitiationScreen(
        roomId: widget.room.id,
        roomName: widget.room.name,
        roomIsInitiated: widget.room.isInitiated,
        initialShelf: widget.supply?.location.shelf,
        initialBin: widget.supply?.location.bin,
      ),
    ));
    if (mounted && _hasScope) setState(() => _load = _readMap());
  }

  Future<void> _find(DoorwayMap map, String key) async {
    if (_finding) return;
    final supplyName = widget.supply?.name;
    final bin = DoorwayMap.binLabel(key);
    setState(() {
      _finding = true;
      _message = '';
    });
    try {
      final result = await _scanner.scan(
        roomName: widget.room.name,
        label: supplyName == null ? bin : '$supplyName · $bin',
        point: map.bins[key]!,
        width: map.width,
        claimSupply: widget.onFound != null,
      );
      if (!mounted) return;
      if (result.status == 'found') {
        widget.onFound?.call();
      } else if (result.status != 'cancelled') {
        setState(() => _message = result.message);
      }
    } catch (_) {
      if (mounted) setState(() => _message = 'AR is unavailable. Use the shelf and bin labels.');
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final supply = widget.supply;
    final shelf = supply?.location.shelf?.trim() ?? '';
    final bin = supply?.location.bin;
    final supplyKey = shelf.isNotEmpty && bin != null && bin > 0 ? DoorwayMap.binKey(shelf, bin) : null;
    return FutureBuilder<DoorwayMap?>(
      future: _load,
      builder: (context, snapshot) {
        final map = snapshot.data;
        final key = supply != null ? supplyKey : map?.bins.keys.lastOrNull;
        final mapped = key != null && map != null && map.bins.containsKey(key);
        final ready = snapshot.connectionState == ConnectionState.done;
        final featured = widget.featured;
        final accent = featured ? const Color(0xFF91F4D1) : SupplyClosetColors.tealDark;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (supply != null || mapped) ...[
              Text(supply?.name ?? 'Last mapped bin', style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: featured ? Colors.white : null, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(supply?.location.displayLabel ?? DoorwayMap.binLabel(key!),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: accent)),
              const SizedBox(height: 12),
            ],
            if (mapped)
              FilledButton.icon(
                onPressed: _finding || !ready ? null : () => _find(map, key),
                style: FilledButton.styleFrom(backgroundColor: accent,
                  foregroundColor: featured ? const Color(0xFF092C26) : Colors.white,
                  minimumSize: const Size.fromHeight(50)),
                icon: const Icon(Icons.center_focus_strong_rounded),
                label: Text(featured ? 'Start AR hunt' : 'Find from doorway'),
              ),
            if (!_hasScope || snapshot.hasError || (ready && !mapped))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  !_hasScope ? 'Set your facility and unit in Profile to use doorway tracking.'
                    : snapshot.hasError ? 'Could not load the doorway map on this phone.'
                    : supply == null ? 'No bins mapped on this phone yet.'
                    : supplyKey == null ? 'Tag a shelf and bin for this item to use doorway tracking.'
                    : 'Map this bin to find it with the camera.',
                  style: TextStyle(fontSize: 16, color: featured ? Colors.white70 : null),
                ),
              ),
            if (_message.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Semantics(liveRegion: true, child: Text(_message,
                  style: TextStyle(fontSize: 16, color: featured ? Colors.white : null))),
              ),
            if (_hasScope && ready && (!mapped || supply == null))
              Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                onPressed: _finding ? null : _setup,
                style: TextButton.styleFrom(minimumSize: const Size(48, 48),
                    foregroundColor: accent),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(supplyKey != null && !mapped ? 'Map this bin' : 'Room setup'),
              )),
          ],
        );
      },
    );
  }
}
