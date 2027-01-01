extension FilledParts on List<String> {
  /// The parts that are not empty, joined by [separator].
  String joinFilled(String separator) => where((part) => part.isNotEmpty).join(separator);
}
