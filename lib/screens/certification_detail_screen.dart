import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/certification.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';

class CertificationDetailScreen extends StatelessWidget {
  const CertificationDetailScreen({required this.certification, super.key});

  final Certification certification;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Sertifikasi'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                certification.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Text('ID: ${certification.id}'),
              const SizedBox(height: 8),
              Text('Penerbit: ${certification.issuer}'),
              const SizedBox(height: 8),
              SelectableText('URL Kredensial: ${certification.credentialUrl}'),
            ],
          ),
        ),
      ),
    );
  }
}
