/// Keeps a whole number within an inclusive range.
extension IntRange on int {
  int clamped(int min, int max) => clamp(min, max).toInt();
}

/// Keeps a fraction or amount within an inclusive range.
extension DoubleRange on double {
  double clamped(double min, double max) => clamp(min, max).toDouble();
}
