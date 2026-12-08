import '../../../../core/domain/entities/laptop.dart';

/// Ranks laptops for a use case and budget using the per-model profile.
class LaptopScorer {
  const LaptopScorer();

  List<LaptopRecommendation> rank({
    required List<Laptop> laptops,
    required LaptopUseCase useCase,
    required int budget,
    required bool localOnly,
  }) {
    final candidates = laptops.where((laptop) {
      if (localOnly && !laptop.inStock) return false;
      return laptop.price <= budget;
    }).toList();

    final scored = candidates.map((laptop) {
      final profileScore = laptop.useCaseScores[useCase] ?? 70;
      final inStockBonus = laptop.inStock ? 2 : -8;
      final valueBonus = laptop.price <= budget * 0.85 ? 3 : 0;
      final match = (profileScore + inStockBonus + valueBonus).clamp(40, 99);
      return LaptopRecommendation(
        laptop: laptop,
        matchPercent: match,
        reasons: _reasons(laptop, useCase, budget),
      );
    }).toList();

    scored.sort((a, b) {
      final match = b.matchPercent.compareTo(a.matchPercent);
      if (match != 0) return match;
      return a.laptop.price.compareTo(b.laptop.price);
    });
    return scored;
  }

  List<String> _reasons(Laptop laptop, LaptopUseCase useCase, int budget) {
    final reasons = <String>[];
    switch (useCase) {
      case LaptopUseCase.gaming:
        reasons.add('gamingPerformance|${laptop.gpu}');
        if (laptop.display.contains('240Hz') ||
            laptop.display.contains('144Hz')) {
          reasons.add('highRefresh');
        }
        break;
      case LaptopUseCase.engineering:
        reasons.add('engineeringCpu|${laptop.processor}');
        reasons.add('largeProjects|${laptop.ram}');
        break;
      case LaptopUseCase.editing:
        reasons.add('editingGpu|${laptop.gpu}');
        reasons.add('accurateDisplay|${laptop.display}');
        break;
      case LaptopUseCase.threeD:
        reasons.add('renderingMemory|${laptop.ram}');
        reasons.add('3dGpu|${laptop.gpu}');
        break;
      case LaptopUseCase.student:
        reasons.add('studentValue');
        reasons.add('lightweight');
        break;
    }
    if (laptop.inStock) {
      reasons.add('localStock');
    }
    if (laptop.price <= budget * 0.85) {
      reasons.add('underBudget');
    }
    return reasons.take(3).toList();
  }
}
