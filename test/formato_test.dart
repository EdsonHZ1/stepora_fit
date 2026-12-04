import 'package:flutter_test/flutter_test.dart';
import 'package:stepora_fit/core/formato.dart';

void main() {
  test('Formato de miles y distancia', () {
    expect(Formato.miles(6842), '6,842');
    expect(Formato.distancia(850), '850 m');
    expect(Formato.distancia(3210), '3.21 km');
  });
}
