import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';

/// RSA encryption of card data with the store public key.
///
/// Dart port of `encryption/RSA.kt`: RSA/ECB/PKCS1Padding with an
/// X.509 (SubjectPublicKeyInfo) public key encoded as Base64.
/// The result is Base64 without line breaks.
class CardDataEncryptor {
  CardDataEncryptor(String publicKeyBase64)
      : _publicKey = _parsePublicKey(publicKeyBase64);

  final RSAPublicKey _publicKey;

  /// Encrypts [data] and returns Base64 (no line breaks).
  String encrypt(String data) {
    final cipher = PKCS1Encoding(RSAEngine())
      ..init(true, PublicKeyParameter<RSAPublicKey>(_publicKey));
    final input = Uint8List.fromList(utf8.encode(data));
    final output = _processBlocks(cipher, input);
    return base64.encode(output);
  }

  Uint8List _processBlocks(AsymmetricBlockCipher cipher, Uint8List input) {
    final blockSize = cipher.inputBlockSize;
    final builder = BytesBuilder();
    for (var offset = 0; offset < input.length; offset += blockSize) {
      final end =
          offset + blockSize > input.length ? input.length : offset + blockSize;
      builder.add(cipher.process(Uint8List.sublistView(input, offset, end)));
    }
    return builder.toBytes();
  }

  static RSAPublicKey _parsePublicKey(String publicKeyBase64) {
    final keyBytes = base64.decode(
      publicKeyBase64.replaceAll(RegExp(r'\s'), ''),
    );
    final publicKey = ASN1Parser(keyBytes).nextObject();
    if (publicKey is ASN1Sequence && publicKey.elements!.length == 2) {
      // SubjectPublicKeyInfo: AlgorithmIdentifier + BIT STRING key
      final bitString = publicKey.elements![1];
      if (bitString is ASN1BitString) {
        final keySequence = ASN1Parser(
          Uint8List.fromList(bitString.stringValues!),
        ).nextObject() as ASN1Sequence;
        final modulus = (keySequence.elements![0] as ASN1Integer).integer!;
        final exponent = (keySequence.elements![1] as ASN1Integer).integer!;
        return RSAPublicKey(modulus, exponent);
      }
    }
    throw const FormatException('Invalid RSA public key');
  }
}
