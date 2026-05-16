import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/share_handler_service.dart';
import '../widgets/verification_result_widget.dart';
import '../widgets/deepfake_result_widget.dart';

class VerificationScreen extends StatefulWidget {
  final SharedContentType contentType;
  final String? content;
  final String? filePath;

  const VerificationScreen({
    super.key,
    required this.contentType,
    this.content,
    this.filePath,
  });

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool _isLoading = true;
  VerificationResult? _verificationResult;
  DeepfakeResult? _deepfakeResult;
  String? _error;

  @override
  void initState() {
    super.initState();
    _performVerification();
  }

  Future<void> _performVerification() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final token = auth.token;

    if (token == null) {
      setState(() {
        _error = 'Not authenticated';
        _isLoading = false;
      });
      return;
    }

    try {
      switch (widget.contentType) {
        case SharedContentType.text:
          final result = await ApiService.verifyText(token, widget.content!);
          setState(() {
            _verificationResult = result;
            _isLoading = false;
          });
          break;

        case SharedContentType.url:
          final result = await ApiService.verifyUrl(token, widget.content!);
          setState(() {
            _verificationResult = result;
            _isLoading = false;
          });
          break;

        case SharedContentType.image:
        case SharedContentType.videoFakeNews:
          final file = File(widget.filePath!);
          final result = await ApiService.verifyFile(token, file);
          setState(() {
            _verificationResult = result;
            _isLoading = false;
          });
          break;

        case SharedContentType.videoDeepfake:
          final file = File(widget.filePath!);
          final result = await ApiService.verifyDeepfake(token, file);
          setState(() {
            _deepfakeResult = result;
            _isLoading = false;
          });
          break;
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _getContentTypeLabel() {
    switch (widget.contentType) {
      case SharedContentType.text:
        return 'Text';
      case SharedContentType.url:
        return 'URL';
      case SharedContentType.image:
        return 'Image';
      case SharedContentType.videoFakeNews:
        return 'Video (Fake News)';
      case SharedContentType.videoDeepfake:
        return 'Video (Deepfake)';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Verifying ${_getContentTypeLabel()}'),
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Analyzing content...',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This may take a few moments',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Verification Failed',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  child: widget.contentType == SharedContentType.videoDeepfake
                      ? DeepfakeResultWidget(result: _deepfakeResult!)
                      : VerificationResultWidget(result: _verificationResult!),
                ),
    );
  }
}