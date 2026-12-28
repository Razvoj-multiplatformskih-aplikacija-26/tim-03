import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// The id of the `main` element, where the skip link leads.
const mainContentId = 'sadrzaj';

class SiteHeader extends StatelessComponent {
  const SiteHeader({super.key});

  static const _links = [
    (path: '/', label: 'Početna'),
    (path: '/usluge', label: 'Usluge i cene'),
    (path: '/pansion', label: 'Slobodni boksovi'),
  ];

  @override
  Component build(BuildContext context) {
    final current = context.url;
    return header(classes: 'site-header', [
      // The whole path: a bare `#sadrzaj` would lead to the home page, because of `<base href="/">`.
      a(href: '$current#$mainContentId', classes: 'skip-link', [.text('Preskoči na sadržaj')]),
      a(href: '/', classes: 'brand', [.text('Šapa')]),
      nav(
        attributes: {'aria-label': 'Glavni meni'},
        [
          for (final link in _links)
            a(href: link.path, attributes: {if (link.path == current) 'aria-current': 'page'}, [.text(link.label)]),
        ],
      ),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.site-header', [
      css('&').styles(
        display: .flex,
        padding: .symmetric(vertical: const Unit.variable('--space-sm'), horizontal: const Unit.variable('--space-lg')),
        flexWrap: .wrap,
        justifyContent: .spaceBetween,
        alignItems: .center,
        gap: Gap.all(const Unit.variable('--space-sm')),
        color: const Color.variable('--color-on-primary'),
        backgroundColor: const Color.variable('--color-primary'),
      ),
      css('a').styles(
        display: .inlineFlex,
        minHeight: 3.rem,
        padding: .symmetric(horizontal: const Unit.variable('--space-sm')),
        alignItems: .center,
        color: .inherit,
      ),
      css('a:focus-visible').styles(raw: {'outline-color': 'var(--color-on-primary)', 'outline-offset': '-3px'}),
      css('.brand').styles(raw: {'font': 'var(--font-h2)', 'text-decoration': 'none'}),
      css('nav').styles(display: .flex, flexWrap: .wrap),
      css('[aria-current=page]').styles(raw: {'font': 'var(--font-strong)', 'text-decoration-thickness': '3px'}),
      // Off the screen until the keyboard reaches it.
      css('.skip-link:not(:focus)').styles(raw: {'position': 'absolute', 'left': '-100vw'}),
    ]),
  ];
}
