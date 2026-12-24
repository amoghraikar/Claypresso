import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/clay_widgets.dart';

class AuthScreen extends StatefulWidget {
  final VoidCallback onAuthenticated;
  const AuthScreen({super.key, required this.onAuthenticated});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignUp = false;
  bool _loading = false;
  bool _checking = true;
  bool _showPassword = false;
  String? _error;

  bool _needsSetup = false;
  bool _signupCodeConfigured = false;
  bool _hasDefaultStarter = false;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _inviteCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _inviteCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    setState(() => _checking = true);
    final res = await ApiService.instance.getSetupStatus();
    if (!mounted) return;
    if (res.success && res.data is Map<String, dynamic>) {
      final d = res.data as Map<String, dynamic>;
      setState(() {
        _needsSetup = d['needsSetup'] == true;
        _signupCodeConfigured = d['signupCodeConfigured'] == true;
        _hasDefaultStarter = d['hasDefaultStarter'] == true && d['isLocalDev'] == true;
        if (_needsSetup) _isSignUp = true;
        _error = null;
      });
    }
    setState(() => _checking = false);
  }

  Future<void> _submitLogin() async {
    setState(() {
      _error = null;
      _loading = true;
    });
    final res = await ApiService.instance.login(_emailCtrl.text, _passwordCtrl.text);
    if (!mounted) return;
    setState(() => _loading = false);

    if (res.success) {
      widget.onAuthenticated();
    } else {
      setState(() => _error = res.error ?? 'Sign in failed.');
    }
  }

  Future<void> _submitSignUp() async {
    setState(() => _error = null);
    if (_passwordCtrl.text.length < 8) {
      setState(() => _error = 'Please choose a password with at least 8 characters.');
      return;
    }
    if (_passwordCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() => _loading = true);
    final res = await ApiService.instance.ownerSignUp(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      phone: _phoneCtrl.text,
      password: _passwordCtrl.text,
      inviteCode: _inviteCtrl.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (res.success) {
      widget.onAuthenticated();
    } else {
      setState(() => _error = res.error ?? 'Could not create owner account.');
    }
  }

  Future<void> _editServerUrl() async {
    final ctrl = TextEditingController(text: ApiService.instance.baseUrl);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ClayTheme.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Store Server URL', style: ClayTheme.display(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '• USB cable: http://127.0.0.1:3000\n'
              '• Emulator: http://10.0.2.2:3000\n'
              '• Wi-Fi / Hotspot: http://<mac-ip>:3000\n'
              '• Live site: https://claypresso.com',
              style: ClayTheme.body(12.5, color: ClayTheme.mutedBrown, height: 1.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(hintText: 'http://127.0.0.1:3000'),
              keyboardType: TextInputType.url,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Save')),
        ],
      ),
    );
    if (updated != null && updated.trim().isNotEmpty) {
      await ApiService.instance.setBaseUrl(updated);
      await _loadStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final signupAllowed = _needsSetup || _signupCodeConfigured;
    final needsInvite = _signupCodeConfigured || !_needsSetup;

    return Scaffold(
      backgroundColor: ClayTheme.ivory,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ClayTheme.ivory,
              ClayTheme.cream,
              Color(0xFFF6E7DC),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Subtle Atelier Ribbon matching website announcement bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: ClayTheme.peach.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: ClayTheme.blush.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        '✦ BLR ATELIER • SELLER STUDIO',
                        style: ClayTheme.body(
                          10.5,
                          weight: FontWeight.w700,
                          color: ClayTheme.espresso,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Washi tape + Clay card (mirrors website AuthCard!)
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        ClayCard(
                          radius: 26,
                          padding: const EdgeInsets.fromLTRB(24, 34, 24, 26),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Official Claypresso logo
                              Image.asset(
                                'assets/logo.png',
                                height: 46,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _isSignUp ? 'Create owner account.' : 'Welcome back, owner.',
                                textAlign: TextAlign.center,
                                style: ClayTheme.display(25, height: 1.1),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _isSignUp
                                    ? 'Protected onboarding for authorized Claypresso studio owners.'
                                    : 'Manage handmade pieces, ship orders, and answer custom requests.',
                                textAlign: TextAlign.center,
                                style: ClayTheme.body(
                                  13,
                                  color: ClayTheme.mutedBrown,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 20),
                              // Symmetrical Segmented Tab Bar (exact AuthCard match)
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: ClayTheme.cream,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: ClayTheme.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _TabPill(
                                        label: 'Sign In',
                                        selected: !_isSignUp,
                                        onTap: () => setState(() {
                                          _isSignUp = false;
                                          _error = null;
                                        }),
                                      ),
                                    ),
                                    Expanded(
                                      child: _TabPill(
                                        label: 'Create Account',
                                        selected: _isSignUp,
                                        onTap: () => setState(() {
                                          _isSignUp = true;
                                          _error = null;
                                        }),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              if (_error != null) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: ClayTheme.dangerBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: ClayTheme.danger.withValues(alpha: 0.45)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline,
                                          size: 18, color: ClayTheme.danger),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _error!,
                                          style: ClayTheme.body(12.5,
                                              color: ClayTheme.danger, weight: FontWeight.w500),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (_checking)
                                const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: CircularProgressIndicator(color: ClayTheme.warmBrown),
                                )
                              else if (_isSignUp && !signupAllowed)
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: ClayTheme.cream.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: ClayTheme.border),
                                  ),
                                  child: Text(
                                    'Owner sign-up is locked for security.\n\n'
                                    '• Sign in with an existing owner account to add co-owners in More → Studio Team.\n'
                                    '• Or set ADMIN_SIGNUP_CODE in your server .env file to enable invite-code sign-up.',
                                    style: ClayTheme.body(12.5,
                                        color: ClayTheme.mutedBrown, height: 1.5),
                                  ),
                                )
                              else ...[
                                if (_isSignUp && needsInvite) ...[
                                  _field(
                                    controller: _inviteCtrl,
                                    label: 'Owner Invite Code *',
                                    icon: Icons.key_rounded,
                                    obscure: true,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                if (_isSignUp) ...[
                                  _field(
                                    controller: _nameCtrl,
                                    label: 'Your Full Name *',
                                    icon: Icons.person_outline,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                _field(
                                  controller: _emailCtrl,
                                  label: 'Owner Email *',
                                  icon: Icons.mail_outline_rounded,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                                const SizedBox(height: 12),
                                if (_isSignUp) ...[
                                  _field(
                                    controller: _phoneCtrl,
                                    label: 'Phone / WhatsApp (Optional)',
                                    icon: Icons.phone_outlined,
                                    keyboardType: TextInputType.phone,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                _field(
                                  controller: _passwordCtrl,
                                  label: 'Password *',
                                  icon: Icons.lock_outline_rounded,
                                  obscure: !_showPassword,
                                  suffix: IconButton(
                                    onPressed: () =>
                                        setState(() => _showPassword = !_showPassword),
                                    icon: Icon(
                                      _showPassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: ClayTheme.textMuted,
                                      size: 18,
                                    ),
                                  ),
                                ),
                                if (_isSignUp) ...[
                                  const SizedBox(height: 12),
                                  _field(
                                    controller: _confirmCtrl,
                                    label: 'Confirm Password *',
                                    icon: Icons.check_circle_outline_rounded,
                                    obscure: !_showPassword,
                                  ),
                                ],
                                if (!_isSignUp && _hasDefaultStarter) ...[
                                  const SizedBox(height: 12),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () {
                                      _emailCtrl.text = 'admin@claypresso.com';
                                      _passwordCtrl.text = 'AdminPassword123!';
                                      setState(() => _error = null);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: ClayTheme.peach.withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: ClayTheme.warmBrown.withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Text(
                                        '✦ 1-Tap Starter Owner Fill',
                                        style: ClayTheme.body(
                                          12,
                                          weight: FontWeight.w700,
                                          color: ClayTheme.warmBrown,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: ClayTheme.clayButtonShadow,
                                    ),
                                    child: FilledButton(
                                      onPressed: _loading
                                          ? null
                                          : (_isSignUp ? _submitSignUp : _submitLogin),
                                      child: _loading
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: ClayTheme.ivory,
                                              ),
                                            )
                                          : Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  _isSignUp
                                                      ? 'Create Owner Account'
                                                      : 'Open Studio Dashboard',
                                                ),
                                                const SizedBox(width: 8),
                                                const Icon(Icons.arrow_forward_rounded, size: 18),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),
                              const Divider(),
                              const SizedBox(height: 10),
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: _editServerUrl,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.dns_outlined,
                                          size: 14, color: ClayTheme.textMuted),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          ApiService.instance.baseUrl,
                                          style: ClayTheme.body(11.5,
                                              color: ClayTheme.textMuted,
                                              weight: FontWeight.w500),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.edit_outlined,
                                          size: 13, color: ClayTheme.warmBrown),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Positioned(
                          top: -10,
                          child: WashiTape(color: ClayTheme.peach, width: 96, angle: -0.02),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Handmade with love in Bangalore • Claypresso Seller App',
                      style: ClayTheme.body(11.5, color: ClayTheme.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboardType,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: ClayTheme.body(14, color: ClayTheme.espresso),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: ClayTheme.warmBrown, size: 18),
        suffixIcon: suffix,
        fillColor: ClayTheme.ivory.withValues(alpha: 0.65),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? ClayTheme.espresso : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: ClayTheme.espresso.withValues(alpha: 0.16),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: ClayTheme.body(
            13,
            weight: FontWeight.w700,
            color: selected ? ClayTheme.ivory : ClayTheme.mutedBrown,
          ),
        ),
      ),
    );
  }
}
