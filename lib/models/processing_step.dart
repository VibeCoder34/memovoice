enum ProcessingStatus { pending, inProgress, done, failed }

class ProcessingStep {
  final String name;
  ProcessingStatus status;

  ProcessingStep({required this.name, required this.status});
}
