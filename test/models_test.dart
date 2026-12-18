import 'package:eventpass_checker/api.dart';
import 'package:eventpass_checker/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a scanned ticket', () {
    final s = ScanLookup({
      'ticketId': '1a2b3c4d-0000',
      'status': 'ISSUED',
      'checkedInAt': null,
      'nationalId': '079099001234',
      'event': {'id': 'e1', 'title': 'Đêm nhạc', 'startTime': '2026-11-07T13:00:00.000Z', 'venueName': 'Nhà hát'},
      'account': {'fullName': 'Nguyễn Văn A', 'dateOfBirth': '1999-04-30'},
      'history': [
        {'ticketId': 't0', 'eventId': 'e0', 'checkedInAt': '2026-10-01T12:00:00.000Z'},
      ],
    });
    expect(s.usable, isTrue);
    expect(s.birthday, '30/04/1999');
    expect(s.phone, isNull);
    expect(s.history.single.eventId, 'e0');
    expect(shortId(s.ticketId), '#1a2b3c4d');
  });

  test('a ticket without an account or event still opens', () {
    final s = ScanLookup({'ticketId': 't', 'status': 'USED', 'account': null});
    expect(s.usable, isFalse);
    expect(s.eventTitle, 'Sự kiện');
    expect(s.history, isEmpty);
  });

  test('no signal never looks like a bad ticket', () {
    expect(errorText(ApiException(400, {'message': 'Vé không hợp lệ'}), 'x'), 'Vé không hợp lệ');
    expect(errorText(ApiException(400, {'message': ['a', 'b']}), 'x'), 'a, b');
    expect(errorText(Exception('socket'), 'x'), contains('Không kết nối'));
  });
}
