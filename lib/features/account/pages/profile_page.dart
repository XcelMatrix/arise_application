import 'package:flutter/material.dart' hide Text;
import 'package:arise_application/core/widgets/back_or_logo.dart';
import 'package:arise_application/core/widgets/flashing_logo.dart';
import 'package:arise_application/translations/translated_text.dart';
import 'package:arise_application/core/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:arise_application/translations/translation.dart';
import 'package:arise_application/features/auth/services/auth_service.dart';
import 'package:arise_application/features/account/cubit/account_cubit.dart';
import 'package:arise_application/features/account/widgets/class_gate.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _blue = Color(0xFF3C6E87);

  // get auth service
  final authService = AuthService();

  final _nameController = TextEditingController();
  bool _nameTouched = false;
  bool _saving = false;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final account = context.read<AccountCubit>();
    _nameController.text = account.state.displayName ?? '';
    account.load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// "Joined November 9, 2026" (from the sign-up date), or null if unknown.
  String? _joinedText(BuildContext context) {
    final raw = Supabase.instance.client.auth.currentUser?.createdAt;
    if (raw == null) return null;
    final d = DateTime.tryParse(raw)?.toLocal();
    if (d == null) return null;
    final months = Tr.months;
    return '${tr(context, 'Registered since')} ${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Asks for a password in a small dialog; returns it, or null if cancelled.
  Future<String?> _askPassword(String title, String message) async {
    final c = TextEditingController();
    final pw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message),
            TextField(
              controller: c,
              obscureText: true,
              decoration: InputDecoration(labelText: tr(ctx, 'Current password')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Continue')),
        ],
      ),
    );
    c.dispose();
    return (pw == null || pw.isEmpty) ? null : pw;
  }

  Future<void> _changePassword() async {
    final current = await _askPassword(
        'Change password', 'Enter your current password first.');
    if (current == null) return;
    try {
      await authService.confirmPassword(current);
    } catch (_) {
      return _toast('That password is not correct.');
    }
    if (!mounted) return;
    final a = TextEditingController();
    final b = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: a,
              obscureText: true,
              decoration: InputDecoration(labelText: tr(ctx, 'New password')),
            ),
            TextField(
              controller: b,
              obscureText: true,
              decoration: InputDecoration(labelText: tr(ctx, 'Confirm password')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save password')),
        ],
      ),
    );
    final pw = a.text;
    final same = pw == b.text;
    a.dispose();
    b.dispose();
    if (ok != true) return;
    final problem = AuthService.passwordProblem(pw);
    if (problem != null) return _toast(problem);
    if (!same) return _toast('Passwords do not match');
    try {
      await authService.setNewPassword(pw);
      _toast('Password updated.');
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _changeEmail() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change email'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
                'We will email a confirmation link. Your email only changes after you open it.'),
            TextField(
              controller: c,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: tr(ctx, 'New email address')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send link')),
        ],
      ),
    );
    final email = c.text.trim();
    c.dispose();
    if (ok != true || email.isEmpty) return;
    try {
      await authService.changeEmail(email);
      _toast('Check your new email for the confirmation link.');
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _resendVerification() async {
    final email = authService.email;
    if (email == null) return;
    try {
      await authService.resendVerification(email);
      _toast('Verification email sent.');
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _deleteAccount() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
            'This permanently deletes your account, profile and saved class lists. It cannot be undone. Your chat messages are removed too.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: Color(0xFFB3261E)))),
        ],
      ),
    );
    if (sure != true) return;
    final pw = await _askPassword(
        'Confirm', 'Enter your password to delete your account.');
    if (pw == null) return;
    try {
      await authService.confirmPassword(pw);
    } catch (_) {
      return _toast('That password is not correct.');
    }
    try {
      await authService.deleteMyAccount();
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      _toast('$e');
    }
  }

  // logout button pressed
  void logout() {
    // leave this screen straight away; the sign-out finishes behind it
    authService.signOut();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _saveName() async {
    setState(() => _saving = true);
    try {
      await context.read<AccountCubit>().saveDisplayName(_nameController.text);
      _nameTouched = false;
      _toast('Display name saved');
    } catch (e) {
      _toast('Could not save name: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final cubit = context.read<AccountCubit>();
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file == null) return;
      setState(() => _uploading = true);
      await cubit.uploadAvatar(file);
      _toast('Profile picture updated');
    } catch (e) {
      _toast('Could not update picture: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removeAvatar() async {
    final cubit = context.read<AccountCubit>();
    setState(() => _uploading = true);
    try {
      await cubit.removeAvatar();
      _toast('Profile picture removed');
    } catch (e) {
      _toast('Could not remove picture: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _avatarMenu(bool hasAvatar) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library, color: _blue),
              title: Text(hasAvatar ? 'Choose a new photo' : 'Choose from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera, color: _blue),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAvatar(ImageSource.camera);
              },
            ),
            if (hasAvatar)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Remove photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _removeAvatar();
                },
              ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ layout bits
  Widget _card(BuildContext context,
      {required List<Widget> children,
      EdgeInsets padding = const EdgeInsets.all(16)}) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card(context),
        border: Border.all(color: AppColors.border(context), width: 1.2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  Widget _title(BuildContext context, IconData icon, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Row(children: [
          Icon(icon, size: 20, color: AppColors.accent(context)),
          const SizedBox(width: 8),
          Text(text,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent(context),
                  fontFamily: 'Geist')),
        ]),
      );

  Widget _chip(BuildContext context, IconData icon, String text,
      {required bool verbatim}) {
    final style = TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: AppColors.accent(context),
        fontFamily: 'Geist');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.soft(context),
        border: Border.all(color: AppColors.border(context), width: 1.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: AppColors.accent(context)),
        const SizedBox(width: 6),
        verbatim ? Text.verbatim(text, style: style) : Text(text, style: style),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AccountCubit, AccountState>(
      // fill the field once the saved name arrives, unless the user is typing
      listenWhen: (a, b) => a.displayName != b.displayName,
      listener: (context, state) {
        if (!_nameTouched) _nameController.text = state.displayName ?? '';
      },
      builder: (context, account) {
        return Scaffold(
          backgroundColor: AppColors.bg(context),
          appBar: AppBar(
            leading: const BackOrLogo(),
            backgroundColor: _blue,
            title: const Text("Profile"),
            titleTextStyle: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFamily: 'Geist'
            ),
            centerTitle: true,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // ---------------------------------------------- header card
              _card(
                context,
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: _uploading
                          ? null
                          : () => _avatarMenu(account.avatarUrl != null),
                      child: Stack(
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD9D9D9),
                              borderRadius: BorderRadius.circular(56),
                              border: Border.all(
                                  color: AppColors.accent(context), width: 2),
                            ),
                            child: _uploading
                                ? const FlashingLogo()
                                : account.avatarUrl != null
                                    ? Image.network(
                                        account.avatarUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.person,
                                          size: 80,
                                          color: Color(0xFFACACAC),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.person,
                                        size: 80,
                                        color: Color(0xFFACACAC),
                                      ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: _blue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: AppColors.card(context), width: 2),
                              ),
                              child: const Icon(Icons.edit,
                                  size: 15, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text.verbatim(
                      account.shownName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text(context),
                        fontFamily: 'Geist',
                      ),
                    ),
                  ),
                  if (account.username != null)
                    Center(
                      child: Text.verbatim(
                        '@${account.username}',
                        style: TextStyle(
                            fontSize: 14,
                            color: AppColors.body(context),
                            fontFamily: 'Geist'),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (account.roleName.isNotEmpty)
                        _chip(context, Icons.badge_outlined,
                            account.roleName.toUpperCase(),
                            verbatim: false),
                      if (_joinedText(context) != null)
                        _chip(context, Icons.calendar_today,
                            _joinedText(context)!,
                            verbatim: true),
                    ],
                  ),
                ],
              ),

              // ---------------------------------------------- display name
              _title(context, Icons.person_outline, 'Display name'),
              _card(
                context,
                children: [
                  TextField(
                    controller: _nameController,
                    enabled: !_saving,
                    maxLength: 40,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => _nameTouched = true,
                    decoration: InputDecoration(
                      hintText: tr(context, "How your name appears"),
                      hintStyle: const TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                          fontFamily: 'Geist'),
                      counterText: '',
                      filled: true,
                      fillColor: AppColors.field(context),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blue,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _saving ? null : _saveName,
                    child: _saving
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            "Save name",
                            style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                                fontFamily: 'Geist'),
                          ),
                  ),
                ],
              ),

              // ---------------------------------------------- account
              _title(context, Icons.manage_accounts_outlined, 'Account'),
              _card(
                context,
                padding: EdgeInsets.zero,
                children: [
                  // email: always one line, shrinks to fit however long it is
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                    child: Row(
                      children: [
                        Icon(
                            authService.emailVerified
                                ? Icons.verified
                                : Icons.mark_email_unread,
                            color: authService.emailVerified
                                ? Colors.green
                                : Colors.orange),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text.verbatim(
                                    authService.email ?? '',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.text(context),
                                      fontFamily: 'Geist',
                                    ),
                                  ),
                                ),
                              ),
                              Text(
                                authService.emailVerified
                                    ? 'Email verified'
                                    : 'Email not verified yet',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.body(context),
                                    fontFamily: 'Geist'),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                              foregroundColor: AppColors.accent(context)),
                          onPressed: authService.emailVerified
                              ? _changeEmail
                              : _resendVerification,
                          child: Text(
                              authService.emailVerified ? 'Change' : 'Resend'),
                        ),
                      ],
                    ),
                  ),

                  // students: change grade and section
                  if (account.roleName == 'member') ...[
                    Divider(height: 1, color: AppColors.border(context)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                      child: Row(
                        children: [
                          Icon(Icons.school, color: AppColors.accent(context)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text.verbatim(
                                  account.grade == null
                                      ? tr(context, 'Not set')
                                      : '${tr(context, 'Grade')} ${account.grade} · ${account.section ?? ''}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.text(context),
                                    fontFamily: 'Geist',
                                  ),
                                ),
                                Text(
                                  'Your grade and section',
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.body(context),
                                      fontFamily: 'Geist'),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                                foregroundColor: AppColors.accent(context)),
                            onPressed: () => Navigator.push(
                                context, ClassSetupPage.route()),
                            child: const Text('Change'),
                          ),
                        ],
                      ),
                    ),
                  ],

                  Divider(height: 1, color: AppColors.border(context)),
                  InkWell(
                    onTap: _changePassword,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Row(
                        children: [
                          Icon(Icons.lock_reset,
                              color: AppColors.accent(context)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Change password',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text(context),
                                fontFamily: 'Geist',
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right,
                              color: AppColors.body(context)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // ---------------------------------------------- log out
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.soft(context),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                        color: AppColors.border(context), width: 1.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: logout,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.logout,
                        color: AppColors.accent(context), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Log out",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent(context),
                        fontFamily: 'Geist',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _deleteAccount,
                icon: const Icon(Icons.delete_forever,
                    size: 20, color: Color(0xFFB3261E)),
                label: const Text('Delete my account',
                    style: TextStyle(color: Color(0xFFB3261E))),
              ),
              SizedBox(
                  height: 48 + MediaQuery.of(context).viewPadding.bottom),
            ],
          ),
        );
      },
    );
  }
}
