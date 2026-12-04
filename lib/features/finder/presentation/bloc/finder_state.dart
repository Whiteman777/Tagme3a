import 'package:equatable/equatable.dart';

import '../../domain/entities/finder_request.dart';
import '../../domain/entities/finder_result.dart';

enum FinderStatus { editing, loading, success, failure }

class FinderState extends Equatable {
  const FinderState({
    this.request = const FinderRequest(),
    this.status = FinderStatus.editing,
    this.result,
    this.errorMessage,
  });

  final FinderRequest request;
  final FinderStatus status;
  final FinderResult? result;
  final String? errorMessage;

  bool get isSubmitting => status == FinderStatus.loading;

  bool get canSubmit => request.isValid;

  FinderState copyWith({
    FinderRequest? request,
    FinderStatus? status,
    FinderResult? result,
    String? errorMessage,
  }) {
    return FinderState(
      request: request ?? this.request,
      status: status ?? this.status,
      result: result ?? this.result,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [request, status, result, errorMessage];
}
