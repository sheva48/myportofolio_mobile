import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/certification.dart';
import 'package:myportofolio_mobile/screens/certification_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

class CertificationFormPage extends StatefulWidget {
  const CertificationFormPage({super.key});

  @override
  State<CertificationFormPage> createState() => _CertificationFormPageState();
}

class _CertificationFormPageState extends State<CertificationFormPage> {
  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _issuer = '';
  String _credentialUrl = '';
  bool _isSubmitting = false;

  String? _validateText(String? value, String label, int maxLength) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$label wajib diisi.';
    if (text.length > maxLength) {
      return '$label maksimal $maxLength karakter.';
    }
    return null;
  }

  String? _validateUrl(String? value) {
    final error = _validateText(value, 'URL kredensial', 2000);
    if (error != null) return error;
    final text = value!.trim();
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        RegExp(r'\s').hasMatch(text)) {
      return 'Masukkan URL http:// atau https:// yang valid.';
    }
    return null;
  }

  Future<void> _submitForm() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);
    try {
      if (!await ensureLoggedIn(context) || !mounted) return;
      final token = context.read<AuthState>().token;
      if (token == null) return;
      final saved = await context.read<ApiClient>().createCertification(
        Certification(
          name: _name,
          issuer: _issuer,
          credentialUrl: _credentialUrl,
        ),
        token: token,
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final openList = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('Sertifikasi berhasil disimpan!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nama Sertifikasi: ${saved.name}'),
              const SizedBox(height: 8),
              Text('Penerbit: ${saved.issuer}'),
              const SizedBox(height: 8),
              Text('URL Kredensial: ${saved.credentialUrl}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Tutup'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Lihat Daftar'),
            ),
          ],
        ),
      );
      if (openList == true && mounted) {
        Navigator.pushReplacement<void, void>(
          context,
          MaterialPageRoute(builder: (_) => const CertificationListScreen()),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
      if (error is ApiException && error.statusCode == 401) {
        context.read<AuthState>().clearSession();
        await ensureLoggedIn(context);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Sertifikasi'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Nama Sertifikasi',
                    errorMaxLines: 3,
                    hintText: 'Contoh: Flutter Development',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      _validateText(value, 'Nama sertifikasi', 100),
                  onSaved: (value) => _name = value!.trim(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Penerbit',
                    errorMaxLines: 3,
                    hintText: 'Nama lembaga penerbit sertifikasi',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) => _validateText(value, 'Penerbit', 100),
                  onSaved: (value) => _issuer = value!.trim(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'URL Kredensial',
                    errorMaxLines: 3,
                    hintText: 'https://example.com/sertifikat',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  validator: _validateUrl,
                  onSaved: (value) => _credentialUrl = value!.trim(),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _isSubmitting ? null : _submitForm,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
