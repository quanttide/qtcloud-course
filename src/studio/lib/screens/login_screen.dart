import 'package:flutter/material.dart';

import '../services/auth_api.dart';
import '../theme/studio_theme.dart';

/// 管理员登录：暖纸白底色 + 纯白居中卡片（最大宽 420，内边距 24）。
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.api});

  final AuthApi? api;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final AuthApi _api;
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? AuthApi();
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  /// 唤醒重试：网关 502/503/504 多半是认证服务冷启动，隔 3 秒再试，总计最多 3 次。
  static const _maxAttempts = 3;
  static const _retryDelay = Duration(seconds: 3);

  Future<void> _submit() async {
    final username = _username.text.trim();
    final password = _password.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = '请输入账号与密码');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _loginWithWakeRetry(username, password);
      if (mounted) Navigator.pop(context, true);
    } on AuthApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = '登录失败，请检查网络后重试');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithWakeRetry(String username, String password) async {
    var attemptsLeft = _maxAttempts;
    while (true) {
      try {
        await _api.login(username: username, password: password);
        return;
      } on AuthApiException catch (e) {
        attemptsLeft--;
        if (!e.waking || attemptsLeft == 0) rethrow;
        if (mounted) {
          setState(() => _error = '认证服务正在唤醒（首次访问约 1 分钟），正在重试…');
        }
        await Future<void>.delayed(_retryDelay);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('管理员登录')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: StudioColors.surface,
                border: Border.all(color: StudioColors.divider),
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StudioEyebrow('QUANTTIDE COURSE STUDIO'),
                  const SizedBox(height: 8),
                  const Text(
                    '量潮课程云 Studio',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: StudioColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '修改课程内容需要管理员账号；只读浏览不需要登录。',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: StudioColors.muted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _username,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: '账号'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _loading ? null : _submit(),
                    decoration: const InputDecoration(labelText: '密码'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    StudioErrorText(_error!),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: StudioColors.surface,
                            ),
                          )
                        : const Text('登录'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
