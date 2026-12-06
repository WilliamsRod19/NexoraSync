import 'package:flutter_test/flutter_test.dart';
import 'package:nexorasync/core/utils/track_matching.dart';

void main() {
  test('normaliza acentos, mayúsculas y puntuación', () {
    expect(
      normalizeForMatching('  Canción   Ñandú!!! '),
      'cancion nandu',
    );
    expect(normalizeForMatching('AC/DC · Live'), 'ac dc live');
  });

  test('la clave de canción ignora variantes de escritura', () {
    final original = trackMatchKey(
      title: 'Canción Ñandú (Live)',
      artist: 'AC/DC',
    );
    final variant = trackMatchKey(
      title: 'cancion nandu live',
      artist: 'ac dc',
    );

    expect(original, variant);
  });

  test('distingue canciones con distinto artista', () {
    expect(
      trackMatchKey(title: 'Misma canción', artist: 'Artista A'),
      isNot(trackMatchKey(title: 'Misma canción', artist: 'Artista B')),
    );
  });
}
