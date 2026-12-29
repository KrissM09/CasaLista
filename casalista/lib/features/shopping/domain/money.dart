int thousandths(num value) {
  if (!value.isFinite || value <= 0 || value > 1000000) {
    throw ArgumentError('Cantidad inválida');
  }
  final scaled = value * 1000;
  if (scaled.round() == 0 || (scaled - scaled.round()).abs() > 0.000001) {
    throw ArgumentError('Usa hasta tres decimales');
  }
  return scaled.round();
}

int totalPaid(num quantity, int price) {
  if (price < 0 || price > 1000000000) {
    throw ArgumentError('Precio inválido');
  }
  return (thousandths(quantity) * price + 500) ~/ 1000;
}
