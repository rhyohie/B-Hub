import 'package:bh_hub/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a bare room number reads as a room', () {
    expect(roomLabel('1'), 'Room 1');
    expect(roomLabel(' 12 '), 'Room 12');
    expect(roomLabel('2B'), 'Room 2B');
  });

  test('names that already say what they are stay the same', () {
    expect(roomLabel('Room 105'), 'Room 105');
    expect(roomLabel('Annex'), 'Annex');
  });
}
