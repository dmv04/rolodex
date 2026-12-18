import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rolodex/data/auth_cubit.dart';
import 'package:rolodex/utils/validators.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.message, this.isLoading = false});

  final String? message;
  final bool isLoading;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    await context.read<AuthCubit>().login(
      _usernameController.text.trim(),
      _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Вход')),
      child: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 32),
              const Icon(
                CupertinoIcons.person_crop_circle_fill,
                size: 72,
                color: CupertinoColors.activeBlue,
              ),
              const SizedBox(height: 12),
              const Text(
                'Rolodex',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                'Войдите, чтобы открыть контакты',
                textAlign: TextAlign.center,
                style: TextStyle(color: CupertinoColors.secondaryLabel),
              ),
              const SizedBox(height: 24),
              CupertinoFormSection(
                header: const Text('Данные для входа'),
                children: [
                  CupertinoTextFormFieldRow(
                    controller: _usernameController,
                    prefix: const Text('Логин'),
                    placeholder: 'emilys',
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    validator: (value) =>
                        Validators.requiredName(value, fieldName: 'логин'),
                  ),
                  CupertinoTextFormFieldRow(
                    controller: _passwordController,
                    prefix: const Text('Пароль'),
                    placeholder: 'Введите пароль',
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Введите пароль';
                      }
                      return null;
                    },
                  ),
                ],
              ),
              if (widget.message != null) ...[
                const SizedBox(height: 12),
                Text(
                  widget.message!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: CupertinoColors.systemRed),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: CupertinoButton.filled(
                  onPressed: widget.isLoading ? null : _submit,
                  child: widget.isLoading
                      ? const CupertinoActivityIndicator()
                      : const Text('Войти'),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Демо-доступ: emilys / emilyspass',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: CupertinoColors.secondaryLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
