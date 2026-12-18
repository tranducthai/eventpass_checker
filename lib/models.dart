typedef J = Map<String, dynamic>;

J asJ(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
DateTime? toDate(dynamic v) => v is String && v.isNotEmpty ? DateTime.tryParse(v)?.toLocal() : null;

String _two(int n) => n.toString().padLeft(2, '0');
const _weekdays = ['Th 2', 'Th 3', 'Th 4', 'Th 5', 'Th 6', 'Th 7', 'CN'];

/// "20:00 Th 7, 07/11/2026"
String formatDateTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)} ${_weekdays[d.weekday - 1]}, ${_two(d.day)}/${_two(d.month)}/${d.year}';

/// "#1a2b3c4d"
String shortId(String id) => '#${id.length > 8 ? id.substring(0, 8) : id}';

/// What the gate decides on after a scan: the ticket's state, its event (read from the signed QR by
/// ticket-service) and its holder.
class ScanLookup {
  final String ticketId, status, nationalId, eventTitle;
  final DateTime? checkedInAt, eventStart;
  final String? venue, fullName, email, phone, avatarUrl, dateOfBirth;

  /// The holder's past check-ins.
  final List<CheckedTicket> history;

  ScanLookup(J j)
      : ticketId = j['ticketId'] ?? '',
        status = j['status'] ?? '',
        nationalId = j['nationalId'] ?? '',
        checkedInAt = toDate(j['checkedInAt']),
        eventTitle = asJ(j['event'])['title'] ?? 'Sự kiện',
        eventStart = toDate(asJ(j['event'])['startTime']),
        venue = asJ(j['event'])['venueName'] as String?,
        fullName = asJ(j['account'])['fullName'] as String?,
        email = asJ(j['account'])['email'] as String?,
        phone = asJ(j['account'])['phone'] as String?,
        avatarUrl = asJ(j['account'])['avatarUrl'] as String?,
        dateOfBirth = asJ(j['account'])['dateOfBirth'] as String?,
        history = [for (final h in (j['history'] as List?) ?? const []) CheckedTicket(asJ(h))];

  bool get usable => status == 'ISSUED';

  /// "1999-04-30T…" -> "30/04/1999"
  String? get birthday {
    final d = dateOfBirth;
    return d == null || d.length < 10 ? null : d.substring(0, 10).split('-').reversed.join('/');
  }
}

/// One admitted ticket: the holder's history (ticketId) or this account's own list (id).
class CheckedTicket {
  final String id, eventId;
  final DateTime? at;
  CheckedTicket(J j)
      : id = j['ticketId'] ?? j['id'] ?? '',
        eventId = j['eventId'] ?? '',
        at = toDate(j['checkedInAt']);
}
