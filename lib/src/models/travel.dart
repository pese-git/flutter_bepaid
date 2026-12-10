import 'additional_fields.dart';
import 'enums.dart';

/// Airline travel data attached to a checkout.
class Travel with AdditionalFields {
  Travel({required this.airline});

  final Airline airline;

  Map<String, Object?> toJson() => mergeCustomFields({
        'airline': airline.toJson(),
      });
}

class Airline with AdditionalFields {
  Airline({
    required this.ticketNumber,
    required this.legs,
    required this.passengers,
    this.agencyCode,
    this.agencyName,
    this.bookingNumber,
    this.restrictedTicketIndicator,
  });

  final String? agencyCode;
  final String? agencyName;
  final String ticketNumber;
  final String? bookingNumber;
  final RestrictedTicketIndicator? restrictedTicketIndicator;
  final List<Leg> legs;
  final List<Passenger> passengers;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'agency_code': agencyCode,
        'agency_name': agencyName,
        'ticket_number': ticketNumber,
        'booking_number': bookingNumber,
        'restricted_ticked_indicator': restrictedTicketIndicator?.value,
        'legs': legs.map((e) => e.toJson()).toList(),
        'passengers': passengers.map((e) => e.toJson()).toList(),
      }));
}

class Leg with AdditionalFields {
  Leg({
    required this.airlineCode,
    required this.flightNumber,
    required this.departureDateTime,
    required this.arrivalDateTime,
    required this.originatingCountry,
    required this.originatingCity,
    required this.originatingAirportCode,
    required this.destinationCountry,
    required this.destinationCity,
    required this.destinationAirportCode,
    required this.coupon,
    required this.serviceClass,
    this.stopOverCode,
  });

  final String airlineCode;
  final String? stopOverCode;
  final String flightNumber;
  final String departureDateTime;
  final String arrivalDateTime;
  final String originatingCountry;
  final String originatingCity;
  final String originatingAirportCode;
  final String destinationCountry;
  final String destinationCity;
  final String destinationAirportCode;
  final String coupon;
  final String serviceClass;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'airline_code': airlineCode,
        'stop_over_code': stopOverCode,
        'flight_number': flightNumber,
        'departure_date_time': departureDateTime,
        'arrival_date_time': arrivalDateTime,
        'originating_country': originatingCountry,
        'originating_city': originatingCity,
        'originating_airport_code': originatingAirportCode,
        'destination_country': destinationCountry,
        'destination_city': destinationCity,
        'destination_airport_code': destinationAirportCode,
        'coupon': coupon,
        'class': serviceClass,
      }));
}

class Passenger with AdditionalFields {
  Passenger({required this.firstName, required this.lastName});

  final String firstName;
  final String lastName;

  Map<String, Object?> toJson() => mergeCustomFields({
        'first_name': firstName,
        'last_name': lastName,
      });
}
