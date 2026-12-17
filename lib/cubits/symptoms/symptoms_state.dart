sealed class SymptomsState {
  const SymptomsState();
}

final class SymptomsInitial extends SymptomsState {
  const SymptomsInitial();
}

final class SymptomsSaving extends SymptomsState {
  const SymptomsSaving();
}

final class SymptomsSaved extends SymptomsState {
  const SymptomsSaved(this.feelingLevel);
  final int feelingLevel;
}

final class SymptomsError extends SymptomsState {
  const SymptomsError(this.message);
  final String message;
}
