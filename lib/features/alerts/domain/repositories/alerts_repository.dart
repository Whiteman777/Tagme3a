import '../../../../core/domain/entities/product.dart';
import '../../../../core/domain/entities/price_alert.dart';

abstract class AlertsRepository {
  Future<List<PriceAlert>> getAlerts();
  Future<PriceAlert> createAlert(Product product);
  Future<void> setActive(String id, bool active);
  Future<void> deleteAlert(String id);
  Future<void> registerDeviceToken(String token, String platform);
}
