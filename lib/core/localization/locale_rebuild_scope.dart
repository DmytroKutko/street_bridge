import 'package:flutter/widgets.dart';

/// Rebuilds the whole subtree, keeping all `State`, once a new locale has
/// finished loading.
///
/// `'key'.tr()` reads the global `easy_localization` instance without
/// registering a dependency, so most widgets would keep the previous
/// language after a live switch. This scope sits below [Localizations] (in
/// `MaterialApp.builder`), so it is notified only after the new translations
/// are loaded, then marks every descendant element dirty.
class LocaleRebuildScope extends StatefulWidget {
  const LocaleRebuildScope({required this.child, super.key});

  final Widget child;

  @override
  State<LocaleRebuildScope> createState() => _LocaleRebuildScopeState();
}

class _LocaleRebuildScopeState extends State<LocaleRebuildScope> {
  Locale? _locale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    final previous = _locale;
    _locale = locale;
    if (previous == null || previous == locale) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (context as Element).visitChildren(_markNeedsBuild);
    });
  }

  static void _markNeedsBuild(Element element) {
    element
      ..markNeedsBuild()
      ..visitChildren(_markNeedsBuild);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
