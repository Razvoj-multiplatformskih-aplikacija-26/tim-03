import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:texts/texts.dart';
import 'package:use_cases/use_cases.dart';

/// Free kennels for a day and a number of nights. The numbers change after the build, so the browser asks the server.
@client
class BoardingPicker extends StatefulComponent {
  const BoardingPicker({required this.serverAddress, required this.openingHoursJson, super.key});

  final String serverAddress;

  /// An `OpeningHoursDto` from the build; the parameters of an island travel in the HTML.
  final String openingHoursJson;

  @override
  State<BoardingPicker> createState() => _BoardingPickerState();

  @css
  static List<StyleRule> get styles => [
    css('.boarding-picker', [
      css('fieldset').styles(
        padding: .zero,
        margin: .only(bottom: const Unit.variable('--space-xl')),
        border: .none,
      ),
      css('legend').styles(
        padding: .zero,
        margin: .only(bottom: const Unit.variable('--space-sm')),
        raw: {'font': 'var(--font-strong)'},
      ),
      css('.days').styles(
        display: .grid,
        gap: Gap.all(const Unit.variable('--space-sm')),
        raw: {'grid-template-columns': 'repeat(auto-fill, minmax(13rem, 1fr))'},
      ),
      css('.nights').styles(display: .flex, alignItems: .center, gap: Gap.all(const Unit.variable('--space-sm'))),
      css('.nights span').styles(minWidth: 5.rem, textAlign: .center),
      css('button').styles(
        minWidth: 3.rem,
        minHeight: 3.rem,
        padding: .symmetric(horizontal: const Unit.variable('--space-md')),
        cursor: .pointer,
        color: const Color.variable('--color-on-surface'),
        backgroundColor: const Color.variable('--color-surface-container'),
        raw: {'font': 'inherit', 'border': '1px solid var(--color-outline)', 'border-radius': 'var(--radius-pill)'},
      ),
      css('button[aria-pressed=true]').styles(
        color: const Color.variable('--color-on-primary'),
        backgroundColor: const Color.variable('--color-primary'),
        raw: {'border-color': 'var(--color-primary)'},
      ),
      css('button:disabled').styles(
        cursor: .notAllowed,
        color: const Color.variable('--color-on-surface-variant'),
        raw: {'background': 'none', 'border-style': 'dashed'},
      ),
      css('.answer').styles(
        padding: .all(const Unit.variable('--space-lg')),
        backgroundColor: const Color.variable('--color-surface-container'),
        raw: {'border-radius': 'var(--radius-md)'},
      ),
      css('.answer p').styles(margin: .zero),
      css('.answer ul, .answer button').styles(margin: .only(top: const Unit.variable('--space-md'))),
    ]),
  ];
}

class _BoardingPickerState extends State<BoardingPicker> {
  static const _offeredDays = 7;

  /// Null during the build, which also runs [initState]: the numbers may only come from the browser.
  BoardingAvailabilityBloc? _bloc;
  late final OpeningHours _openingHours;
  late final List<DateTime> _days;
  DateTime? _day;
  int _nights = StayLength.min;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    _openingHours = OpeningHoursDto.fromJson(jsonDecode(component.openingHoursJson) as Map<String, Object?>).toDomain();
    final today = centerDay(const SystemClock().now());
    _days = [
      for (var offset = 1; offset <= _offeredDays; offset++) DateTime(today.year, today.month, today.day + offset),
    ];
    _day = _days.where((day) => _dropOff(day) != null).firstOrNull;
    _bloc = BoardingAvailabilityBloc(
      getBoardingAvailability: GetBoardingAvailability(
        boarding: HttpBoardingAvailabilityRepository(ApiClient(baseUri: Uri.parse(component.serverAddress))),
      ),
    );
    _ask();
  }

  @override
  void dispose() {
    _bloc?.close();
    super.dispose();
  }

  /// The first half hour of the working day, or null on a day the center is closed.
  DateTime? _dropOff(DateTime day) =>
      _openingHours.startsOn(day, length: ServicePeriod.step, step: ServicePeriod.step).firstOrNull;

  BoardingStay? get _stay => switch (_day) {
    final day? => switch (_dropOff(day)) {
      final start? => BoardingStay(start: start, nights: _nights),
      null => null,
    },
    null => null,
  };

  void _ask() {
    if (_stay case final stay?) _bloc?.add(BoardingAvailabilityRequested(stay));
  }

  void _select({DateTime? day, int? nights}) {
    setState(() {
      _day = day ?? _day;
      _nights = nights ?? _nights;
    });
    _ask();
  }

  @override
  Component build(BuildContext context) {
    final bloc = _bloc;
    if (bloc == null) return const p([.text('Slobodni boksovi se učitavaju u pregledaču.')]);
    return div(classes: 'boarding-picker', [
      _dayChoice(),
      _nightsChoice(),
      StreamBuilder<BoardingAvailabilityState>(
        stream: bloc.stream,
        initialData: bloc.state,
        builder: (context, snapshot) =>
            div(classes: 'answer', attributes: {'aria-live': 'polite'}, _answer(snapshot.data!)),
      ),
    ]);
  }

  Component _dayChoice() => fieldset([
    legend([.text('Dan dolaska')]),
    div(classes: 'days', [
      for (final day in _days)
        button(
          type: .button,
          disabled: _dropOff(day) == null,
          attributes: {'aria-pressed': '${day == _day}'},
          onClick: () => _select(day: day),
          [.text('${capitalize(formatLocalDate(day))}${_dropOff(day) == null ? ' (zatvoreno)' : ''}')],
        ),
    ]),
  ]);

  Component _nightsChoice() => fieldset([
    legend([.text('Broj noći')]),
    div(classes: 'nights', [
      button(
        type: .button,
        disabled: _nights <= StayLength.min,
        attributes: {'aria-label': 'Manje noći'},
        onClick: () => _select(nights: _nights - 1),
        [.text('−')],
      ),
      span(attributes: {'aria-live': 'polite'}, [.text(nightsLabel(_nights))]),
      button(
        type: .button,
        disabled: _nights >= StayLength.max,
        attributes: {'aria-label': 'Više noći'},
        onClick: () => _select(nights: _nights + 1),
        [.text('+')],
      ),
    ]),
  ]);

  List<Component> _answer(BoardingAvailabilityState state) => switch (state) {
    _ when _stay == null => const [
      p([.text('Centar ne radi u narednih nekoliko dana.')]),
    ],
    BoardingAvailabilityLoaded(:final stay, :final availability) when stay == _stay => [
      p([
        .text(
          'Dolazak: ${formatDateAndTime(availability.period.start)}. '
          'Preuzimanje: ${formatDateAndTime(availability.period.end)}.',
        ),
      ]),
      p([.text('Trenutno slobodno:')]),
      ul([
        for (final size in PetSize.values)
          li([.text('${size.label}: ${freeKennelsLabel(availability.freeFor(size))}')]),
      ]),
    ],
    BoardingAvailabilityRejected(:final stay, :final error) when stay == _stay => [
      p([.text(error.message)]),
    ],
    BoardingAvailabilityFailed(:final stay, :final cause) when stay == _stay => [
      p([.text(failureMessage(cause))]),
      button(type: .button, onClick: _ask, [.text('Pokušaj ponovo')]),
    ],
    // No answer yet for the stay on the screen: the question is on its way or the last answer is for another stay.
    _ => const [
      p([.text('Proveravam slobodne boksove…')]),
    ],
  };
}
