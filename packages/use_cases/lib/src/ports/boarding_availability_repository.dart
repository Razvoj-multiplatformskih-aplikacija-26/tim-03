import 'package:domain/domain.dart';

abstract interface class BoardingAvailabilityRepository {
  /// The free kennels for a stay that begins at [start], or the rule the stay breaks. Reading it needs no session.
  Future<Result<BoardingAvailability>> availability({required DateTime start, required StayLength nights});
}
