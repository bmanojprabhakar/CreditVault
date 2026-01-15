import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:injectable/injectable.dart';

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