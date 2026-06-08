class DeliveryAddress {
  DeliveryAddress({
    required this.cep,
    required this.street,
    required this.number,
    required this.neighborhood,
    required this.city,
    required this.state,
    required this.complement,
  });

  final String cep;
  final String street;
  final String number;
  final String neighborhood;
  final String city;
  final String state;
  final String complement;

  String get formattedShort =>
      '$street, $number - $neighborhood, $city/$state';

  Map<String, dynamic> toMap() {
    return {
      'cep': cep,
      'street': street,
      'number': number,
      'neighborhood': neighborhood,
      'city': city,
      'state': state,
      'complement': complement,
    };
  }
}
