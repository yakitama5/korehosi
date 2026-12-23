import 'package:flutter_app/app/pages/item/controllers/item_edit_form_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

void main() {
  test('starts a new item with the shared URL', () {
    final draft = ItemEditFormDraft.fromSharedUrl(
      Uri.parse('https://example.com/a'),
    );

    expect(draft.model.urls, ['https://example.com/a']);
    expect(draft.model.name, anyOf(isNull, isEmpty));
    expect(draft.wishDate, isNull);
  });

  test('fills only untouched empty fields', () {
    expect(canAutofill(FormControl<String>()), isTrue);
    expect(canAutofill(FormControl<String>(value: '')), isTrue);
    expect(canAutofill(FormControl<String>(value: '積み木')), isFalse);
    expect(canAutofill(FormControl<String>()..markAsDirty()), isFalse);
  });
}
