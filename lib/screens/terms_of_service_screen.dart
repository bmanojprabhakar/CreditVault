import 'package:flutter/material.dart';
import '../widgets/glass_container.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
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
                      'Terms of Service',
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
                      'Acceptance of Terms',
                      'By downloading and using SafePocket, you agree to be bound by these Terms of Service and our Privacy Policy.',
                    ),

                    _buildSection(
                      context,
                      'Use of the App',
                      'SafePocket is designed for personal use to securely store your credit card information on your device. You agree to use the app responsibly and in accordance with all applicable laws.',
                    ),

                    _buildSection(
                      context,
                      'Data Responsibility',
                      'You are solely responsible for the accuracy and security of the information you store in SafePocket. We recommend keeping backups of important information.',
                    ),

                    _buildSection(
                      context,
                      'Prohibited Uses',
                      'You may not use SafePocket for any illegal activities, to store information that does not belong to you, or to circumvent any security measures.',
                    ),

                    _buildSection(
                      context,
                      'Disclaimer',
                      'SafePocket is provided "as is" without warranties of any kind. While we strive to provide a secure and reliable service, we cannot guarantee uninterrupted or error-free operation.',
                    ),

                    _buildSection(
                      context,
                      'Limitation of Liability',
                      'In no event shall SafePocket be liable for any indirect, incidental, special, or consequential damages arising from the use of the app.',
                    ),

                    _buildSection(
                      context,
                      'Contact Information',
                      'For questions about these Terms of Service, please contact us at support@safepocket.app',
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