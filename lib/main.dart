import 'package:flutter/material.dart';

import 'api.dart';
import 'history_screen.dart';
import 'login_screen.dart';
import 'scan_screen.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await session.load();
  runApp(const CheckerApp());
}

class CheckerApp extends StatelessWidget {
  const CheckerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'EventPass Soát vé',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: ListenableBuilder(listenable: session, builder: (_, _) => session.signedIn ? const _Home() : const LoginScreen()),
      );
}

class _Home extends StatefulWidget {
  const _Home();
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          // The scanner keeps a result that is being dealt with; the history is read again on every visit.
          Offstage(offstage: _tab != 0, child: TickerMode(enabled: _tab == 0, child: ScanScreen(visible: _tab == 0))),
          if (_tab == 1) const HistoryScreen(),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.qr_code_scanner), label: 'Soát vé'),
            NavigationDestination(icon: Icon(Icons.history), label: 'Lịch sử soát vé'),
          ],
        ),
      );
}
