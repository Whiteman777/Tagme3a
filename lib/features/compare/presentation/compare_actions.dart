import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/app_routes.dart';
import '../../../core/presentation/widgets/app_snack.dart';
import '../domain/entities/compare_item.dart';
import 'bloc/compare_bloc.dart';
import 'bloc/compare_event.dart';

/// Adds or removes an item from the shared comparison list, showing feedback
/// and a shortcut to the comparison screen.
void toggleCompare(BuildContext context, CompareItem item) {
  final bloc = context.read<CompareBloc>();
  final wasSelected = bloc.state.contains(item.id);
  if (!wasSelected && bloc.state.isFull) {
    AppSnack.show(
      context,
      'المقارنة وصلت للحد الأقصى (${bloc.state.maxItems} منتجات).',
      icon: Icons.info_outline_rounded,
    );
    return;
  }

  final navigator = Navigator.of(context);
  bloc.add(CompareItemToggled(item));
  AppSnack.show(
    context,
    wasSelected
        ? 'تمت إزالة ${item.name} من المقارنة'
        : 'تمت إضافة ${item.name} للمقارنة',
    icon: Icons.compare_arrows_rounded,
    actionLabel: wasSelected ? null : 'عرض',
    onAction: wasSelected ? null : () => navigator.push(AppRoutes.compare()),
  );
}
