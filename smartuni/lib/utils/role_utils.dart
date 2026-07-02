/// Staff roles that use the admin console.
const Set<String> staffRoles = {'admin', 'superadmin', 'lecturer'};

bool isStaffRole(String role) => staffRoles.contains(role.toLowerCase());

/// Campus admins manage the system and do not use feeding credits.
bool isCampusAdmin({String? role, String? subRole}) {
  if ((role ?? '').toLowerCase() == 'admin') return true;
  final sub = (subRole ?? '').toLowerCase();
  return sub == 'university_admin' || sub == 'superadmin';
}

bool isSuperAdmin({String? role, String? subRole}) {
  if ((role ?? '').toLowerCase() == 'admin') return true;
  return (subRole ?? '').toLowerCase() == 'superadmin';
}
