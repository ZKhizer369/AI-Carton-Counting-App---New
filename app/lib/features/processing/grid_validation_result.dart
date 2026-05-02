class GridValidationResult {
  const GridValidationResult._({
    required this.isValid,
    this.reason,
  });

  factory GridValidationResult.valid() {
    return const GridValidationResult._(isValid: true);
  }

  factory GridValidationResult.invalid(String reason) {
    return GridValidationResult._(
      isValid: false,
      reason: reason,
    );
  }

  final bool isValid;
  final String? reason;
}
