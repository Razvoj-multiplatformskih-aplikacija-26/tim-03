import 'package:domain/domain.dart';

String pluralize(int count, {required String one, required String few, required String many}) {
  final lastDigit = count % 10;
  final lastTwoDigits = count % 100;
  if (lastDigit == 1 && lastTwoDigits != 11) return one;
  if (lastDigit >= 2 && lastDigit <= 4 && (lastTwoDigits < 12 || lastTwoDigits > 14)) return few;
  return many;
}

String priceLabel(int dinars) {
  final thousands = dinars.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '$thousands din.';
}

String nightsLabel(int count) => '$count ${pluralize(count, one: 'noć', few: 'noći', many: 'noći')}';

String freeKennelsLabel(int count) => count == 0
    ? 'nema slobodnih boksova'
    : '$count ${pluralize(count, one: 'slobodan boks', few: 'slobodna boksa', many: 'slobodnih boksova')}';

String hoursLabel(int count) => '$count ${pluralize(count, one: 'sat', few: 'sata', many: 'sati')}';

String minutesLabel(int count) => '$count ${pluralize(count, one: 'minut', few: 'minuta', many: 'minuta')}';

String durationLabel(Duration duration) =>
    duration.inMinutes % 60 == 0 ? hoursLabel(duration.inHours) : minutesLabel(duration.inMinutes);

String activeOrdersLabel(int count) =>
    '$count ${pluralize(count, one: 'aktivan nalog', few: 'aktivna naloga', many: 'aktivnih naloga')}';

const _weekdays = ['ponedeljak', 'utorak', 'sreda', 'četvrtak', 'petak', 'subota', 'nedelja'];
const _months = [
  'januar',
  'februar',
  'mart',
  'april',
  'maj',
  'jun',
  'jul',
  'avgust',
  'septembar',
  'oktobar',
  'novembar',
  'decembar',
];

const _weekdaysShort = ['pon', 'uto', 'sre', 'čet', 'pet', 'sub', 'ned'];
const _monthsShort = ['jan', 'feb', 'mar', 'apr', 'maj', 'jun', 'jul', 'avg', 'sep', 'okt', 'nov', 'dec'];

String weekdayName(int weekday) => _weekdays[weekday - 1];

String _longDate(DateTime date) => '${_weekdays[date.weekday - 1]}, ${date.day}. ${_months[date.month - 1]}';

String _shortDate(DateTime date) => '${date.day}. ${date.month}.';

String _time(DateTime date) => '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

String _twoDigits(int value) => value.toString().padLeft(2, '0');

String formatLocalDate(DateTime localDate) => _longDate(localDate);

String formatTime(DateTime instant) => _time(centerTime(instant));

String formatDate(DateTime instant) => _longDate(centerTime(instant));

String formatShortDate(DateTime instant) => _shortDate(centerTime(instant));

String formatDateAndTime(DateTime instant) => '${formatDate(instant)} u ${formatTime(instant)}';

String formatWeekdayShort(DateTime instant) => _weekdaysShort[centerTime(instant).weekday - 1];

String formatMonthShort(DateTime instant) => _monthsShort[centerTime(instant).month - 1];

String? relativeDayLabel(DateTime instant, {required DateTime now}) {
  final day = centerDay(instant);
  final today = centerDay(now);
  // Through UTC, so a day with a clock change still counts as one day.
  final days = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  return switch (days) {
    -1 => 'Juče',
    0 => 'Danas',
    1 => 'Sutra',
    _ => null,
  };
}

String capitalize(String text) => text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

int nightsOf(ServicePeriod period) {
  final start = centerTime(period.start);
  final end = centerTime(period.end);
  return DateTime.utc(end.year, end.month, end.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
}

String periodLabel(ServiceOrder order) {
  final period = order.period;
  return switch (order.service) {
    ServiceType.boarding =>
      '${formatShortDate(period.start)} – ${formatShortDate(period.end)} · ${nightsLabel(nightsOf(period))}',
    ServiceType.grooming || ServiceType.vetCheckup || ServiceType.walk =>
      '${capitalize(formatDate(period.start))}, ${formatTime(period.start)}–${formatTime(period.end)}',
  };
}

String timeLabel(ServiceOrder order, {required DateTime now}) {
  final period = order.period;
  if (order.service.visitLength == null) {
    return '${nightsLabel(nightsOf(period))} · do ${formatShortDate(period.end)}';
  }
  final hours = '${formatTime(period.start)}–${formatTime(period.end)}';
  final day = relativeDayLabel(period.start, now: now);
  return day == null ? hours : '$day, $hours';
}

extension ServiceTypeText on ServiceType {
  String get label => switch (this) {
    ServiceType.boarding => 'Pansion',
    ServiceType.grooming => 'Kupanje i šišanje',
    ServiceType.vetCheckup => 'Veterinarski pregled',
    ServiceType.walk => 'Šetnja',
  };
}

extension RoleText on Role {
  String get label => switch (this) {
    Role.owner => 'Vlasnik',
    Role.caretaker => 'Negovatelj',
    Role.veterinarian => 'Veterinar',
    Role.walker => 'Šetač',
    Role.manager => 'Menadžer',
  };
}

extension PetText on Pet {
  /// The name of a pet goes when its owner deletes the account; the species and the size stay.
  String get displayName => name.isEmpty ? description : name;

  String get description {
    final speciesLabel = switch (species) {
      Species.dog => 'Pas',
      Species.cat => 'Mačka',
    };
    final feminine = species == Species.cat;
    final sizeLabel = switch (size) {
      PetSize.small => feminine ? 'mala' : 'mali',
      PetSize.medium => feminine ? 'srednja' : 'srednji',
      PetSize.large => feminine ? 'velika' : 'veliki',
    };
    return '$speciesLabel, $sizeLabel';
  }
}

String statusLabel(OrderStatus status, ServiceType service) {
  final isWalk = service == ServiceType.walk;
  return switch (status) {
    Pending() => 'Na čekanju',
    Confirmed() => 'Potvrđen',
    InProgress() => isWalk ? 'U šetnji' : 'U toku',
    ReadyForPickup() => isWalk ? 'Vraćen vlasniku' : 'Spreman za preuzimanje',
    Completed() => 'Završen',
    Rejected() => 'Odbijen',
    Cancelled() => 'Otkazan',
  };
}

extension PetSizeText on PetSize {
  String get label => switch (this) {
    PetSize.small => 'Mali ljubimac',
    PetSize.medium => 'Srednji ljubimac',
    PetSize.large => 'Veliki ljubimac',
  };
}

String offerPriceLabel(Offer offer) =>
    '${priceLabel(offer.priceInDinars)} ${offer.service.visitLength == null ? 'po noći' : 'po poseti'}';

String get stayLengthLabel => 'Boravak traje od ${StayLength.min} do ${nightsLabel(StayLength.max)}.';

String get cancellationNoticeLabel =>
    'Nalog možete da otkažete najkasnije ${durationLabel(cancellationNotice)} pre početka.';

extension UserText on User {
  /// An owner who has deleted the account has no name.
  String get displayName => name.isEmpty ? 'Obrisan nalog' : name;
}
