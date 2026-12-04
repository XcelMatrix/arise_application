import 'package:flutter/material.dart' hide Text;
import 'package:arise_application/core/widgets/resource_card.dart';
import 'package:arise_application/features/announcements/widgets/announcements_section.dart';
import 'package:arise_application/core/widgets/back_or_logo.dart';
import 'package:arise_application/core/widgets/flashing_logo.dart';
import 'package:arise_application/translations/translated_text.dart';
import 'package:arise_application/core/widgets/app_drawer.dart';
import 'package:arise_application/features/account/widgets/profile_menu_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arise_application/features/account/cubit/account_cubit.dart';
import 'package:arise_application/features/auth/pages/pending_approval_page.dart';
import 'package:arise_application/features/attendance/pages/attendance_page.dart';
import 'package:arise_application/features/console/pages/timed_console_page.dart';
import 'package:arise_application/features/resources/pages/disaster_resources_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (context) => const HomePage());
  }

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    context.read<AccountCubit>().load();
  }

  /// True if the signed-in account's rank allows this feature.
  /// (The database enforces the same rule with RLS; this is just the UI side.)
  bool _allowed(String feature) =>
      context.read<AccountCubit>().state.canAccess(feature);

  void _denied() {
    final loaded = context.read<AccountCubit>().state.loaded;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(loaded
          ? "Your account level doesn't have access to this."
          : "Checking your account, try again in a moment."),
    ));
  }

  void _onItemTapped(int index) {
    if (index == _currentIndex) return;

    switch (index) {
      case 0:
        break;
      case 1:
        if (!_allowed(Feature.attendance)) return _denied();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AttendancePage()),
        );
        break;
      case 2:
        if (!_allowed(Feature.timedConsole)) return _denied();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const TimedConsolePage()),
        );
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DisasterResourcesPage()),
        );
        break;
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountCubit, AccountState>(
      builder: (context, account) {
        // wait until we know the account's role / approval status
        if (!account.loaded) {
          return const Scaffold(
            body: FlashingLogo(),
          );
        }
        // teacher accounts stay locked until approved
        if (account.isTeacherPending) {
          return PendingApprovalPage(
            rejected: account.teacherRequestStatus == 'rejected',
          );
        }

        final canAttendance = account.canAccess(Feature.attendance);
        final canConsole = account.canAccess(Feature.timedConsole);
        // student-locked tabs and cards are hidden, not just greyed out
        final visible = <int>[0, if (canAttendance) 1, if (canConsole) 2, 3];

        return Scaffold(
          endDrawer: const AppDrawer(),
          appBar: AppBar(

            // ARISE white logo
            leading: const BackOrLogo(),
            backgroundColor: Color(0xFF3C6E87),

            // Page title
            title: const Text("Home"),
            titleTextStyle: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFamily: 'Geist'
            ),
            centerTitle: true,

            // Profile button (shows your picture if you have one)
            actions: <Widget>[
          const ProfileMenuButton()
            ]
          ),
          body: Center(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              children: [
                const AnnouncementsSection(),
                const SizedBox(height: 8),

                // go to the disaster resources
                ResourceCard(
                  title: "Disaster Resources",
                  description: "Guidelines, contacts and evacuation plans.",
                  icon: Icons.health_and_safety,
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (context) => const DisasterResourcesPage()
                  )),
                ),

                if (canAttendance) ...[
                const SizedBox(height: 26),
                ResourceCard(
                  title: "Attendance Report",
                  description: "Take attendance and send your reports.",
                  icon: Icons.assignment_turned_in,
                  onTap: () {
                    if (!_allowed(Feature.attendance)) return _denied();
                    Navigator.push(context, MaterialPageRoute(
                      builder: (context) => const AttendancePage()
                    ));
                  },
                ),
                ],

                if (canConsole) ...[
                const SizedBox(height: 26),
                ResourceCard(
                  title: "Console",
                  description: "Run drills and follow them live.",
                  icon: Icons.terminal,
                  onTap: () {
                    if (!_allowed(Feature.timedConsole)) return _denied();
                    Navigator.push(context, MaterialPageRoute(
                      builder: (context) => const TimedConsolePage()
                    ));
                  },
                ),
                ],
                const SizedBox(height: 20),
              ],
            )
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: visible.indexOf(_currentIndex),
            onTap: (i) => _onItemTapped(visible[i]),
            type: BottomNavigationBarType.fixed,
            backgroundColor: const Color(0xFF3C6E87),
            selectedItemColor: Colors.white,
            unselectedItemColor: const Color(0xFFACACAC),
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontFamily: 'Geist',
              fontSize: 12,
            ),
            unselectedLabelStyle: const TextStyle(
              fontFamily: 'Geist',
              fontSize: 11,
            ),
            items: [
              BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: tr(context, 'Home'),
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.assignment_turned_in),
                label: tr(context, 'Attendance'),
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.terminal),
                label: tr(context, 'Console'),
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.health_and_safety),
                label: tr(context, 'Resources'),
              ),
            ]
                .asMap()
                .entries
                .where((e) => visible.contains(e.key))
                .map((e) => e.value)
                .toList(),
          ),
        );
      },
    );
  }
}
