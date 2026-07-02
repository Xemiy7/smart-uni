import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';

class FeedingMenuScreen extends StatefulWidget {
  const FeedingMenuScreen({super.key});

  @override
  State<FeedingMenuScreen> createState() => _FeedingMenuScreenState();
}

class _FeedingMenuScreenState extends State<FeedingMenuScreen> {
  final List<Map<String, String>> _menuItems = [
    {
      'title': 'Jollof rice & chicken',
      'subtitle': 'Lunch special',
      'price': '₦1,500',
    },
    {
      'title': 'Yam and egg sauce',
      'subtitle': 'Breakfast set',
      'price': '₦900',
    },
    {
      'title': 'Spaghetti bolognese',
      'subtitle': 'Dinner bundle',
      'price': '₦1,300',
    },
    {'title': 'Bean porridge', 'subtitle': 'Healthy choice', 'price': '₦700'},
    {'title': 'Plantain and stew', 'subtitle': 'Snack pack', 'price': '₦650'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Feeding Menu'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Today’s campus menu', style: AppTextStyles.heading),
              const SizedBox(height: 10),
              Text(
                'Browse available meals and pay from your wallet when you are ready.',
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.separated(
                  itemCount: _menuItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final item = _menuItems[index];
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withOpacity(0.05),
                            blurRadius: 18,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.restaurant,
                              color: AppColors.primary,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['title'] ?? '',
                                  style: AppTextStyles.subheading,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item['subtitle'] ?? '',
                                  style: AppTextStyles.body,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                item['price'] ?? '',
                                style: AppTextStyles.subheading.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 36,
                                child: OutlinedButton(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Selected ${item['title']}',
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Order',
                                    style: AppTextStyles.subheading.copyWith(
                                      color: AppColors.primary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
