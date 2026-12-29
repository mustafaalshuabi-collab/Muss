// ignore_for_file: deprecated_member_use
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/domain/update/update_models.dart';

String updateFailureMessage(AppStrings s, UpdateFailureType type) {
  switch (type) {
    case UpdateFailureType.offline:
      return s.updateErrorOffline;
    case UpdateFailureType.network:
      return s.updateErrorNetwork;
    case UpdateFailureType.server:
      return s.updateErrorServer;
    case UpdateFailureType.integrity:
      return s.updateErrorIntegrity;
    case UpdateFailureType.storage:
      return s.updateErrorStorage;
    case UpdateFailureType.permission:
      return s.updateErrorPermission;
    case UpdateFailureType.installer:
      return s.updateErrorInstaller;
    case UpdateFailureType.metadata:
      return s.updateErrorMetadata;
    case UpdateFailureType.play:
      return s.updateErrorPlay;
    case UpdateFailureType.cancelled:
      return s.updateCanceled;
    case UpdateFailureType.unknown:
      return s.updateErrorUnknown;
  }
}
