import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/certification.dart';
import 'package:myportofolio_mobile/screens/certification_detail_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:myportofolio_mobile/screens/certification_form.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

class CertificationListScreen extends StatefulWidget {
  const CertificationListScreen({super.key});

  @override
  State<CertificationListScreen> createState() =>
      _CertificationListScreenState();
}

class _CertificationListScreenState extends State<CertificationListScreen> {
  late Future<List<Certification>> _certificationsFuture;

  @override
  void initState() {
    super.initState();
    _certificationsFuture = context.read<ApiClient>().getCertifications();
  }

  Future<void> _reload() async {
    final future = context.read<ApiClient>().getCertifications();
    setState(() {
      _certificationsFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // FutureBuilder menampilkan pesan kesalahan dan tombol coba lagi.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Sertifikasi'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah Sertifikasi',
        onPressed: () async {
          if (!await ensureLoggedIn(context) || !context.mounted) return;
          Navigator.pushReplacement<void, void>(
            context,
            MaterialPageRoute(builder: (_) => const CertificationFormPage()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Certification>>(
        future: _certificationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      apiErrorMessage(snapshot.error!),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          final certifications = snapshot.data ?? const <Certification>[];
          return RefreshIndicator(
            onRefresh: _reload,
            child: certifications.isEmpty
                ? LayoutBuilder(
                    builder: (_, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: constraints.maxHeight,
                        child: const Center(
                          child: Text('Belum ada sertifikasi.'),
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: certifications.length,
                    itemBuilder: (context, index) {
                      final certification = certifications[index];
                      return Card(
                        child: ListTile(
                          title: Text(certification.name),
                          subtitle: Text(
                            certification.issuer,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CertificationDetailScreen(
                                certification: certification,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
