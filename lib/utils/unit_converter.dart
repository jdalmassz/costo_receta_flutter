double convertToBaseUnit(double amount, String unit) {
  switch (unit) {
    case 'g': return amount;
    case 'kg': return amount * 1000;
    case 'ml': return amount;
    case 'L': return amount * 1000;
    case 'unidad': return amount * 100;
    case 'cda': return amount * 15;
    case 'cdta': return amount * 5;
    case 'taza': return amount * 120;
    default: return amount;
  }
}

double getCostPerUnit(double cost, double amount, String unit) {
  final baseAmount = convertToBaseUnit(amount, unit);
  return baseAmount > 0 ? cost / baseAmount : 0.0;
}
