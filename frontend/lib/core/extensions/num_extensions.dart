/// Keeps a whole number within an inclusive range.
extension IntRange on int {
  int clamped(int min, int max) => this < min ? min : (this > max ? max : this);
}

/// Keeps a fraction or amount within an inclusive range.
extension DoubleRange on double {
  double clamped(double min, double max) => this < min ? min : (this > max ? max : this);
}
