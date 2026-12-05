import 'dart:async';
import 'package:flutter/material.dart' hide Text;
import 'package:arise_application/core/widgets/flashing_logo.dart';
import 'package:arise_application/translations/translated_text.dart';
import 'package:arise_application/core/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arise_application/features/auth/services/auth_service.dart';
import 'package:arise_application/features/account/cubit/account_cubit.dart';

/// Shown instead of the app while a teacher account is waiting for approval
/// (or was declined). It checks again by itself every few seconds, and Home
/// opens as soon as the account is approved.
class PendingApprovalPage extends StatefulWidget {
  const PendingApprovalPage({super.key, required this.rejected});

  final bool rejected;

  @override
  State<PendingApprovalPage> createState() => _PendingApprovalPageState();
}

class _PendingApprovalPageState extends State<PendingApprovalPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) context.read<AccountCubit>().load();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    final rejected = widget.rejected;
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (rejected)
                  Icon(Icons.block, size: 72, color: accent)
                else
                  const SizedBox(height: 110, child: FlashingLogo(size: 90)),
                const SizedBox(height: 20),
                Text(
                  rejected ? 'Request declined' : 'Waiting for approval',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: accent,
                    fontFamily: 'Geist',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  rejected
                      ? 'Your teacher request was not approved. Please contact '
                          'your administrator.'
                      : 'Your teacher account needs to be approved before you can use the app. This page opens Home by itself once you are approved.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.body(context),
                    fontFamily: 'Geist',
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3C6E87),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => context.read<AccountCubit>().load(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Check again'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    AuthService().signOut();
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                  child: Text('Log out',
                      style: TextStyle(color: accent, fontFamily: 'Geist')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
