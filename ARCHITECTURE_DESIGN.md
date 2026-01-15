# CreditVault - Production Architecture Design Document

## Table of Contents
1. [Executive Summary](#executive-summary)
2. [Security Architecture](#security-architecture)
3. [Application Architecture](#application-architecture)
4. [Data Layer Design](#data-layer-design)
5. [Authentication & Authorization](#authentication--authorization)
6. [Cloud Backup Strategy](#cloud-backup-strategy)
7. [Implementation Roadmap](#implementation-roadmap)
8. [Security Compliance](#security-compliance)
9. [Testing Strategy](#testing-strategy)
10. [Deployment & Monitoring](#deployment--monitoring)

## Executive Summary

CreditVault is a Flutter-based mobile application designed to securely store credit card information locally on user devices. The application prioritizes security through local-only storage, optional cloud backup, and comprehensive encryption strategies to prevent vulnerabilities and attacks.

### Key Security Principles
- **Privacy by Design**: All data stored locally by default
- **Zero Trust Architecture**: Assume all components can be compromised
- **Defense in Depth**: Multiple layers of security controls
- **Minimal Attack Surface**: Limited external dependencies and network exposure

## Security Architecture

### 1. Multi-Layer Security Model

```
┌─────────────────────────────────────────────────────────┐
│                   User Interface Layer                   │
├─────────────────────────────────────────────────────────┤
│                 Authentication Layer                     │
│  [Biometric Auth] [PIN/Password] [Session Management]    │
├─────────────────────────────────────────────────────────┤
│                   Application Layer                      │
│     [State Management] [Business Logic] [Validation]     │
├─────────────────────────────────────────────────────────┤
│                   Encryption Layer                       │
│        [AES-256-GCM] [Key Derivation] [Salt Storage]     │
├─────────────────────────────────────────────────────────┤
│                    Storage Layer                         │
│    [SQLCipher DB] [Secure Storage] [Platform Keystore]   │
├─────────────────────────────────────────────────────────┤
│                   Platform Security                      │
│   [iOS Keychain] [Android Keystore] [Hardware Security]  │
└─────────────────────────────────────────────────────────┘
```

### 2. Data Classification & Protection

| Data Type | Classification | Encryption | Storage Location |
|-----------|---------------|------------|------------------|
| Card Numbers | Highly Sensitive | AES-256-GCM | SQLCipher DB |
| CVV/CVC | Highly Sensitive | AES-256-GCM | SQLCipher DB |
| Expiry Dates | Sensitive | AES-256-GCM | SQLCipher DB |
| Card Names | Sensitive | AES-256-GCM | SQLCipher DB |
| User Preferences | Internal | AES-256-GCM | Secure Storage |
| App Settings | Internal | Platform Default | Standard Storage |

### 3. Threat Model & Mitigations

| Threat | Risk Level | Mitigation Strategy |
|--------|------------|-------------------|
| Device Theft | High | Biometric auth + app encryption |
| Malware/Spyware | High | Anti-tampering + secure storage |
| Physical Access | Medium | Auto-lock + session timeouts |
| Memory Dumps | Medium | Memory protection + obfuscation |
| Backup Compromise | Low | End-to-end encryption for cloud |
| Network Interception | N/A | Local-only architecture |

## Application Architecture

### 1. Clean Architecture Implementation

```
┌─────────────────────────────────────────────────────────┐
│                    Presentation Layer                    │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐│
│  │   Screens   │ │   Widgets   │ │   State Management  ││
│  │             │ │             │ │     (Bloc/Cubit)   ││
│  └─────────────┘ └─────────────┘ └─────────────────────┘│
├─────────────────────────────────────────────────────────┤
│                    Domain Layer                         │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐│
│  │  Entities   │ │ Use Cases   │ │   Repository        ││
│  │             │ │             │ │   Interfaces        ││
│  └─────────────┘ └─────────────┘ └─────────────────────┘│
├─────────────────────────────────────────────────────────┤
│                     Data Layer                          │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐│
│  │Repository   │ │ Data        │ │   Local Storage     ││
│  │Implementation│ │ Sources     │ │   Cloud Backup      ││
│  └─────────────┘ └─────────────┘ └─────────────────────┘│
├─────────────────────────────────────────────────────────┤
│                    Infrastructure                       │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐│
│  │ Encryption  │ │Authentication│ │   Platform Services ││
│  │  Services   │ │   Services   │ │   (iOS/Android)     ││
│  └─────────────┘ └─────────────┘ └─────────────────────┘│
└─────────────────────────────────────────────────────────┘
```

### 2. Dependency Injection Structure

```dart
// Core dependencies
sl.registerLazySingleton<Database>(() => DatabaseService());
sl.registerLazySingleton<Encryption>(() => EncryptionService());
sl.registerLazySingleton<Authentication>(() => AuthService());

// Repositories
sl.registerLazySingleton<CardRepository>(() => CardRepositoryImpl());
sl.registerLazySingleton<SettingsRepository>(() => SettingsRepositoryImpl());

// Use Cases
sl.registerLazySingleton<AddCard>(() => AddCard(sl()));
sl.registerLazySingleton<GetCards>(() => GetCards(sl()));
sl.registerLazySingleton<DeleteCard>(() => DeleteCard(sl()));
```

## Data Layer Design

### 1. Database Schema

```sql
-- Encrypted SQLCipher Database
CREATE TABLE cards (
    id TEXT PRIMARY KEY,
    encrypted_data BLOB NOT NULL,     -- AES-256-GCM encrypted card data
    salt BLOB NOT NULL,               -- Unique salt for this record
    iv BLOB NOT NULL,                 -- Initialization vector
    auth_tag BLOB NOT NULL,           -- Authentication tag for integrity
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL
);

CREATE TABLE settings (
    key TEXT PRIMARY KEY,
    encrypted_value BLOB,
    salt BLOB,
    iv BLOB,
    auth_tag BLOB,
    created_at INTEGER NOT NULL
);

CREATE TABLE backup_metadata (
    id TEXT PRIMARY KEY,
    last_backup_time INTEGER,
    backup_hash TEXT,
    encrypted_metadata BLOB
);
```

### 2. Encryption Strategy

```dart
class EncryptionService {
  // Master key derivation using PBKDF2
  Future<Uint8List> deriveMasterKey(String password, Uint8List salt) async {
    return Pbkdf2().deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
      keyLength: 32, // 256 bits
      iterations: 100000, // OWASP recommended minimum
    );
  }

  // AES-256-GCM encryption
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
      data: secretBox.cipherText,
      iv: nonce,
      authTag: secretBox.mac.bytes,
    );
  }
}
```

### 3. Data Access Pattern

```dart
abstract class CardRepository {
  Future<List<CreditCard>> getAllCards();
  Future<void> addCard(CreditCard card);
  Future<void> updateCard(CreditCard card);
  Future<void> deleteCard(String cardId);
  Future<void> deleteAllCards();
}

class CardRepositoryImpl implements CardRepository {
  final DatabaseService _database;
  final EncryptionService _encryption;
  final AuthService _auth;

  @override
  Future<void> addCard(CreditCard card) async {
    final masterKey = await _auth.getMasterKey();
    final encryptedData = await _encryption.encryptCard(card, masterKey);
    await _database.insertEncryptedCard(encryptedData);
  }
}
```

## Authentication & Authorization

### 1. Authentication Flow

```
User Launch App → Check Biometric/PIN → Derive Master Key → Unlock Storage
       ↓                    ↓                    ↓              ↓
   First Time?          Available?           Success?      Access Granted
       ↓                    ↓                    ↓              ↓
   Setup PIN/Bio     Fallback to PIN    Retry/Lock App    Normal Operation
```

### 2. Session Management

```dart
class AuthService {
  static const int SESSION_TIMEOUT = 300; // 5 minutes
  Timer? _sessionTimer;

  Future<bool> authenticate() async {
    // Try biometric first
    if (await _biometrics.isAvailable()) {
      return await _biometrics.authenticate();
    }

    // Fallback to PIN
    return await _pinAuth.authenticate();
  }

  void startSession() {
    _resetSessionTimer();
  }

  void _resetSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer(Duration(seconds: SESSION_TIMEOUT), _lockApp);
  }

  void _lockApp() {
    _isAuthenticated = false;
    // Navigate to auth screen
  }
}
```

### 3. Biometric Integration

```dart
class BiometricAuthService {
  Future<bool> isSupported() async {
    return await LocalAuthentication().isDeviceSupported();
  }

  Future<bool> authenticate() async {
    return await LocalAuthentication().authenticate(
      localizedReason: 'Authenticate to access your credit cards',
      options: AuthenticationOptions(
        biometricOnly: true,
        stickyAuth: true,
      ),
    );
  }
}
```

## Cloud Backup Strategy

### 1. End-to-End Encryption for Cloud

```
Local Data → Encrypt with User Key → Upload to Cloud
     ↓              ↓                       ↓
User's Device   AES-256-GCM           Google Drive/iCloud
     ↓              ↓                       ↓
Decryption     User Key Required     Encrypted Backup File
```

### 2. Backup Implementation

```dart
class CloudBackupService {
  Future<void> createBackup() async {
    // Get all encrypted data
    final cardsData = await _database.getAllEncryptedCards();
    final settingsData = await _database.getAllEncryptedSettings();

    // Create backup package
    final backupData = BackupPackage(
      version: '1.0',
      timestamp: DateTime.now().millisecondsSinceEpoch,
      cards: cardsData,
      settings: settingsData,
    );

    // Encrypt backup with user's master key
    final userKey = await _auth.getMasterKey();
    final encryptedBackup = await _encryption.encryptBackup(backupData, userKey);

    // Upload to cloud
    await _cloudStorage.uploadBackup(encryptedBackup);
  }

  Future<void> restoreBackup() async {
    // Download from cloud
    final encryptedBackup = await _cloudStorage.downloadBackup();

    // Decrypt with user's master key
    final userKey = await _auth.getMasterKey();
    final backupData = await _encryption.decryptBackup(encryptedBackup, userKey);

    // Restore to local database
    await _database.restoreFromBackup(backupData);
  }
}
```

## Implementation Roadmap

### Phase 1: Security Foundation (Weeks 1-3)
- [ ] Implement SQLCipher database integration
- [ ] Create encryption service with AES-256-GCM
- [ ] Add biometric authentication
- [ ] Implement PIN/password fallback
- [ ] Setup secure storage for keys
- [ ] Add session management and auto-lock

### Phase 2: Data Layer (Weeks 4-5)
- [ ] Create repository pattern implementation
- [ ] Migrate from Provider to Bloc for state management
- [ ] Implement encrypted data persistence
- [ ] Add data validation and sanitization
- [ ] Create database migration system
- [ ] Implement backup/restore functionality

### Phase 3: Cloud Integration (Weeks 6-7)
- [ ] Implement Google Drive backup integration
- [ ] Add iCloud backup for iOS
- [ ] Create backup encryption layer
- [ ] Add backup scheduling and versioning
- [ ] Implement restore with conflict resolution
- [ ] Add backup integrity verification

### Phase 4: Security Hardening (Weeks 8-9)
- [ ] Add root/jailbreak detection
- [ ] Implement anti-tampering measures
- [ ] Add memory protection
- [ ] Implement secure app lifecycle
- [ ] Add security logging and monitoring
- [ ] Create threat detection systems

### Phase 5: User Experience (Weeks 10-11)
- [ ] Add onboarding flow
- [ ] Implement search and filtering
- [ ] Add card categorization
- [ ] Create export functionality
- [ ] Add accessibility improvements
- [ ] Implement dark/light themes

### Phase 6: Testing & Deployment (Weeks 12-13)
- [ ] Comprehensive unit testing
- [ ] Integration testing
- [ ] Security penetration testing
- [ ] Performance optimization
- [ ] App store compliance
- [ ] CI/CD pipeline setup

## Security Compliance

### Required Dependencies

```yaml
dependencies:
  # Database
  sqflite_sqlcipher: ^2.3.3

  # Encryption
  cryptography: ^2.7.0
  crypto: ^3.0.3

  # Authentication
  local_auth: ^2.1.8

  # Secure Storage
  flutter_secure_storage: ^9.2.2

  # Cloud Storage
  googleapis: ^11.4.0
  google_sign_in: ^6.1.6

  # Security
  device_info_plus: ^10.1.0
  package_info_plus: ^8.0.0

  # State Management
  flutter_bloc: ^8.1.3

  # Dependency Injection
  get_it: ^7.6.4
  injectable: ^2.3.2
```

### Security Configurations

#### Android Security (android/app/src/main/AndroidManifest.xml)
```xml
<application
    android:allowBackup="false"
    android:enableOnBackInvokedCallback="true">

    <!-- Prevent screenshots in app switcher -->
    <meta-data android:name="FLAG_SECURE" android:value="true" />

    <!-- Network security config -->
    <meta-data android:name="android.security.NETWORK_SECURITY_CONFIG"
               android:resource="@xml/network_security_config" />
</application>
```

#### iOS Security (ios/Runner/Info.plist)
```xml
<key>NSFaceIDUsageDescription</key>
<string>Use Face ID to secure your credit card information</string>
<key>ITSAppUsesNonExemptEncryption</key>
<true/>
```

### Compliance Checklist

- [ ] **Data Protection**: All sensitive data encrypted at rest
- [ ] **Authentication**: Multi-factor authentication implemented
- [ ] **Access Control**: Principle of least privilege applied
- [ ] **Audit Logging**: Security events logged and monitored
- [ ] **Key Management**: Secure key generation and storage
- [ ] **Incident Response**: Security incident handling procedures
- [ ] **Privacy**: Data minimization and user consent
- [ ] **Secure Development**: Security code review and testing

## Testing Strategy

### Security Testing
```dart
group('Encryption Tests', () {
  test('should encrypt and decrypt card data correctly', () async {
    final service = EncryptionService();
    final original = 'sensitive card data';
    final encrypted = await service.encrypt(original);
    final decrypted = await service.decrypt(encrypted);
    expect(decrypted, equals(original));
  });

  test('should use unique IV for each encryption', () async {
    final service = EncryptionService();
    final data = 'same data';
    final encrypted1 = await service.encrypt(data);
    final encrypted2 = await service.encrypt(data);
    expect(encrypted1.iv, isNot(equals(encrypted2.iv)));
  });
});
```

### Performance Testing
- Database operation benchmarks
- Encryption/decryption performance metrics
- Memory usage monitoring
- Battery usage optimization

## Deployment & Monitoring

### App Store Requirements
- **iOS**: App Store Review Guidelines compliance
- **Android**: Google Play security requirements
- Privacy policy and data handling documentation
- Security vulnerability disclosure process

### Monitoring & Analytics
- Crash reporting (Firebase Crashlytics)
- Performance monitoring
- Security event logging
- User experience analytics (privacy-compliant)

---

This architecture design provides a comprehensive foundation for building a production-ready, secure credit card storage application that prioritizes user privacy and data protection while maintaining excellent user experience.