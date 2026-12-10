import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/staff_session.dart';
import '../../data/users_repository.dart';

import '../requisitions/requisition_providers.dart';
import 'batch_code.dart';
import 'fermentation_notifications.dart';

final fermentationNotificationsProvider = Provider(
  (ref) => FermentationNotifications(),
);

final batchCodesProvider = Provider<BatchCodes>((ref) {
  final codes = BatchCodes();
  ref.onDispose(codes.close);
  return codes;
});

final inventoryRepositoryProvider = Provider(
  (ref) => ref.watch(inventoryProvider),
);

final inventoryUsersRepositoryProvider = Provider(
  (ref) => UsersRepository(ref.watch(firestoreProvider)),
);
