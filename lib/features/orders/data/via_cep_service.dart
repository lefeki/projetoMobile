import 'dart:convert';

import 'package:http/http.dart' as http;

import 'delivery_address.dart';

class ViaCepService {
  ViaCepService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<DeliveryAddress> lookupCep(String cep) async {
    final normalizedCep = cep.replaceAll(RegExp(r'\D'), '');
    if (normalizedCep.length != 8) {
      throw ViaCepException('Informe um CEP com 8 digitos.');
    }

    final uri = Uri.parse('https://viacep.com.br/ws/$normalizedCep/json/');
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw ViaCepException('Nao foi possivel consultar o CEP agora.');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['erro'] == true) {
      throw ViaCepException('CEP nao encontrado.');
    }

    return DeliveryAddress(
      cep: (data['cep'] ?? normalizedCep).toString(),
      street: (data['logradouro'] ?? '').toString(),
      number: '',
      neighborhood: (data['bairro'] ?? '').toString(),
      city: (data['localidade'] ?? '').toString(),
      state: (data['uf'] ?? '').toString(),
      complement: '',
    );
  }
}

class ViaCepException implements Exception {
  ViaCepException(this.message);

  final String message;

  @override
  String toString() => message;
}
