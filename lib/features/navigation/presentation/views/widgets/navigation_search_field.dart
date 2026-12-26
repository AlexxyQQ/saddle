import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../bloc/navigation_bloc.dart';

class NavigationSearchField extends StatefulWidget {
  const NavigationSearchField({required this.enabled, super.key});

  final bool enabled;

  @override
  State<NavigationSearchField> createState() => _NavigationSearchFieldState();
}

class _NavigationSearchFieldState extends State<NavigationSearchField> {
  final _controller = TextEditingController();

  void _changed(String value) {
    context.read<NavigationBloc>().add(
      NavigationQueryChanged(
        query: value,
        languageCode: Localizations.localeOf(context).languageCode,
      ),
    );
  }

  void _clear() {
    _controller.clear();
    _changed('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'navigation_search_field',
    textField: true,
    child: TextField(
      key: const Key('navigation_search_field'),
      controller: _controller,
      enabled: widget.enabled,
      textInputAction: TextInputAction.search,
      onChanged: _changed,
      decoration: InputDecoration(
        labelText: LocaleKeys.features_navigation_searchLabel.tr(),
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : Semantics(
                  identifier: 'navigation_search_clear',
                  child: IconButton(
                    key: const Key('navigation_search_clear'),
                    tooltip: LocaleKeys.features_navigation_searchClear.tr(),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _clear,
                  ),
                ),
        ),
      ),
    ),
  );
}
