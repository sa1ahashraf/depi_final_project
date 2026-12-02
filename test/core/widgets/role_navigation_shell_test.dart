import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/widgets/navigation/role_navigation_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('customer tabs keep home in the center and show unread count', (
    tester,
  ) async {
    var selectedIndex = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: RoleBottomNavigationBar(
            role: UserRole.customer,
            currentIndex: 1,
            unreadConversationCount: 4,
            onTap: (index) => selectedIndex = index,
          ),
        ),
      ),
    );

    final navigationBar = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    expect(navigationBar.items.map((item) => item.label), [
      'حسابي',
      'الرئيسية',
      'المحادثات',
    ]);
    expect(navigationBar.currentIndex, 1);
    expect(find.text('4'), findsOneWidget);

    await tester.tap(find.text('المحادثات'));
    expect(selectedIndex, 2);
  });

  testWidgets('pharmacy tabs use dashboard label and hide empty badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: RoleBottomNavigationBar(
            role: UserRole.pharmacy,
            currentIndex: 1,
            unreadConversationCount: 0,
            onTap: (_) {},
          ),
        ),
      ),
    );

    final navigationBar = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    expect(navigationBar.items.map((item) => item.label), [
      'حسابي',
      'لوحة التحكم',
      'المحادثات',
    ]);
    expect(navigationBar.currentIndex, 1);
    expect(find.text('0'), findsNothing);
  });
}
