import 'package:flutter/material.dart';
import '../widgets/glass_container.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GlassContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Privacy Policy',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Last updated: ${DateTime.now().toLocal().toString().split(' ')[0]}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                    ),
                    const SizedBox(height: 24),

                    _buildSection(
                      context,
                      'Information We Collect',
                      'SafePocket stores your credit card information locally on your device. We do not collect, transmit, or store any personal or financial information on external servers.',
                    ),

                    _buildSection(
                      context,
                      'How We Use Information',
                      'The information you store in SafePocket is used solely to provide you with secure access to your credit card details on your device. No data is shared with third parties.',
                    ),

                    _buildSection(
                      context,
                      'Data Security',
                      'Your data is encrypted using industry-standard encryption methods and stored securely on your device using Flutter Secure Storage. Only you have access to your information.',
                    ),

                    _buildSection(
                      context,
                      'Data Storage',
                      'All your credit card information is stored locally on your device. We do not use cloud storage or external databases to store your sensitive information.',
                    ),

                    _buildSection(
                      context,
                      'Contact Us',
                      'If you have any questions about this Privacy Policy, please contact us at support@safepocket.app',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }
}