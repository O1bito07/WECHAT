import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wechat/main.dart';
import 'package:wechat/models/app_version_info.dart';
import 'package:wechat/models/chat_model.dart';
import 'package:wechat/models/message_model.dart';
import 'package:wechat/models/user_model.dart';
import 'package:wechat/screens/welcome_screen.dart';
import 'package:wechat/utils/date_formatter.dart';
import 'package:wechat/utils/theme_controller.dart';
import 'package:wechat/utils/validators.dart';
import 'package:wechat/widgets/message_bubble.dart';

void main() {
  group('AppVersionInfo', () {
    test('compares semantic versions and build numbers accurately', () {
      const info = AppVersionInfo(
        latestVersion: '1.1.0',
        latestBuildNumber: 2,
        minRequiredVersion: '1.0.0',
        isMandatory: false,
        releaseNotes: ['New features'],
        apkDownloadUrl: 'https://example.com/app.apk',
      );
      expect(info.isNewerThan('1.0.0', 1), isTrue);
      expect(info.isNewerThan('1.1.0', 1), isTrue);
      expect(info.isNewerThan('1.1.0', 2), isFalse);
      expect(info.isBelowMinimum('1.0.0'), isFalse);
      expect(info.isBelowMinimum('0.9.0'), isTrue);
    });
  });

  group('ChatModel', () {
    test('buildChatId is deterministic regardless of UID order', () {
      expect(
        ChatModel.buildChatId('uid_b', 'uid_a'),
        equals(ChatModel.buildChatId('uid_a', 'uid_b')),
      );
      expect(ChatModel.buildChatId('uid_b', 'uid_a'), equals('uid_a_uid_b'));
    });

    test('otherParticipantId returns peer UID', () {
      const chat = ChatModel(
        chatId: 'uid_a_uid_b',
        participants: ['uid_a', 'uid_b'],
        lastMessage: 'Hello',
      );
      expect(chat.otherParticipantId('uid_a'), equals('uid_b'));
      expect(chat.otherParticipantId('uid_b'), equals('uid_a'));
    });
  });

  group('UserModel & MessageModel', () {
    test('UserModel computes initials and deserializes safely', () {
      final user = UserModel.fromMap({
        'uid': 'u1',
        'name': 'Ada Lovelace',
        'email': 'ada@example.com',
        'photoURL': '',
      });
      expect(user.initials, equals('AL'));
      expect(user.createdAt, isNull);
    });

    test('MessageModel handles pending null timestamp gracefully', () {
      final msg = MessageModel.fromMap(
        {
          'senderId': 'u1',
          'receiverId': 'u2',
          'message': 'Hi there!',
          'messageType': 'text',
        },
        documentId: 'm1',
      );
      expect(msg.id, equals('m1'));
      expect(msg.timestamp, isNull);
      expect(msg.message, equals('Hi there!'));
    });
  });

  group('Validators', () {
    test('validates username with and without @ prefix', () {
      expect(Validators.normalizeUsername(' @adi_123 '), equals('adi_123'));
      expect(Validators.validateUsername(''), isNotNull);
      expect(Validators.validateUsername('abc'), isNotNull);
      expect(Validators.validateUsername('bad-name'), isNotNull);
      expect(Validators.validateUsername('adi_123'), isNull);
      expect(Validators.validateUsername('@developer_99'), isNull);
    });

    test('validates name, email, password, confirmPassword, and photoURL', () {
      expect(Validators.validateName(''), isNotNull);
      expect(Validators.validateName('A'), isNotNull);
      expect(Validators.validateName('Alex Johnson'), isNull);

      expect(Validators.validateEmail('invalid'), isNotNull);
      expect(Validators.validateEmail('alex@example.com'), isNull);

      expect(Validators.validatePassword('12345'), isNotNull);
      expect(Validators.validatePassword('123456'), isNull);

      expect(
        Validators.validateConfirmPassword('123457', '123456'),
        isNotNull,
      );
      expect(
        Validators.validateConfirmPassword('123456', '123456'),
        isNull,
      );

      expect(Validators.validateOptionalPhotoUrl(''), isNull);
      expect(Validators.validateOptionalPhotoUrl('ftp://bad.url'), isNotNull);
      expect(
        Validators.validateOptionalPhotoUrl('https://example.com/a.png'),
        isNull,
      );
    });
  });

  group('DateFormatter', () {
    test('formats chat list dates for today and yesterday', () {
      final now = DateTime(2026, 12, 6, 14, 30);
      final todayMsg = DateTime(2026, 12, 6, 9, 5);
      final yesterdayMsg = DateTime(2026, 12, 5, 20, 0);

      expect(
        DateFormatter.formatChatListTime(todayMsg, now: now),
        equals('9:05 AM'),
      );
      expect(
        DateFormatter.formatChatListTime(yesterdayMsg, now: now),
        equals('Yesterday'),
      );
      expect(DateFormatter.formatDayHeader(todayMsg, now: now), equals('Today'));
    });
  });

  group('Widgets & ThemeController', () {
    testWidgets('WelcomeScreen renders WECHAT branding and auth buttons', (
      WidgetTester tester,
    ) async {
      final themeController = ThemeController();
      await tester.pumpWidget(
        ConvoApp(
          themeController: themeController,
          homeOverride: const WelcomeScreen(),
        ),
      );

      expect(find.textContaining('Convo'), findsWidgets);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);

      themeController.toggleDarkMode(true);
      await tester.pump();
      expect(themeController.isDarkMode, isTrue);
    });

    testWidgets('MessageBubble differentiates sent vs received alignment', (
      WidgetTester tester,
    ) async {
      final now = DateTime(2026, 12, 6, 10, 15);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                MessageBubble(
                  message: MessageModel(
                    id: '1',
                    senderId: 'me',
                    receiverId: 'peer',
                    message: 'Sent message',
                    timestamp: now,
                  ),
                  isMe: true,
                ),
                MessageBubble(
                  message: MessageModel(
                    id: '2',
                    senderId: 'peer',
                    receiverId: 'me',
                    message: 'Received message',
                    timestamp: now,
                  ),
                  isMe: false,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Sent message'), findsOneWidget);
      expect(find.text('Received message'), findsOneWidget);
      expect(find.byIcon(Icons.done_all_rounded), findsOneWidget);

      final aligns = tester.widgetList<Align>(find.byType(Align)).toList();
      expect(aligns[0].alignment, equals(Alignment.centerRight));
      expect(aligns[1].alignment, equals(Alignment.centerLeft));
    });
  });
}
