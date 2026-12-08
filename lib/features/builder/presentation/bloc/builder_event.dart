import 'package:equatable/equatable.dart';

import '../../../../core/domain/entities/pc_build.dart';
import '../../../../core/domain/entities/product.dart';

abstract class BuilderEvent extends Equatable {
  const BuilderEvent();

  @override
  List<Object?> get props => [];
}

class BuilderStarted extends BuilderEvent {
  const BuilderStarted();
}

class BuilderCleared extends BuilderEvent {
  const BuilderCleared();
}

class BuilderBuildLoaded extends BuilderEvent {
  const BuilderBuildLoaded(this.parts);

  final Map<ComponentSlot, BuildPart> parts;

  @override
  List<Object?> get props => [parts];
}

class BuilderBuildPrepared extends BuilderEvent {
  const BuilderBuildPrepared({required this.parts, required this.product});

  final Map<ComponentSlot, BuildPart> parts;
  final Product product;

  @override
  List<Object?> get props => [parts, product];
}

class BuilderPartSelected extends BuilderEvent {
  const BuilderPartSelected({required this.slot, required this.part});

  final ComponentSlot slot;
  final BuildPart part;

  @override
  List<Object?> get props => [slot, part];
}

class BuilderPartRemoved extends BuilderEvent {
  const BuilderPartRemoved(this.slot);

  final ComponentSlot slot;

  @override
  List<Object?> get props => [slot];
}

class BuilderWarningFixRequested extends BuilderEvent {
  const BuilderWarningFixRequested(this.warning);

  final BuildWarning warning;

  @override
  List<Object?> get props => [warning];
}

class BuilderAutoOptimizeRequested extends BuilderEvent {
  const BuilderAutoOptimizeRequested();
}

class BuilderProductAdded extends BuilderEvent {
  const BuilderProductAdded(this.product);

  final Product product;

  @override
  List<Object?> get props => [product];
}
