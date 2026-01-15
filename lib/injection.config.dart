// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:credit_vault/bloc/cards/cards_bloc.dart' as _i370;
import 'package:credit_vault/data/database/database_service.dart' as _i788;
import 'package:credit_vault/data/repositories/card_repository_impl.dart'
    as _i968;
import 'package:credit_vault/domain/repositories/card_repository.dart' as _i926;
import 'package:credit_vault/services/auth_service.dart' as _i589;
import 'package:credit_vault/services/encryption_service.dart' as _i209;
import 'package:credit_vault/services/google_drive_backup_service.dart'
    as _i883;
import 'package:credit_vault/services/icloud_backup_service.dart' as _i753;
import 'package:credit_vault/services/key_manager.dart' as _i481;
import 'package:credit_vault/services/platform_cloud_backup_service.dart'
    as _i919;
import 'package:credit_vault/services/secure_key_generator.dart' as _i770;
import 'package:credit_vault/services/session_key_manager.dart' as _i570;
import 'package:credit_vault/services/test_backup_service.dart' as _i468;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.singleton<_i788.DatabaseService>(() => _i788.DatabaseService());
    gh.singleton<_i209.EncryptionService>(() => _i209.EncryptionService());
    gh.singleton<_i770.SecureKeyGenerator>(() => _i770.SecureKeyGenerator());
    gh.singleton<_i481.KeyManager>(
      () => _i481.KeyManager(gh<_i770.SecureKeyGenerator>()),
    );
    gh.singleton<_i570.SessionKeyManager>(
      () => _i570.SessionKeyManager(gh<_i481.KeyManager>()),
    );
    gh.singleton<_i589.AuthService>(
      () => _i589.AuthService(
        gh<_i481.KeyManager>(),
        gh<_i570.SessionKeyManager>(),
      ),
    );
    gh.singleton<_i926.CardRepository>(
      () => _i968.CardRepositoryImpl(
        gh<_i788.DatabaseService>(),
        gh<_i209.EncryptionService>(),
        gh<_i589.AuthService>(),
      ),
    );
    gh.singleton<_i753.ICloudBackupService>(
      () => _i753.ICloudBackupService(
        gh<_i209.EncryptionService>(),
        gh<_i788.DatabaseService>(),
        gh<_i589.AuthService>(),
      ),
    );
    gh.singleton<_i468.TestBackupService>(
      () => _i468.TestBackupService(
        gh<_i209.EncryptionService>(),
        gh<_i788.DatabaseService>(),
        gh<_i589.AuthService>(),
      ),
    );
    gh.singleton<_i883.GoogleDriveBackupService>(
      () => _i883.GoogleDriveBackupService(
        gh<_i209.EncryptionService>(),
        gh<_i788.DatabaseService>(),
        gh<_i589.AuthService>(),
      ),
    );
    gh.factory<_i370.CardsBloc>(
      () => _i370.CardsBloc(gh<_i926.CardRepository>()),
    );
    gh.singleton<_i919.PlatformCloudBackupService>(
      () => _i919.PlatformCloudBackupService.create(
        gh<_i883.GoogleDriveBackupService>(),
        gh<_i753.ICloudBackupService>(),
        gh<_i468.TestBackupService>(),
        gh<_i788.DatabaseService>(),
      ),
    );
    return this;
  }
}
