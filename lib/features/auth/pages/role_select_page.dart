import 'package:flutter/material.dart' hide Text;
import 'package:arise_application/translations/translated_text.dart';
import 'package:arise_application/core/theme/app_colors.dart';
import 'package:arise_application/features/auth/pages/register_page.dart';

/// Shown before registration: teacher (needs approval) or student.
class RoleSelectPage extends StatelessWidget {
  const RoleSelectPage({super.key});

  static const _blue = Color(0xFF3C6E87);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      // starts at the very top so the logos sit exactly where they do on Login
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: _blue),
      ),
      body: Center(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          children: [
            const SizedBox(height: 36),
            Center(
              child: Image.asset("assets/icons/icon.png", width: 100, height: 100),
            ),
            Center(
              child: Image.asset("assets/logo.png",
                  width: 225, height: 60, fit: BoxFit.contain),
            ),
            const SizedBox(height: 16),
            const Text(
              'Welcome! Tell us who you are',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _blue,
                fontFamily: 'Geist',
              ),
            ),
            const SizedBox(height: 28),
            _RoleBanner(
              title: 'Teacher',
              description:
                  'Take attendance, run drills and use the chat. Needs approval first.',
              icon: Icons.cast_for_education,
              pictureOnLeft: true,
              onTap: () => Navigator.push(
                context,
                RegisterPage.route(isTeacher: true),
              ),
            ),
            const SizedBox(height: 14),
            _RoleBanner(
              title: 'Student',
              description:
                  'View the evacuation map and guidelines, and manage your profile.',
              icon: Icons.school,
              pictureOnLeft: false,
              onTap: () => Navigator.push(
                context,
                RegisterPage.route(),
              ),
            ),
            const SizedBox(height: 16),
            // directly under the student button
            SizedBox(
              height: 52,
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accent(context),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Already have an account?',
                  style: TextStyle(
                      fontSize: 16,
                      color: AppColors.accent(context),
                      fontFamily: 'Geist'),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// A big solid button: a picture that pokes out above the top edge on one
/// side, and the title with a short description on the other. A thin outline
/// sits around it, and the two buttons alternate sides.
class _RoleBanner extends StatelessWidget {
  const _RoleBanner({
    required this.title,
    required this.description,
    required this.icon,
    required this.pictureOnLeft,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool pictureOnLeft;
  final VoidCallback onTap;

  static const _blue = Color(0xFF3C6E87);

  @override
  Widget build(BuildContext context) {
    final picture = SizedBox(
      width: 104,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            bottom: 10,
            child: Container(
              width: 96,
              height: 146,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(48), bottom: Radius.circular(18)),
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: Align(
                alignment: const Alignment(0, -0.35),
                child: Icon(icon, color: Colors.white, size: 58),
              ),
            ),
          ),
        ],
      ),
    );
    final label = Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    fontFamily: 'Geist')),
            const SizedBox(height: 4),
            Text(description,
                style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: Color(0xFFE6F2F7),
                    fontFamily: 'Geist')),
          ],
        ),
      ),
    );

    return Padding(
      // room for the picture to stick out above the button
      padding: const EdgeInsets.only(top: 26),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.accent(context), width: 1.5),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Container(
            height: 132,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: _blue,
              borderRadius: BorderRadius.circular(26),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4)),
              ],
            ),
            child: Row(
              children: pictureOnLeft ? [picture, label] : [label, picture],
            ),
          ),
        ),
      ),
    );
  }
}
