import 'package:flutter/material.dart';

class TermsPrivacyScreen extends StatelessWidget {
  const TermsPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'SmartUni — Rules & Guidelines',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _section(context, 'Do\'s', [
            'Use your real Lead City University credentials only.',
            'Keep your feeding/transaction PIN private.',
            'Pay at registered campus restaurants through the app.',
            'Transfer funds only to students you know in person.',
            'Save only important documents in the app file vault.',
            'Scan social cards respectfully — ask before scanning.',
          ]),
          _section(context, 'Don\'ts', [
            'Do not share your login password or PIN with anyone.',
            'Do not attempt to exceed the ₦7,000 daily transfer limit.',
            'Do not use fake QR codes or manipulate payment sessions.',
            'Do not harass other students via the social card feature.',
            'Do not upload illegal, offensive, or copyrighted content.',
            'Do not impersonate staff, vendors, or other students.',
          ]),
          _section(context, 'School Personal Policy', [
            'SmartUni is an official Lead City University companion app.',
            'Your matric number, department, and level are used for announcements and academic routing.',
            'Wallet accreditation is for campus feeding services only.',
            'Misuse of the platform may be reported to university administration.',
            'The university reserves the right to suspend accounts involved in fraud.',
          ]),
          _section(context, 'Social Count Rank Colors', [
            '0 friends — Newbie',
            '1–4 friends — Explorer',
            '5–9 friends — Connector',
            '10–19 friends — Social Guru',
            '20+ friends — Legend',
            'Only ranks you have reached appear on your social slider.',
            'Tap the social count on home to view all friends.',
          ]),
          const SizedBox(height: 24),
          Text(
            'This page is for information only. By using SmartUni you agree to follow these guidelines and the university code of conduct.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title, List<String> items) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: theme.textTheme.bodyMedium),
                  Expanded(
                    child: Text(item, style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
