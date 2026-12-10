import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';

void main() {
  late RSAPublicKey publicKey;
  late RSAPrivateKey privateKey;
  late String publicKeyBase64;

  setUpAll(() {
    final random = Random.secure();
    final seed = Uint8List.fromList(
        List.generate(32, (_) => random.nextInt(256)));
    final secureRandom = FortunaRandom()..seed(KeyParameter(seed));
    final generator = RSAKeyGenerator()
      ..init(ParametersWithRandom(
        RSAKeyGeneratorParameters(BigInt.from(65537), 1024, 64),
        secureRandom,
      ));
    final pair = generator.generateKeyPair();
    publicKey = pair.publicKey;
    privateKey = pair.privateKey;

    // Encode as X509 SubjectPublicKeyInfo, like Java's getEncoded().
    final keySequence = ASN1Sequence(elements: [
      ASN1Integer(publicKey.modulus!),
      ASN1Integer(publicKey.exponent!),
    ]);
    final algorithm = ASN1Sequence(elements: [
      ASN1ObjectIdentifier.fromName('rsaEncryption'),
      ASN1Null(),
    ]);
    final spki = ASN1Sequence(elements: [
      algorithm,
      ASN1BitString(stringValues: keySequence.encode()),
    ]);
    publicKeyBase64 = base64.encode(spki.encode());
  });

  String decrypt(String encryptedBase64) {
    final cipher = PKCS1Encoding(RSAEngine())
      ..init(false, PrivateKeyParameter<RSAPrivateKey>(privateKey));
    final decoded = base64.decode(encryptedBase64);
    return utf8.decode(cipher.process(decoded));
  }

  test('encrypts card number round-trip', () {
    final encryptor = CardDataEncryptor(publicKeyBase64);
    final encrypted = encryptor.encrypt('4200000000000000');
    expect(encrypted.contains('\n'), isFalse);
    expect(decrypt(encrypted), '4200000000000000');
  });

  test('encrypts holder with non-ASCII characters', () {
    final encryptor = CardDataEncryptor(publicKeyBase64);
    expect(decrypt(encryptor.encrypt('ИВАН ИВАНОВ')), 'ИВАН ИВАНОВ');
  });

  test('accepts key with whitespace/line breaks', () {
    final withBreaks = StringBuffer();
    for (var i = 0; i < publicKeyBase64.length; i += 64) {
      withBreaks.writeln(publicKeyBase64.substring(
          i, i + 64 > publicKeyBase64.length ? publicKeyBase64.length : i + 64));
    }
    final encryptor = CardDataEncryptor(withBreaks.toString());
    expect(decrypt(encryptor.encrypt('123')), '123');
  });

  test('rejects invalid key', () {
    expect(() => CardDataEncryptor('not-a-key'), throwsA(anything));
  });
}
