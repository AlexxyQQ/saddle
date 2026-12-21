import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/display_line_preset.dart';
import 'package:saddle/features/vehicle_settings/presentation/formatters/display_line_preview.dart';

void main() {
  group('DisplayLinePreset.insertInto', () {
    test('fills an empty line', () {
      final next = DisplayLinePreset.range.insertInto(
        value: TextEditingValue.empty,
      );
      expect(next.text, '{range} KM');
      expect(next.selection, const TextSelection.collapsed(offset: 10));
    });

    test('appends after existing text when the field has no selection', () {
      final next = DisplayLinePreset.time.insertInto(
        value: const TextEditingValue(text: 'RIDE'),
      );
      expect(next.text, 'RIDE {time}');
    });

    test('inserts at the cursor and keeps the rest of the line', () {
      final next = DisplayLinePreset.odo.insertInto(
        value: const TextEditingValue(
          text: 'AB{trip} KM',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(next.text, 'AB {odo} KM {trip} KM');
      expect(next.selection, const TextSelection.collapsed(offset: 11));
    });

    test('replaces the selected text', () {
      final next = DisplayLinePreset.temp.insertInto(
        value: const TextEditingValue(
          text: 'X OLD Y',
          selection: TextSelection(baseOffset: 2, extentOffset: 5),
        ),
      );
      expect(next.text, 'X {temp} Y');
    });

    test('every preset points at its own display token', () {
      for (final preset in DisplayLinePreset.values) {
        expect(preset.template, contains('{${preset.token.key}}'));
      }
    });
  });

  group('DisplayLinePreview', () {
    test('renders tokens with sample values', () {
      expect(DisplayLinePreview.render(template: '{range} KM'), '142 KM');
      expect(DisplayLinePreview.render(template: '{time}'), '9 41 AM');
    });

    test('shows non-displayable characters the way the cluster does', () {
      expect(DisplayLinePreview.render(template: 'GO!'), 'GOX');
    });

    test('flags and truncates lines longer than the cluster', () {
      const long = '{odo} KM {trip} KM {range} KM';
      final rendered = DisplayLinePreview.render(template: long);
      expect(DisplayLinePreview.overflows(rendered: rendered), isTrue);
      expect(
        DisplayLinePreview.shown(rendered: rendered).length,
        lessThanOrEqualTo(DisplayLinePreview.clusterMax),
      );
      expect(DisplayLinePreview.overflows(rendered: '142 KM'), isFalse);
    });
  });
}
