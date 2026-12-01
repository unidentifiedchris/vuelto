import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'session.dart';

class AccessScreen extends StatefulWidget {
  const AccessScreen({super.key, required this.session});
  final Session session;

  @override
  State<AccessScreen> createState() => _AccessScreenState();
}

class _AccessScreenState extends State<AccessScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _hidePassword = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() { _busy = true; _error = null; });
    try {
      await widget.session.authenticate(
        name: _register ? _name.text : null, email: _email.text, password: _password.text,
      );
    } catch (error) {
      if (mounted) setState(() => _error = failureText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final message = _error ?? widget.session.message;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            const Align(alignment: Alignment.centerLeft, child: BrandMark(size: 58)),
            const SizedBox(height: 16),
            Text('Vuelto Va', style: type.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Tus cuentas en bolívares y dólares.', style: type.bodyLarge?.copyWith(color: muted)),
            const SizedBox(height: 32),
            Text(_register ? 'Crea tu cuenta' : 'Inicia sesión', style: type.titleLarge),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 14),
            AutofillGroup(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_register) ...[
                      TextFormField(
                        controller: _name, enabled: !_busy, textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words, autofillHints: const [AutofillHints.name],
                        maxLength: 80, decoration: const InputDecoration(labelText: 'Nombre', counterText: ''),
                        validator: (value) => value!.trim().isEmpty ? 'Escribe tu nombre.' : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email, enabled: !_busy, keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Correo'),
                      validator: (value) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value!.trim()) && value.length <= 254
                          ? null : 'Escribe un correo válido.',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password, enabled: !_busy, obscureText: _hidePassword,
                      autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
                      textInputAction: TextInputAction.done, onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        helperText: _register ? 'Usa al menos 8 caracteres.' : null,
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _hidePassword = !_hidePassword),
                          tooltip: _hidePassword ? 'Mostrar contraseña' : 'Ocultar contraseña',
                          icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                      validator: (value) => value!.length < 8 || value.length > 128 ? 'Usa entre 8 y 128 caracteres.' : null,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy ? 'Un momento…' : _register ? 'Crear cuenta' : 'Entrar'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : () => setState(() {
                _register = !_register;
                _error = null;
                _form.currentState?.reset();
              }),
              child: Text(_register ? 'Ya tengo cuenta' : 'Crear una cuenta'),
            ),
            TextButton.icon(
              onPressed: _busy ? null : () => editServer(context, widget.session),
              icon: const Icon(Icons.settings_ethernet), label: const Text('Configurar servidor'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> editServer(BuildContext context, Session session) => showDialog<void>(
  context: context, builder: (context) => _ServerDialog(session: session),
);

class _ServerDialog extends StatefulWidget {
  const _ServerDialog({required this.session});
  final Session session;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final TextEditingController _address = TextEditingController(text: widget.session.api.endpoint.toString());
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      await widget.session.setEndpoint(_address.text);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() { _error = failureText(error); _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Servidor de prueba'),
    content: TextField(
      controller: _address, enabled: !_busy, keyboardType: TextInputType.url,
      decoration: InputDecoration(labelText: 'Dirección', errorText: _error, errorMaxLines: 3),
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Guardando…' : 'Guardar')),
    ],
  );
}
