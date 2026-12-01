import 'package:flutter/material.dart';

import '../access/session.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.session, required this.onReports});
  final Session session;
  final VoidCallback onReports;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      await action();
      if (mounted && success != null) showMessage(context, success);
    } catch (error) {
      if (mounted) setState(() => _error = failureText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.session.account!;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 26, backgroundColor: softGreen, foregroundColor: green,
              child: Icon(Icons.person_outline),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(account.name, style: text.titleLarge), Text(account.email, style: const TextStyle(color: muted))],
            )),
          ],
        ),
        const SizedBox(height: 24),
        DecoratedBox(
          decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const Icon(Icons.auto_awesome_outlined, color: Color(0xFF946600)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(account.pro ? 'Plan Pro de prueba' : 'Plan Gratis', style: text.titleLarge)),
                ]),
                const SizedBox(height: 10),
                Text(account.pro
                    ? 'Tienes la comparación mensual y el desglose por categoría. Tu prueba es gratuita.'
                    : 'Tu plan incluye el resumen del mes. Con Pro puedes comparar meses y ver los totales por categoría.'),
                if (!account.pro) ...[
                  const SizedBox(height: 8),
                  const Text('La activación es simulada y gratuita.', style: TextStyle(color: muted)),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _busy ? null : account.pro ? widget.onReports :
                      () => _run(widget.session.activatePro, success: 'Pro de prueba activado'),
                  child: Text(account.pro ? 'Ver informes' : 'Activar Pro de prueba'),
                ),
              ],
            ),
          ),
        ),
        if (_error != null) Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _run(widget.session.signOut),
          icon: const Icon(Icons.logout), label: Text(_busy ? 'Un momento…' : 'Cerrar sesión'),
        ),
      ],
    );
  }
}
