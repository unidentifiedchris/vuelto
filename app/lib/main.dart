import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as timezone;

import 'access/access_screen.dart';
import 'access/session.dart';
import 'core/api.dart';
import 'core/format.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
import 'home/home_screen.dart';
import 'movements/history_screen.dart';
import 'movements/movement.dart';
import 'movements/movement_editor.dart';
import 'plan/profile_screen.dart';
import 'reports/reports_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  timezone.initializeTimeZones();
  await initializeDateFormatting(localeName);
  final session = Session(
    Api(http.Client(), Uri.parse(defaultEndpoint)),
    const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true)),
  );
  runApp(VueltoApp(session: session));
  await session.restore();
}

class VueltoApp extends StatefulWidget {
  const VueltoApp({super.key, required this.session});
  final Session session;

  @override
  State<VueltoApp> createState() => _VueltoAppState();
}

class _VueltoAppState extends State<VueltoApp> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_closeOverlays);
  }

  @override
  void dispose() {
    widget.session.removeListener(_closeOverlays);
    super.dispose();
  }

  void _closeOverlays() {
    final session = widget.session;
    if (session.state == SessionState.guest && session.message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && session.state == SessionState.guest) {
          _navigator.currentState?.popUntil((route) => route.isFirst);
          final context = _navigator.currentContext;
          if (context != null) ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Vuelto Va',
    debugShowCheckedModeBanner: false,
    navigatorKey: _navigator,
    theme: buildTheme(),
    locale: caracasLocale,
    supportedLocales: const [caracasLocale],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) => switch (widget.session.state) {
        SessionState.signedIn => _Shell(session: widget.session),
        SessionState.guest => AccessScreen(session: widget.session),
        SessionState.loading => const Scaffold(
          body: Center(child: CircularProgressIndicator(semanticsLabel: 'Cargando sesión')),
        ),
        SessionState.waiting => Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const BrandMark(size: 54),
                  StatusPanel(
                    message: widget.session.message!, action: widget.session.restore, label: 'Reintentar',
                    icon: Icons.cloud_off_outlined,
                  ),
                  TextButton(onPressed: () => editServer(context, widget.session), child: const Text('Configurar servidor')),
                ]),
              ),
            ),
          ),
        ),
      },
    ),
  );
}

class _Shell extends StatefulWidget {
  const _Shell({required this.session});
  final Session session;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  static const _titles = ['Vuelto Va', 'Movimientos', 'Informes', 'Perfil'];
  final _visited = <int>{0};
  int _tab = 0;
  int _revision = 0;
  String _currency = 'VES';
  late final _movements = MovementService(widget.session.api);

  void _chooseTab(int tab) => setState(() {
    _tab = tab;
    if (_visited.add(tab)) return;
    if (tab == 0 || tab == 2) _revision++;
  });

  void _selectCurrency(String currency) => setState(() => _currency = currency);

  Future<void> _openEditor(Movement? movement) async {
    final result = await openMovement(context, _movements, _currency, movement: movement);
    if (!mounted || result == null) return;
    setState(() => _revision++);
    showMessage(context, result == MovementChange.deleted ? 'Movimiento eliminado' : 'Movimiento guardado');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: _tab == 0
          ? const Row(children: [BrandMark(size: 33), SizedBox(width: 10),
              Text('Vuelto Va', style: TextStyle(fontWeight: FontWeight.w800))])
          : Text(_titles[_tab], style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
    body: IndexedStack(
      index: _tab,
      children: [
        HomeScreen(api: widget.session.api, currency: _currency, onCurrency: _selectCurrency,
          revision: _revision, openEditor: _openEditor),
        if (_visited.contains(1)) HistoryScreen(service: _movements, revision: _revision, openEditor: _openEditor)
        else const SizedBox.shrink(),
        if (_visited.contains(2)) ReportsScreen(api: widget.session.api, currency: _currency,
          onCurrency: _selectCurrency, pro: widget.session.account!.pro,
          revision: _revision, onPlan: () => _chooseTab(3))
        else const SizedBox.shrink(),
        if (_visited.contains(3)) ProfileScreen(session: widget.session, onReports: () => _chooseTab(2))
        else const SizedBox.shrink(),
      ],
    ),
    floatingActionButton: _tab == 1 ? FloatingActionButton(
      onPressed: () => _openEditor(null), tooltip: 'Anotar movimiento', child: const Icon(Icons.add),
    ) : null,
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab, onDestinationSelected: _chooseTab,
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
        NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Movimientos'),
        NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Informes'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
      ],
    ),
  );
}
