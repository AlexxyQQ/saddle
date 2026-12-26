import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/place.dart';
import '../../enums/navigation_place_action.dart';
import '../../formatters/place_content.dart';

class NavigationPlaceTile extends StatelessWidget {
  const NavigationPlaceTile({
    required this.place,
    required this.onTap,
    this.icon = Icons.place_outlined,
    this.title,
    this.actions = const [],
    this.onAction,
    super.key,
  });

  final Place place;
  final VoidCallback onTap;
  final IconData icon;
  final String? title;
  final List<NavigationPlaceAction> actions;
  final ValueChanged<NavigationPlaceAction>? onAction;

  @override
  Widget build(BuildContext context) {
    final id =
        'navigation_place_${place.point.latitude}_${place.point.longitude}';
    return Semantics(
      identifier: id,
      button: true,
      child: SaddleListTile(
        key: Key(id),
        title: title ?? place.title,
        subtitle: place.detail.isEmpty ? null : place.detail,
        icon: icon,
        tone: SaddleTone.neutral,
        onTap: onTap,
        trailing: actions.isEmpty
            ? null
            : PopupMenuButton<NavigationPlaceAction>(
                key: Key('${id}_menu'),
                onSelected: onAction,
                itemBuilder: (_) => [
                  for (final action in actions)
                    PopupMenuItem(value: action, child: Text(action.label)),
                ],
              ),
      ),
    );
  }
}
