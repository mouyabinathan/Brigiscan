import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import '../../splash/presentation/widgets/brigi_drone_logo.dart';
import '../domain/auth_validators.dart';
import 'auth_controller.dart';

enum _AuthMode { signIn, signUp, resetPassword }

/// Écran de connexion, inscription et mot de passe oublié (EF-110 à EF-112).
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  _AuthMode _mode = _AuthMode.signIn;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    ref.read(authControllerProvider.notifier).clearMessages();
    setState(() => _mode = mode);
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    FocusScope.of(context).unfocus();
    final controller = ref.read(authControllerProvider.notifier);

    if (_mode == _AuthMode.signIn) {
      final ok = await controller.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (ok && mounted) {
        context.go(AppRoutes.home);
      }
    } else if (_mode == _AuthMode.signUp) {
      final ok = await controller.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        displayName: _nameController.text,
      );
      if (ok && mounted) {
        context.go(AppRoutes.home);
      }
    } else {
      await controller.sendPasswordReset(_emailController.text);
    }
  }

  void _continueOffline() {
    ref.read(authControllerProvider.notifier).continueOffline();
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authControllerProvider);

    final gradientColors = isDark
        ? const [AppColors.darkBackground, AppColors.darkSkyEnd]
        : const [AppColors.mintLight, AppColors.cream];

    final subtitle = switch (_mode) {
      _AuthMode.signIn => AppStrings.authSubtitle,
      _AuthMode.signUp => AppStrings.authSignUpSubtitle,
      _AuthMode.resetPassword => AppStrings.authResetSubtitle,
    };

    final primaryLabel = switch (_mode) {
      _AuthMode.signIn => AppStrings.signInAction,
      _AuthMode.signUp => AppStrings.signUpAction,
      _AuthMode.resetPassword => AppStrings.sendResetLink,
    };

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradientColors,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: BrigiDroneLogo(
                    size: 86.r.clamp(72.0, 104.0),
                    rotorAngle: 0.35,
                    isDark: isDark,
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  AppStrings.appName,
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 6.h),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 22.h),
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(20.w),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_mode != _AuthMode.resetPassword) ...[
                            _ModeTabs(
                              isSignUp: _mode == _AuthMode.signUp,
                              onChanged: (signUp) => _switchMode(
                                signUp ? _AuthMode.signUp : _AuthMode.signIn,
                              ),
                            ),
                            SizedBox(height: 18.h),
                          ] else ...[
                            Text(
                              AppStrings.authResetTitle,
                              style: theme.textTheme.titleLarge,
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 16.h),
                          ],
                          if (_mode == _AuthMode.signUp) ...[
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: AppStrings.displayNameLabel,
                                hintText: AppStrings.displayNameHint,
                                prefixIcon: const Icon(Icons.person_outline_rounded),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                              ),
                              validator: AuthValidators.validateDisplayName,
                            ),
                            SizedBox(height: 14.h),
                          ],
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            textInputAction: _mode == _AuthMode.resetPassword
                                ? TextInputAction.done
                                : TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: AppStrings.emailLabel,
                              hintText: AppStrings.emailHint,
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            validator: AuthValidators.validateEmail,
                            onFieldSubmitted: (_) {
                              if (_mode == _AuthMode.resetPassword) _submit();
                            },
                          ),
                          if (_mode != _AuthMode.resetPassword) ...[
                            SizedBox(height: 14.h),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: AppStrings.passwordLabel,
                                hintText: AppStrings.passwordHint,
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? AppStrings.showPassword
                                      : AppStrings.hidePassword,
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                              ),
                              validator: _mode == _AuthMode.signUp
                                  ? AuthValidators.validatePassword
                                  : AuthValidators.validateLoginPassword,
                              onFieldSubmitted: (_) => _submit(),
                            ),
                          ],
                          if (_mode == _AuthMode.signIn) ...[
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: authState.isLoading
                                    ? null
                                    : () => _switchMode(_AuthMode.resetPassword),
                                child: const Text(AppStrings.forgotPassword),
                              ),
                            ),
                          ] else ...[
                            SizedBox(height: 14.h),
                          ],
                          if (authState.errorMessage != null) ...[
                            _MessageBanner(
                              message: authState.errorMessage!,
                              isError: true,
                            ),
                            SizedBox(height: 12.h),
                          ],
                          if (authState.infoMessage != null) ...[
                            _MessageBanner(
                              message: authState.infoMessage!,
                              isError: false,
                            ),
                            SizedBox(height: 12.h),
                          ],
                          PrimaryButton(
                            label: primaryLabel,
                            isLoading: authState.isLoading,
                            onPressed: _submit,
                          ),
                          if (_mode == _AuthMode.resetPassword) ...[
                            SizedBox(height: 8.h),
                            TextButton(
                              onPressed: authState.isLoading
                                  ? null
                                  : () => _switchMode(_AuthMode.signIn),
                              child: const Text(AppStrings.backToSignIn),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                TextButton.icon(
                  onPressed: authState.isLoading ? null : _continueOffline,
                  icon: const Icon(Icons.cloud_off_rounded),
                  label: const Text(AppStrings.continueOffline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTabs extends StatelessWidget {
  const _ModeTabs({
    required this.isSignUp,
    required this.onChanged,
  });

  final bool isSignUp;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabPill(
              label: AppStrings.authSignInTab,
              selected: !isSignUp,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _TabPill(
              label: AppStrings.authSignUpTab,
              selected: isSignUp,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: selected ? theme.colorScheme.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(11.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11.r),
        child: Container(
          height: 44.h.clamp(40.0, 50.0),
          alignment: Alignment.center,
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: selected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = isError
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.primaryContainer;
    final fg = isError
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onPrimaryContainer;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            size: 18.r,
            color: fg,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
