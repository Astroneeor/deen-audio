import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../data/city_index.dart';
import '../providers/city_providers.dart';

/// Picks the prayer location without typing coordinates: a search over the
/// bundled, offline city list, with the matches listed underneath. Where
/// the platform can say where the device is (the web app) it also offers
/// "Use my location". The choice is saved by [LocationActions].
class CityPicker extends ConsumerStatefulWidget {
  const CityPicker({super.key});

  @override
  ConsumerState<CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends ConsumerState<CityPicker> {
  final _ctrl = TextEditingController();
  String _typed = '';
  bool _locating = false;
  String? _note;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _choose(City city) async {
    _ctrl.clear();
    setState(() {
      _typed = '';
      _note = null;
    });
    FocusScope.of(context).unfocus();
    await ref.read(locationActionsProvider).chooseCity(city);
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _note = null;
    });
    final ok = await ref.read(locationActionsProvider).useDeviceLocation();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _note = ok
          ? null
          : "The browser didn't share a location. Search for your city "
                'instead.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final canLocate = ref.watch(platformCapabilitiesProvider).hasGeolocation;
    final index = ref.watch(cityIndexProvider);
    final matches = ref.watch(citySearchProvider(_typed));
    final searched = _typed.trim().length >= 2;
    final border = OutlineInputBorder(
      borderRadius: SakinaShape.radius,
      borderSide: BorderSide(color: sk.rule),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _ctrl,
          textInputAction: TextInputAction.search,
          style: TextStyle(color: sk.text, fontSize: 13),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Search for your city',
            hintStyle: TextStyle(color: sk.textMuted, fontSize: 13),
            prefixIcon: Icon(Icons.search, size: 18, color: sk.textMuted),
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: BorderSide(color: sk.brassText),
            ),
          ),
          onChanged: (v) => setState(() => _typed = v),
          onSubmitted: (_) {
            if (matches.isNotEmpty) _choose(matches.first);
          },
        ),
        for (final city in matches)
          InkWell(
            onTap: () => _choose(city),
            child: Container(
              // Tall enough to tap on a phone.
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.place_outlined, size: 16, color: sk.textMuted),
                  const SizedBox(width: SakinaShape.space2),
                  Expanded(
                    child: Text(
                      city.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: sk.text, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (searched && matches.isEmpty && !index.isLoading)
          _Hint(
            index.hasError
                ? "The city list couldn't be loaded. Enter coordinates "
                      'instead.'
                : 'No city by that name in the list. Try a larger city '
                      'nearby, or enter coordinates.',
          ),
        if (canLocate)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _locating ? null : _locate,
              style: TextButton.styleFrom(foregroundColor: sk.text),
              icon: const Icon(Icons.my_location, size: 16),
              label: Text(_locating ? 'Finding you…' : 'Use my location'),
            ),
          ),
        if (_note != null) _Hint(_note!),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: TextStyle(color: context.sk.textMuted, fontSize: SakinaType.xs),
    ),
  );
}
