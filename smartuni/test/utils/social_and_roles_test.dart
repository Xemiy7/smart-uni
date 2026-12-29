import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartuni/services/social_service.dart';
import 'package:smartuni/utils/role_utils.dart';
import 'package:smartuni/utils/sender_display.dart';
import 'package:smartuni/utils/social_rank.dart';

void main() {
  group('social card QR', () {
    final card = {
      'id': 17,
      'username': 'Ada',
      'department': 'Computer Science',
      'matric_no': 'lcu/ug/22/23494',
      'level': '400',
      'social_count': '6',
    };

    test('a card QR code scans back to the same student id', () {
      final payload = SocialService.buildQrPayload(card);
      expect(SocialService.parseFriendIdFromQr(payload), 17);
    });

    test('the QR code carries the count and the matching rank', () {
      final decoded = jsonDecode(SocialService.buildQrPayload(card)) as Map;
      expect(decoded['type'], 'smartuni_social');
      expect(decoded['social_count'], 6);
      expect(decoded['social_rank'], 'Connector');
    });

    test('payment and transfer QR codes are not read as friend cards', () {
      final transfer = jsonEncode({'type': 'smartuni_transfer', 'session_id': 'abc', 'sender_id': 3});
      expect(SocialService.parseFriendIdFromQr(transfer), isNull);
    });

    test('garbage and incomplete codes are ignored', () {
      expect(SocialService.parseFriendIdFromQr('not json'), isNull);
      expect(SocialService.parseFriendIdFromQr('[1,2,3]'), isNull);
      expect(SocialService.parseFriendIdFromQr(jsonEncode({'type': 'smartuni_social'})), isNull);
      expect(SocialService.parseFriendIdFromQr(jsonEncode({'type': 'smartuni_social', 'user_id': 'x'})), isNull);
    });
  });

  group('SocialRank', () {
    final expected = {0: 'Newbie', 1: 'Explorer', 4: 'Explorer', 5: 'Connector', 10: 'Social Guru', 19: 'Social Guru', 20: 'Legend', 500: 'Legend'};
    expected.forEach((count, label) {
      test('$count connections is $label', () => expect(SocialRank.labelFor(count), label));
    });

    test('reachedMilestones lists every milestone up to the count', () {
      expect(SocialRank.reachedMilestones(10).map((m) => m.label), ['Newbie', 'Explorer', 'Connector', 'Social Guru']);
    });

    test('progress runs from 0 to 1 and stops at 50 connections', () {
      expect(SocialRank.progressFor(0), 0);
      expect(SocialRank.progressFor(25), 0.5);
      expect(SocialRank.progressFor(80), 1);
      expect(SocialRank.progressFor(-3), 0);
    });

    test('parseCount accepts strings and falls back to 0', () {
      expect(SocialRank.parseCount('12'), 12);
      expect(SocialRank.parseCount(null), 0);
      expect(SocialRank.parseCount('many'), 0);
    });
  });

  group('roles', () {
    test('admins and university admins do not use feeding credits', () {
      expect(isCampusAdmin(role: 'admin'), isTrue);
      expect(isCampusAdmin(role: 'staff', subRole: 'university_admin'), isTrue);
      expect(isCampusAdmin(role: 'staff', subRole: 'superadmin'), isTrue);
      expect(isCampusAdmin(role: 'staff', subRole: 'lecturer'), isFalse);
      expect(isCampusAdmin(role: 'student'), isFalse);
    });

    test('only admins and superadmins are super admins', () {
      expect(isSuperAdmin(role: 'ADMIN'), isTrue);
      expect(isSuperAdmin(role: 'staff', subRole: 'superadmin'), isTrue);
      expect(isSuperAdmin(role: 'staff', subRole: 'university_admin'), isFalse);
    });

    test('isStaffRole ignores case', () {
      expect(isStaffRole('Lecturer'), isTrue);
      expect(isStaffRole('student'), isFalse);
    });

    test('message senders get readable role names', () {
      expect(formatSenderRole(role: 'staff', subRole: 'university_admin'), 'University Admin');
      expect(formatSenderRole(role: 'staff'), 'Staff');
      expect(formatSenderRole(role: 'admin'), 'Administrator');
      expect(formatSenderRole(role: 'other', subRole: 'exam_officer'), 'Exam Officer');
      expect(formatSenderRole(), 'Campus');
    });

    test('a message without a sender name shows as SmartUni', () {
      expect(senderDisplayName({'sender_name': 'Dr. Bello'}), 'Dr. Bello');
      expect(senderDisplayName({'sender_name': '  '}), 'SmartUni');
      expect(senderDisplayName({}), 'SmartUni');
    });
  });
}
