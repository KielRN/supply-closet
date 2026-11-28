import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../models/supply_item.dart';
import '../../services/gamification_service.dart';

class SupplyFinderList extends StatelessWidget {
  const SupplyFinderList({
    super.key,
    required this.roomName,
    required this.unitName,
    required this.controller,
    required this.supplies,
    required this.found,
    required this.loading,
    required this.hasError,
    required this.onRetry,
    required this.onRoom,
    required this.onSetup,
    required this.onRequests,
    required this.onTag,
    required this.onHints,
    required this.onPreview,
    required this.onSelect,
    required this.xp,
    required this.roomView,
    required this.huntControls,
  });

  final String roomName;
  final String unitName;
  final TextEditingController controller;
  final List<SupplyItem> supplies;
  final Set<String> found;
  final int? xp;
  final Widget roomView;
  final Widget huntControls;
  final bool loading;
  final bool hasError;
  final VoidCallback onRetry,
      onRoom,
      onSetup,
      onRequests,
      onTag,
      onHints,
      onPreview;
  final ValueChanged<SupplyItem> onSelect;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final query = controller.text.trim();
    const mint = Color(0xFF91F4D1);
    const ink = Color(0xFF0B1C2A);
    final actions = <String, VoidCallback>{
      'Room setup': onSetup,
      'Room hints': onHints,
      '3D room preview': onPreview,
    };
    return SafeArea(
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF183A42), ink, Color(0xFF102535)]),
                ),
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            if (Navigator.canPop(context))
                              const BackButton(color: Colors.white),
                            const Icon(Icons.gps_fixed_rounded,
                                color: mint, size: 26),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Semantics(
                                    header: true,
                                    child: Text('AR Finder',
                                        style: text.displayLarge?.copyWith(
                                            color: Colors.white,
                                            fontSize: 28,
                                            letterSpacing: -0.8)))),
                            PopupMenuButton<String>(
                              tooltip: 'Room options',
                              icon: const Icon(Icons.more_vert_rounded,
                                  color: Colors.white),
                              onSelected: (label) => actions[label]!(),
                              itemBuilder: (_) => [
                                for (final label in actions.keys)
                                  PopupMenuItem(
                                      value: label, child: Text(label))
                              ],
                            ),
                          ]),
                          Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: onRoom,
                                style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFFDAE8EB),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    minimumSize: const Size(48, 48)),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.meeting_room_outlined,
                                          size: 20),
                                      const SizedBox(width: 8),
                                      Flexible(
                                          child: Text('$unitName · $roomName',
                                              style: const TextStyle(
                                                  fontSize: 16))),
                                      const Icon(Icons.expand_more_rounded),
                                    ]),
                              )),
                          if (query.isEmpty || supplies.isNotEmpty)
                            Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B1C2A),
                                border:
                                    Border.all(color: const Color(0xFF385A66)),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 14, right: 4),
                                      child: Row(children: [
                                        const Icon(Icons.layers_outlined,
                                            size: 20, color: mint),
                                        const SizedBox(width: 8),
                                        const Expanded(
                                            child: Text('Room preview',
                                                style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white))),
                                        IconButton(
                                            tooltip: 'Expand room preview',
                                            onPressed: onPreview,
                                            color: mint,
                                            icon: const Icon(
                                                Icons.open_in_full_rounded,
                                                size: 20)),
                                      ]),
                                    ),
                                    ClipRect(
                                        child: SizedBox(
                                            height: 150,
                                            child: FittedBox(
                                                fit: BoxFit.contain,
                                                child: SizedBox(
                                                    width: 430,
                                                    height: 224,
                                                    child: roomView)))),
                                    if (xp != null) ...[
                                      Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                              16, 8, 16, 6),
                                          child: Row(children: [
                                            const Icon(Icons.bolt_rounded,
                                                size: 19,
                                                color: Color(0xFFFFCB70)),
                                            const SizedBox(width: 4),
                                            Expanded(
                                                child: Text(
                                                    'Level ${GamificationService.levelFromXp(xp!)}  ·  $xp XP',
                                                    style: const TextStyle(
                                                        fontSize: 16,
                                                        color:
                                                            Color(0xFFFFD899),
                                                        fontWeight:
                                                            FontWeight.w600))),
                                          ])),
                                      LinearProgressIndicator(
                                          value:
                                              GamificationService.levelProgress(
                                                  xp!),
                                          semanticsLabel: 'Level progress',
                                          minHeight: 3,
                                          backgroundColor:
                                              const Color(0xFF28414F),
                                          color: const Color(0xFFFFC568)),
                                    ],
                                    Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: huntControls),
                                  ]),
                            ),
                        ]))),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            sliver: SliverList.list(children: [
              Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Supply targets', style: text.titleLarge),
                    TextButton.icon(
                        onPressed: onRequests,
                        icon: const Icon(Icons.flag_outlined, size: 18),
                        style: TextButton.styleFrom(
                            foregroundColor: SupplyClosetColors.tealDark,
                            minimumSize: const Size(48, 48)),
                        label: const Text('Bounties')),
                  ]),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.search,
                  style: text.bodyLarge,
                  decoration: InputDecoration(
                    labelText: 'Search supplies',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: controller.clear,
                            icon: const Icon(Icons.close_rounded)),
                  ),
                ),
              ),
            ]),
          ),
          if (hasError || loading || supplies.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              sliver: SliverToBoxAdapter(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    if (loading && !hasError)
                      const LinearProgressIndicator(
                          semanticsLabel: 'Loading supplies')
                    else if (hasError) ...[
                      Text('Couldn’t load supplies for this room.',
                          style: text.bodyLarge),
                      TextButton(
                          onPressed: onRetry, child: const Text('Try again')),
                    ] else ...[
                      Text(
                          query.isEmpty
                              ? 'No supplies tagged here yet'
                              : 'No matching supplies',
                          style: text.titleLarge),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                          onPressed: onTag,
                          icon: const Icon(Icons.add_location_alt_outlined),
                          label: const Text('Tag a supply'),
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              backgroundColor: SupplyClosetColors.tealDark)),
                      TextButton(
                          onPressed: query.isEmpty ? onSetup : onRequests,
                          style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48)),
                          child: Text(query.isEmpty
                              ? 'Room setup and saved bins'
                              : 'Request this supply')),
                    ],
                  ])),
            )
          else
            SliverList.builder(
                itemCount: supplies.length,
                itemBuilder: (context, index) {
                  final item = supplies[index];
                  final isFound = found.contains(item.id);
                  return Column(children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 6),
                      title: Text(item.name, style: text.titleMedium),
                      subtitle: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(item.location.displayLabel,
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: SupplyClosetColors.tealDark))),
                      trailing: isFound
                          ? const Icon(Icons.check_circle_outline,
                              semanticLabel: 'Found',
                              color: SupplyClosetColors.tealDark)
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: () => onSelect(item),
                    ),
                    const Divider(height: 1, indent: 24, endIndent: 24),
                  ]);
                }),
        ],
      ),
    );
  }
}
