import 'package:flutter/material.dart';

import 'api.dart';
import 'ui.dart';

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// Gate accounts are created by an admin, so there is no sign-up here.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController(), _password = TextEditingController();
  bool _busy = false, _hidden = true;
  String? _error = session.takeFlash();

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _user.text.trim();
    if (!_email.hasMatch(email)) return setState(() => _error = 'Email không đúng định dạng');
    if (_password.text.isEmpty) return setState(() => _error = 'Vui lòng nhập mật khẩu');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await api.login(email, _password.text); // the app switches to the scanner by itself
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e, 'Email hoặc mật khẩu không đúng.'));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _forgot() async {
    final email = _user.text.trim();
    if (!_email.hasMatch(email)) return setState(() => _error = 'Nhập email của bạn ở trên rồi bấm "Quên mật khẩu?"');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await api.forgotPassword(email);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Nếu $email có tài khoản, liên kết đặt lại mật khẩu (hiệu lực 30 phút) đã được gửi tới hộp thư.')));
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e, 'Không thể gửi email.'));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: AutofillGroup(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.qr_code_scanner, size: 46, color: C.brand500),
                    const SizedBox(height: 14),
                    const Text('EventPass Soát vé', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: C.ink900)),
                    const SizedBox(height: 4),
                    const Muted('Đăng nhập bằng tài khoản người soát vé do quản trị viên cấp.'),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _user,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _password,
                      obscureText: _hidden,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _login(),
                      decoration: InputDecoration(
                        labelText: 'Mật khẩu',
                        suffixIcon: IconButton(
                          tooltip: _hidden ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                          icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hidden = !_hidden),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Quên mật khẩu?')),
                    ),
                    if (_error != null) ...[ErrorNote(_error!), const SizedBox(height: 14)],
                    Btn('Đăng nhập', busy: _busy, onTap: _login),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
