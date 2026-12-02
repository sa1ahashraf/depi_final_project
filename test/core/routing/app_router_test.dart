import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('customer and pharmacy tab routes retain role-specific paths', () {
    final router = AppRouter.router;

    expect(router.namedLocation('customer-home'), '/customer');
    expect(router.namedLocation('medical-conversations'), '/chats');
    expect(router.namedLocation('pharmacy-home'), '/pharmacy');
    expect(router.namedLocation('pharmacy-conversations'), '/pharmacy/chats');
    expect(
      router.namedLocation(
        'pharmacy-conversation-details',
        pathParameters: {'chatId': 'chat-1'},
      ),
      '/pharmacy/chats/chat-1',
    );
  });
}
