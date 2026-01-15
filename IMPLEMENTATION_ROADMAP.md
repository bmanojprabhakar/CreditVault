# CreditVault - Step-by-Step Implementation Roadmap

## Quick Start Guide

This roadmap transforms your current Flutter app into a production-ready, secure credit card storage application. Follow each phase sequentially to ensure proper security implementation.

## Pre-Implementation Setup

### 1. Update pubspec.yaml Dependencies
```yaml
dependencies:
  flutter:
    sdk: flutter

  # Current dependencies (keep these)
  provider: ^6.1.2
  flutter_secure_storage: ^9.2.2
  flutter_staggered_animations: ^1.1.1
  animations: ^2.0.11
  font_awesome_flutter: ^10.7.0
  flutter_credit_card: ^4.0.1
  url_launcher: ^6.2.5

  # NEW: Add these security dependencies
  sqflite_sqlcipher: ^2.3.3
  cryptography: ^2.7.0
  crypto: ^3.0.3
  local_auth: ^2.1.8

  # NEW: State management upgrade
  flutter_bloc: ^8.1.3
  equatable: ^2.0.5

  # NEW: Dependency injection
  get_it: ^7.6.4
  injectable: ^2.3.2

  # NEW: Cloud backup
  googleapis: ^11.4.0
  google_sign_in: ^6.1.6

  # NEW: Device security
  device_info_plus: ^10.1.0
  package_info_plus: ^8.0.0

  # NEW: Testing
  mockito: ^5.4.4

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.8
  injectable_generator: ^2.4.1
  json_annotation: ^4.8.1
  json_serializable: ^6.7.1
```

### 2. Platform Configuration Updates

**Android (android/app/build.gradle):**
```gradle
android {
    compileSdk 34
    ndkVersion flutter.ndkVersion

    defaultConfig {
        minSdkVersion 21  // Increased for SQLCipher
        targetSdkVersion 34
    }
}
```

**Android Permissions (android/app/src/main/AndroidManifest.xml):**
```xml
<uses-permission android:name="android.permission.USE_BIOMETRIC" />
<uses-permission android:name="android.permission.USE_FINGERPRINT" />
<uses-permission android:name="android.permission.INTERNET" />

<application
    android:allowBackup="false"
    android:enableOnBackInvokedCallback="true">
</application>
```

**iOS (ios/Runner/Info.plist):**
```xml
<key>NSFaceIDUsageDescription</key>
<string>Use Face ID to securely access your credit card information</string>
<key>ITSAppUsesNonExemptEncryption</key>
<true/>
```

---

## PHASE 1: Security Foundation (Weeks 1-3)

### Step 1.1: Setup Dependency Injection
**Time: 2 days**

Create `lib/injection.dart`:
```dart
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'injection.config.dart';

final sl = GetIt.instance;

@InjectableInit()
Future<void> configureDependencies() async => sl.init();
```

Update `lib/main.dart`:
```dart
import 'injection.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const MyApp());
}
```

### Step 1.2: Implement Database Service
**Time: 3 days**

Create `lib/data/database/database_service.dart`:
```dart
@singleton
class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'creditvault.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
      password: await _getDatabasePassword(),
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cards (
        id TEXT PRIMARY KEY,
        encrypted_data BLOB NOT NULL,
        salt BLOB NOT NULL,
        iv BLOB NOT NULL,
        auth_tag BLOB NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        encrypted_value BLOB,
        salt BLOB,
        iv BLOB,
        auth_tag BLOB,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  Future<String> _getDatabasePassword() async {
    // Generate or retrieve secure database password
    const storage = FlutterSecureStorage();
    String? password = await storage.read(key: 'db_password');

    if (password == null) {
      password = _generateSecurePassword();
      await storage.write(key: 'db_password', value: password);
    }

    return password;
  }

  String _generateSecurePassword() {
    final random = Random.secure();
    return base64Encode(List<int>.generate(32, (i) => random.nextInt(256)));
  }
}
```

### Step 1.3: Create Encryption Service
**Time: 4 days**

Create `lib/services/encryption_service.dart`:
```dart
@singleton
class EncryptionService {
  static const int _keyLength = 32; // 256 bits
  static const int _iterations = 100000; // PBKDF2 iterations

  Future<Uint8List> deriveMasterKey(String password, Uint8List salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: _iterations,
      bits: _keyLength * 8,
    );

    final secretKey = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );

    return Uint8List.fromList(await secretKey.extractBytes());
  }

  Future<EncryptedData> encryptData(String plaintext, Uint8List masterKey) async {
    final algorithm = AesGcm.with256bits();
    final secretKey = SecretKey(masterKey);
    final nonce = algorithm.newNonce();

    final secretBox = await algorithm.encrypt(
      utf8.encode(plaintext),
      secretKey: secretKey,
      nonce: nonce,
    );

    return EncryptedData(
      data: Uint8List.fromList(secretBox.cipherText),
      iv: Uint8List.fromList(nonce),
      authTag: Uint8List.fromList(secretBox.mac.bytes),
      salt: _generateSalt(),
    );
  }

  Future<String> decryptData(EncryptedData encryptedData, Uint8List masterKey) async {
    final algorithm = AesGcm.with256bits();
    final secretKey = SecretKey(masterKey);

    final secretBox = SecretBox(
      encryptedData.data,
      nonce: encryptedData.iv,
      mac: Mac(encryptedData.authTag),
    );

    final clearText = await algorithm.decrypt(secretBox, secretKey: secretKey);
    return utf8.decode(clearText);
  }

  Uint8List _generateSalt() {
    final random = Random.secure();
    return Uint8List.fromList(List<int>.generate(16, (i) => random.nextInt(256)));
  }
}

class EncryptedData {
  final Uint8List data;
  final Uint8List iv;
  final Uint8List authTag;
  final Uint8List salt;

  EncryptedData({
    required this.data,
    required this.iv,
    required this.authTag,
    required this.salt,
  });
}
```

### Step 1.4: Implement Authentication Service
**Time: 3 days**

Create `lib/services/auth_service.dart`:
```dart
@singleton
class AuthService {
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _masterKeyKey = 'master_key';
  static const String _pinHashKey = 'pin_hash';
  static const int _sessionTimeoutMinutes = 5;

  Timer? _sessionTimer;
  bool _isAuthenticated = false;

  bool get isAuthenticated => _isAuthenticated;

  Future<bool> isBiometricAvailable() async {
    return await _localAuth.isDeviceSupported() &&
           await _localAuth.canCheckBiometrics;
  }

  Future<bool> authenticateWithBiometric() async {
    try {
      final bool authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access your credit cards',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (authenticated) {
        await _startSession();
      }

      return authenticated;
    } catch (e) {
      return false;
    }
  }

  Future<bool> authenticateWithPin(String pin) async {
    final storedHash = await _secureStorage.read(key: _pinHashKey);
    if (storedHash == null) return false;

    final pinHash = sha256.convert(utf8.encode(pin)).toString();

    if (pinHash == storedHash) {
      await _startSession();
      return true;
    }

    return false;
  }

  Future<void> setupPin(String pin) async {
    final pinHash = sha256.convert(utf8.encode(pin)).toString();
    await _secureStorage.write(key: _pinHashKey, value: pinHash);

    // Generate master key from PIN
    final salt = _generateSalt();
    final masterKey = await _deriveMasterKeyFromPin(pin, salt);
    await _secureStorage.write(key: _masterKeyKey, value: base64Encode(masterKey));
  }

  Future<Uint8List> getMasterKey() async {
    if (!_isAuthenticated) {
      throw Exception('User not authenticated');
    }

    final masterKeyString = await _secureStorage.read(key: _masterKeyKey);
    if (masterKeyString == null) {
      throw Exception('Master key not found');
    }

    return base64Decode(masterKeyString);
  }

  Future<void> _startSession() async {
    _isAuthenticated = true;
    _resetSessionTimer();
  }

  void _resetSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer(
      Duration(minutes: _sessionTimeoutMinutes),
      _endSession,
    );
  }

  void _endSession() {
    _isAuthenticated = false;
    _sessionTimer?.cancel();
    // Navigate to auth screen
  }

  Future<Uint8List> _deriveMasterKeyFromPin(String pin, Uint8List salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 100000,
      bits: 256,
    );

    final secretKey = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );

    return Uint8List.fromList(await secretKey.extractBytes());
  }

  Uint8List _generateSalt() {
    final random = Random.secure();
    return Uint8List.fromList(List<int>.generate(16, (i) => random.nextInt(256)));
  }
}
```

### Step 1.5: Create Authentication Screens
**Time: 2 days**

Create `lib/screens/auth/auth_screen.dart`:
```dart
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final AuthService _authService = sl<AuthService>();
  final TextEditingController _pinController = TextEditingController();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                FontAwesomeIcons.creditCard,
                size: 80,
                color: Colors.blue,
              ),
              const SizedBox(height: 32),
              const Text(
                'CreditVault',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Secure access to your credit cards',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 48),

              // Biometric Authentication Button
              FutureBuilder<bool>(
                future: _authService.isBiometricAvailable(),
                builder: (context, snapshot) {
                  if (snapshot.data == true) {
                    return ElevatedButton.icon(
                      onPressed: _authenticateWithBiometric,
                      icon: const Icon(FontAwesomeIcons.fingerprint),
                      label: const Text('Use Biometric'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),

              const SizedBox(height: 16),

              // PIN Input
              TextField(
                controller: _pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Enter PIN',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 16),

              // PIN Authentication Button
              ElevatedButton(
                onPressed: _authenticateWithPin,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Unlock with PIN'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _authenticateWithBiometric() async {
    setState(() => _isLoading = true);

    final authenticated = await _authService.authenticateWithBiometric();

    setState(() => _isLoading = false);

    if (authenticated) {
      _navigateToHome();
    } else {
      _showError('Biometric authentication failed');
    }
  }

  Future<void> _authenticateWithPin() async {
    if (_pinController.text.isEmpty) return;

    setState(() => _isLoading = true);

    final authenticated = await _authService.authenticateWithPin(_pinController.text);

    setState(() => _isLoading = false);

    if (authenticated) {
      _navigateToHome();
    } else {
      _showError('Invalid PIN');
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
```

---

## PHASE 2: Data Layer Implementation (Weeks 4-5)

### Step 2.1: Migrate to Bloc State Management
**Time: 3 days**

Create `lib/bloc/cards/cards_bloc.dart`:
```dart
part 'cards_event.dart';
part 'cards_state.dart';

@injectable
class CardsBloc extends Bloc<CardsEvent, CardsState> {
  final CardRepository _cardRepository;

  CardsBloc(this._cardRepository) : super(CardsLoading()) {
    on<LoadCards>(_onLoadCards);
    on<AddCard>(_onAddCard);
    on<UpdateCard>(_onUpdateCard);
    on<DeleteCard>(_onDeleteCard);
  }

  Future<void> _onLoadCards(LoadCards event, Emitter<CardsState> emit) async {
    try {
      emit(CardsLoading());
      final cards = await _cardRepository.getAllCards();
      emit(CardsLoaded(cards));
    } catch (e) {
      emit(CardsError(e.toString()));
    }
  }

  Future<void> _onAddCard(AddCard event, Emitter<CardsState> emit) async {
    try {
      await _cardRepository.addCard(event.card);
      add(LoadCards()); // Reload cards
    } catch (e) {
      emit(CardsError(e.toString()));
    }
  }

  // Implement other event handlers...
}
```

### Step 2.2: Implement Repository Pattern
**Time: 4 days**

Create `lib/domain/repositories/card_repository.dart`:
```dart
abstract class CardRepository {
  Future<List<CreditCard>> getAllCards();
  Future<void> addCard(CreditCard card);
  Future<void> updateCard(CreditCard card);
  Future<void> deleteCard(String cardId);
  Future<void> deleteAllCards();
}
```

Create `lib/data/repositories/card_repository_impl.dart`:
```dart
@Singleton(as: CardRepository)
class CardRepositoryImpl implements CardRepository {
  final DatabaseService _database;
  final EncryptionService _encryption;
  final AuthService _auth;

  CardRepositoryImpl(this._database, this._encryption, this._auth);

  @override
  Future<List<CreditCard>> getAllCards() async {
    final db = await _database.database;
    final masterKey = await _auth.getMasterKey();

    final List<Map<String, dynamic>> maps = await db.query('cards');

    final List<CreditCard> cards = [];
    for (final map in maps) {
      final encryptedData = EncryptedData(
        data: map['encrypted_data'],
        iv: map['iv'],
        authTag: map['auth_tag'],
        salt: map['salt'],
      );

      final decryptedJson = await _encryption.decryptData(encryptedData, masterKey);
      final cardData = json.decode(decryptedJson);
      cards.add(CreditCard.fromJson(cardData));
    }

    return cards;
  }

  @override
  Future<void> addCard(CreditCard card) async {
    final db = await _database.database;
    final masterKey = await _auth.getMasterKey();

    final cardJson = json.encode(card.toJson());
    final encryptedData = await _encryption.encryptData(cardJson, masterKey);

    await db.insert('cards', {
      'id': card.id,
      'encrypted_data': encryptedData.data,
      'salt': encryptedData.salt,
      'iv': encryptedData.iv,
      'auth_tag': encryptedData.authTag,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Implement other methods...
}
```

### Step 2.3: Update CreditCard Model
**Time: 1 day**

Update `lib/models/credit_card.dart`:
```dart
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'credit_card.g.dart';

@JsonSerializable()
class CreditCard extends Equatable {
  final String id;
  final String cardNumber;
  final String expiryDate;
  final String cvv;
  final String cardHolderName;
  final String cardType;
  final String? nickname;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CreditCard({
    required this.id,
    required this.cardNumber,
    required this.expiryDate,
    required this.cvv,
    required this.cardHolderName,
    required this.cardType,
    this.nickname,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CreditCard.fromJson(Map<String, dynamic> json) => _$CreditCardFromJson(json);
  Map<String, dynamic> toJson() => _$CreditCardToJson(this);

  CreditCard copyWith({
    String? id,
    String? cardNumber,
    String? expiryDate,
    String? cvv,
    String? cardHolderName,
    String? cardType,
    String? nickname,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CreditCard(
      id: id ?? this.id,
      cardNumber: cardNumber ?? this.cardNumber,
      expiryDate: expiryDate ?? this.expiryDate,
      cvv: cvv ?? this.cvv,
      cardHolderName: cardHolderName ?? this.cardHolderName,
      cardType: cardType ?? this.cardType,
      nickname: nickname ?? this.nickname,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        cardNumber,
        expiryDate,
        cvv,
        cardHolderName,
        cardType,
        nickname,
        createdAt,
        updatedAt,
      ];
}
```

---

## PHASE 3: Cloud Backup Integration (Weeks 6-7)

### Step 3.1: Google Drive Integration
**Time: 4 days**

Create `lib/services/cloud_backup_service.dart`:
```dart
@singleton
class CloudBackupService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: [
    'https://www.googleapis.com/auth/drive.file'
  ]);

  final EncryptionService _encryption;
  final DatabaseService _database;
  final AuthService _auth;

  CloudBackupService(this._encryption, this._database, this._auth);

  Future<bool> isSignedIn() async {
    return await _googleSignIn.isSignedIn();
  }

  Future<void> signIn() async {
    await _googleSignIn.signIn();
  }

  Future<void> createBackup() async {
    if (!await isSignedIn()) {
      throw Exception('Not signed in to Google Drive');
    }

    // Get all encrypted data from database
    final cardsData = await _getAllEncryptedCards();
    final settingsData = await _getAllEncryptedSettings();

    // Create backup package
    final backupData = {
      'version': '1.0',
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'cards': cardsData,
      'settings': settingsData,
    };

    // Encrypt entire backup with user's master key
    final masterKey = await _auth.getMasterKey();
    final backupJson = json.encode(backupData);
    final encryptedBackup = await _encryption.encryptData(backupJson, masterKey);

    // Upload to Google Drive
    await _uploadToDrive(encryptedBackup);
  }

  Future<void> restoreFromBackup() async {
    if (!await isSignedIn()) {
      throw Exception('Not signed in to Google Drive');
    }

    // Download from Google Drive
    final encryptedBackup = await _downloadFromDrive();

    // Decrypt backup
    final masterKey = await _auth.getMasterKey();
    final backupJson = await _encryption.decryptData(encryptedBackup, masterKey);
    final backupData = json.decode(backupJson);

    // Restore to database
    await _restoreToDatabase(backupData);
  }

  Future<void> _uploadToDrive(EncryptedData encryptedBackup) async {
    final account = await _googleSignIn.signIn();
    final authHeaders = await account!.authHeaders;
    final authenticateClient = GoogleAuthClient(authHeaders);
    final driveApi = DriveApi(authenticateClient);

    final backupFile = File(
      name: 'creditvault_backup_${DateTime.now().millisecondsSinceEpoch}.cvb',
      parents: ['appDataFolder'],
    );

    final backupData = [
      ...encryptedBackup.salt,
      ...encryptedBackup.iv,
      ...encryptedBackup.authTag,
      ...encryptedBackup.data,
    ];

    await driveApi.files.create(
      backupFile,
      uploadMedia: Media(Stream.value(backupData), backupData.length),
    );
  }

  // Implement other methods...
}
```

### Step 3.2: Backup Settings Screen
**Time: 2 days**

Create backup settings UI in your existing settings screen:
```dart
class BackupSection extends StatelessWidget {
  final CloudBackupService _backupService = sl<CloudBackupService>();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: const Icon(FontAwesomeIcons.cloudArrowUp),
          title: const Text('Create Backup'),
          subtitle: const Text('Upload encrypted backup to cloud'),
          onTap: () => _createBackup(context),
        ),
        ListTile(
          leading: const Icon(FontAwesomeIcons.cloudArrowDown),
          title: const Text('Restore Backup'),
          subtitle: const Text('Download and restore from cloud'),
          onTap: () => _restoreBackup(context),
        ),
        FutureBuilder<bool>(
          future: _backupService.isSignedIn(),
          builder: (context, snapshot) {
            if (snapshot.data == true) {
              return ListTile(
                leading: const Icon(FontAwesomeIcons.google),
                title: const Text('Google Drive: Connected'),
                trailing: const Icon(Icons.check_circle, color: Colors.green),
              );
            } else {
              return ListTile(
                leading: const Icon(FontAwesomeIcons.google),
                title: const Text('Connect Google Drive'),
                onTap: () => _signInToGoogle(context),
              );
            }
          },
        ),
      ],
    );
  }

  // Implement backup methods...
}
```

---

## PHASE 4: Security Hardening (Weeks 8-9)

### Step 4.1: Root/Jailbreak Detection
**Time: 2 days**

Create `lib/services/security_service.dart`:
```dart
@singleton
class SecurityService {
  Future<bool> isDeviceSecure() async {
    final deviceInfo = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      return await _checkAndroidSecurity(androidInfo);
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return await _checkIOSSecurity(iosInfo);
    }

    return false;
  }

  Future<bool> _checkAndroidSecurity(AndroidDeviceInfo androidInfo) async {
    // Check for root indicators
    final rootFiles = [
      '/system/app/Superuser.apk',
      '/sbin/su',
      '/system/bin/su',
      '/system/xbin/su',
      '/data/local/xbin/su',
      '/data/local/bin/su',
      '/system/sd/xbin/su',
      '/system/bin/failsafe/su',
      '/data/local/su',
    ];

    for (final file in rootFiles) {
      if (await File(file).exists()) {
        return false; // Device is rooted
      }
    }

    return true;
  }

  Future<bool> _checkIOSSecurity(IosDeviceInfo iosInfo) async {
    // Check for jailbreak indicators
    final jailbreakFiles = [
      '/Applications/Cydia.app',
      '/Library/MobileSubstrate/MobileSubstrate.dylib',
      '/bin/bash',
      '/usr/sbin/sshd',
      '/etc/apt',
    ];

    for (final file in jailbreakFiles) {
      if (await File(file).exists()) {
        return false; // Device is jailbroken
      }
    }

    return true;
  }
}
```

### Step 4.2: Anti-Tampering Measures
**Time: 3 days**

Add to SecurityService:
```dart
Future<bool> verifyAppIntegrity() async {
  final packageInfo = await PackageInfo.fromPlatform();

  // Store expected signature hash during build
  const expectedSignature = 'YOUR_APP_SIGNATURE_HASH';

  if (Platform.isAndroid) {
    return await _verifyAndroidSignature(expectedSignature);
  } else if (Platform.isIOS) {
    return await _verifyIOSSignature(expectedSignature);
  }

  return false;
}

Future<void> enableMemoryProtection() async {
  // Clear sensitive data from memory when app goes to background
  SystemChannels.lifecycle.setMessageHandler((msg) async {
    if (msg == AppLifecycleState.paused.toString()) {
      await _clearSensitiveMemory();
    }
    return null;
  });
}

Future<void> _clearSensitiveMemory() async {
  // Clear any cached sensitive data
  // This is platform-specific implementation
}
```

---

## PHASE 5: User Experience Enhancements (Weeks 10-11)

### Step 5.1: Onboarding Flow
**Time: 2 days**

Create `lib/screens/onboarding/onboarding_screen.dart`:
```dart
class OnboardingScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        children: [
          OnboardingPage(
            title: 'Secure Storage',
            subtitle: 'Your credit cards are encrypted and stored locally',
            icon: FontAwesomeIcons.shield,
          ),
          OnboardingPage(
            title: 'Biometric Security',
            subtitle: 'Use fingerprint or Face ID for quick access',
            icon: FontAwesomeIcons.fingerprint,
          ),
          OnboardingPage(
            title: 'Cloud Backup',
            subtitle: 'Optional encrypted backup to Google Drive',
            icon: FontAwesomeIcons.cloud,
          ),
          SetupPinScreen(), // Final setup screen
        ],
      ),
    );
  }
}
```

### Step 5.2: Search and Filter Functionality
**Time: 3 days**

Add search to your home screen:
```dart
class SearchableCardList extends StatefulWidget {
  @override
  State<SearchableCardList> createState() => _SearchableCardListState();
}

class _SearchableCardListState extends State<SearchableCardList> {
  final TextEditingController _searchController = TextEditingController();
  List<CreditCard> _filteredCards = [];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Search cards...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: _filterCards,
          ),
        ),
        Expanded(
          child: BlocBuilder<CardsBloc, CardsState>(
            builder: (context, state) {
              if (state is CardsLoaded) {
                final cardsToShow = _searchController.text.isEmpty
                    ? state.cards
                    : _filteredCards;

                return ListView.builder(
                  itemCount: cardsToShow.length,
                  itemBuilder: (context, index) {
                    return CreditCardWidget(card: cardsToShow[index]);
                  },
                );
              }
              return const CircularProgressIndicator();
            },
          ),
        ),
      ],
    );
  }

  void _filterCards(String query) {
    final bloc = context.read<CardsBloc>();
    final state = bloc.state;

    if (state is CardsLoaded) {
      setState(() {
        _filteredCards = state.cards
            .where((card) =>
                card.nickname?.toLowerCase().contains(query.toLowerCase()) == true ||
                card.cardHolderName.toLowerCase().contains(query.toLowerCase()) ||
                card.cardType.toLowerCase().contains(query.toLowerCase()))
            .toList();
      });
    }
  }
}
```

---

## PHASE 6: Testing & Deployment (Weeks 12-13)

### Step 6.1: Comprehensive Testing
**Time: 4 days**

Create `test/services/encryption_service_test.dart`:
```dart
group('EncryptionService', () {
  late EncryptionService encryptionService;

  setUp(() {
    encryptionService = EncryptionService();
  });

  test('should encrypt and decrypt data correctly', () async {
    const originalData = 'sensitive credit card data';
    final masterKey = Uint8List.fromList(List.generate(32, (i) => i));

    final encrypted = await encryptionService.encryptData(originalData, masterKey);
    final decrypted = await encryptionService.decryptData(encrypted, masterKey);

    expect(decrypted, equals(originalData));
  });

  test('should use different IV for each encryption', () async {
    const data = 'same data';
    final masterKey = Uint8List.fromList(List.generate(32, (i) => i));

    final encrypted1 = await encryptionService.encryptData(data, masterKey);
    final encrypted2 = await encryptionService.encryptData(data, masterKey);

    expect(encrypted1.iv, isNot(equals(encrypted2.iv)));
  });

  test('should fail decryption with wrong key', () async {
    const originalData = 'sensitive data';
    final correctKey = Uint8List.fromList(List.generate(32, (i) => i));
    final wrongKey = Uint8List.fromList(List.generate(32, (i) => i + 1));

    final encrypted = await encryptionService.encryptData(originalData, correctKey);

    expect(
      () => encryptionService.decryptData(encrypted, wrongKey),
      throwsException,
    );
  });
});
```

### Step 6.2: Integration Testing
**Time: 2 days**

Create `integration_test/app_test.dart`:
```dart
void main() {
  group('CreditVault Integration Tests', () {
    testWidgets('complete user flow', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Test onboarding
      expect(find.text('Secure Storage'), findsOneWidget);

      // Setup PIN
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Enter PIN
      await tester.enterText(find.byType(TextField), '1234');
      await tester.tap(find.text('Set PIN'));
      await tester.pumpAndSettle();

      // Add card
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(Key('cardNumber')), '4111111111111111');
      await tester.enterText(find.byKey(Key('holderName')), 'John Doe');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Verify card is added
      expect(find.text('John Doe'), findsOneWidget);
    });
  });
}
```

### Step 6.3: Performance Testing
**Time: 1 day**

Create performance benchmarks:
```dart
void main() {
  group('Performance Tests', () {
    test('encryption performance', () async {
      final service = EncryptionService();
      final masterKey = Uint8List.fromList(List.generate(32, (i) => i));
      const largeData = 'large credit card data' * 1000;

      final stopwatch = Stopwatch()..start();
      await service.encryptData(largeData, masterKey);
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(100));
    });

    test('database operation performance', () async {
      final db = await DatabaseService().database;
      final cards = List.generate(100, (i) => generateMockCard());

      final stopwatch = Stopwatch()..start();
      for (final card in cards) {
        await db.insert('cards', card.toMap());
      }
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(1000));
    });
  });
}
```

---

## Critical Security Checklist

Before deploying to production, ensure all items are completed:

### Authentication & Authorization
- [ ] Biometric authentication implemented and tested
- [ ] PIN/password fallback system working
- [ ] Session management with timeout functionality
- [ ] Master key derivation using PBKDF2 with proper iterations
- [ ] Secure storage of authentication credentials

### Data Protection
- [ ] All sensitive data encrypted with AES-256-GCM
- [ ] Unique initialization vectors for each encryption
- [ ] Proper salt generation and storage
- [ ] Authentication tags for data integrity
- [ ] SQLCipher database with strong password

### Platform Security
- [ ] Root/jailbreak detection implemented
- [ ] App signature verification
- [ ] Memory protection measures
- [ ] Secure app lifecycle handling
- [ ] Platform-specific security configurations

### Cloud Backup Security
- [ ] End-to-end encryption for cloud backups
- [ ] User consent for cloud operations
- [ ] Backup integrity verification
- [ ] Secure key management for cloud encryption

### Code Security
- [ ] No hardcoded secrets or keys
- [ ] Proper error handling without information disclosure
- [ ] Input validation and sanitization
- [ ] Secure coding practices followed
- [ ] Dependencies updated and vulnerability-free

### Testing & Validation
- [ ] Unit tests for all security-critical components
- [ ] Integration tests for authentication flows
- [ ] Performance testing for encryption operations
- [ ] Penetration testing completed
- [ ] Code review by security expert

### Deployment Preparation
- [ ] App store compliance requirements met
- [ ] Privacy policy created and integrated
- [ ] Security documentation completed
- [ ] Incident response plan established
- [ ] Monitoring and analytics configured

---

## Quick Questions to Address:

1. **PIN Requirements**: Do you want to enforce specific PIN complexity (length, no patterns)?

2. **Card Limits**: Should there be a maximum number of cards a user can store?

3. **Export Feature**: Do you need the ability to export card data (encrypted) for migration?

4. **Auto-backup**: Should backups happen automatically or only manually?

5. **Multiple Authentication**: Do you want support for multiple PINs or just one master PIN?

6. **Card Categories**: Should users be able to categorize cards (personal, business, etc.)?

This roadmap provides a comprehensive path to transform your Flutter app into a production-ready, secure credit card storage application. Each phase builds upon the previous one, ensuring security is integrated from the ground up rather than added as an afterthought.