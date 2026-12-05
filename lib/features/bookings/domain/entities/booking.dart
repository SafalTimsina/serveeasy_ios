import 'package:equatable/equatable.dart';

enum BookingStatus { pending, confirmed, inProgress, completed, cancelled }

class Booking extends Equatable {
  const Booking({
    required this.id,
    required this.serviceId,
    required this.serviceName,
    required this.date,
    required this.time,
    required this.status,
  });
  final String id;
  final String serviceId;
  final String serviceName;
  final DateTime date;
  final String time;
  final BookingStatus status;

  bool get canCancel =>
      status == BookingStatus.pending || status == BookingStatus.confirmed;

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
        id: json['id'].toString(),
        serviceId: json['service_id'].toString(),
        serviceName: json['service_name'] as String,
        date: DateTime.parse(json['date'] as String),
        time: json['time'] as String,
        status: BookingStatus.values.firstWhere(
          (value) =>
              value.name
                  .toLowerCase()
                  .replaceAll('inprogress', 'in_progress') ==
              (json['status'] as String).toLowerCase().replaceAll(' ', '_'),
          orElse: () => BookingStatus.pending,
        ),
      );

  Booking copyWith({BookingStatus? status}) => Booking(
        id: id,
        serviceId: serviceId,
        serviceName: serviceName,
        date: date,
        time: time,
        status: status ?? this.status,
      );

  @override
  List<Object?> get props => [id, serviceId, date, time, status];
}
