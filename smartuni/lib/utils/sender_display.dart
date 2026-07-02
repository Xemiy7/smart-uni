String formatSenderRole({
  String? role,
  String? subRole,
}) {
  final sub = (subRole ?? '').toLowerCase().trim();
  switch (sub) {
    case 'lecturer':
      return 'Lecturer';
    case 'university_admin':
      return 'University Admin';
    case 'superadmin':
      return 'Super Admin';
    case 'vendor':
      return 'Vendor';
  }

  final r = (role ?? '').toLowerCase().trim();
  switch (r) {
    case 'staff':
      return 'Staff';
    case 'admin':
      return 'Administrator';
    case 'student':
      return 'Student';
    case 'vendor':
      return 'Vendor';
    default:
      return sub.isNotEmpty
          ? sub.replaceAll('_', ' ').split(' ').map(_titleWord).join(' ')
          : 'Campus';
  }
}

String _titleWord(String word) {
  if (word.isEmpty) return word;
  return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
}

String senderDisplayName(Map<String, dynamic> message) {
  return message['sender_name']?.toString().trim().isNotEmpty == true
      ? message['sender_name'].toString()
      : 'SmartUni';
}
