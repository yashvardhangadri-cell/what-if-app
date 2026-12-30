import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const WhatIfApp());
}

class WhatIfApp extends StatelessWidget {
  const WhatIfApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WHAT IF?',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
        scaffoldBackgroundColor: const Color(0xfff3f6fc),
      ),
      home: const HomePage(),
    );
  }
}

class GeminiService {
  static const String _envApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model = 'gemini-helium';

  static String resolveApiKey(String? customApiKey) {
    final trimmed = customApiKey?.trim() ?? '';
    return trimmed.isNotEmpty ? trimmed : _envApiKey;
  }

  static Future<String> getSolution({
    required String category,
    required String problem,
    String? apiKeyOverride,
    http.Client? client,
  }) async {
    final apiKey = resolveApiKey(apiKeyOverride);
    if (apiKey.isEmpty) {
      throw Exception('API_KEY_MISSING');
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
    );

    final httpClient = client ?? http.Client();
    final shouldCloseClient = client == null;

    try {
      final response = await httpClient
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode({
              'system_instruction': {
                'parts': [
                  {
                    'text':
                        'You are a helpful problem-solving assistant for the "WHAT IF?" app. '
                        'Reply in the same language the user writes in (for example, Hindi or English). '
                        'Provide clear, practical, step-by-step solutions tailored to the selected category.',
                  },
                ],
              },
              'contents': [
                {
                  'parts': [
                    {
                      'text': 'Category: $category\nProblem: $problem',
                    },
                  ],
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        String message = 'API Error (${response.statusCode})';
        try {
          final errJson = jsonDecode(response.body);
          if (errJson is Map<String, dynamic> &&
              errJson['error'] is Map<String, dynamic> &&
              errJson['error']['message'] is String) {
            message = errJson['error']['message'] as String;
          }
        } catch (_) {}
        throw Exception(message);
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = data['candidates'];

      if (candidates is List && candidates.isNotEmpty) {
        final first = candidates[0];
        if (first is Map<String, dynamic> &&
            first['content'] is Map<String, dynamic>) {
          final parts = first['content']['parts'];
          if (parts is List) {
            final text = parts
                .whereType<Map<String, dynamic>>()
                .map((part) => part['text'])
                .whereType<String>()
                .join('\n')
                .trim();
            if (text.isNotEmpty) {
              return text;
            }
          }
        }
      }

      throw Exception('AI से कोई उत्तर प्राप्त नहीं हुआ। कृपया दोबारा प्रयास करें।');
    } finally {
      if (shouldCloseClient) {
        httpClient.close();
      }
    }
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController problemController = TextEditingController();

  String category = 'General';
  String? answer;
  String? errorMessage;
  String? inlineError;
  String? customApiKey;
  bool isLoading = false;
  bool isDemoResponse = false;

  final List<Map<String, String>> categories = const [
    {'name': 'General', 'label': '🌐 General'},
    {'name': 'Agriculture', 'label': '🌱 Agriculture'},
    {'name': 'Education', 'label': '📚 Education'},
    {'name': 'Technology', 'label': '💻 Technology'},
    {'name': 'Business', 'label': '💼 Business'},
    {'name': 'Home', 'label': '🏠 Home'},
    {'name': 'Health', 'label': '❤️ Health'},
  ];

  bool get _hasApiKey => GeminiService.resolveApiKey(customApiKey).isNotEmpty;

  Future<void> _openApiKeyDialog() async {
    final controller = TextEditingController(text: customApiKey ?? '');
    bool obscure = true;

    final result = await showDialog<String?>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Gemini API Key सेट करें'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'असली AI उत्तर पाने के लिए Google AI Studio से प्राप्त अपनी Gemini API Key डालें। यह केवल इस सत्र के लिए ऐप मेमोरी में रहती है।',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setDialogState(() {
                            obscure = !obscure;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text('रद्द करें'),
                ),
                if (customApiKey != null && customApiKey!.isNotEmpty)
                  TextButton(
                    onPressed: () => Navigator.pop(context, ''),
                    child: const Text('हटाएँ'),
                  ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, controller.text.trim()),
                  child: const Text('सहेजें'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    if (result == null || !mounted) return;
    setState(() {
      customApiKey = result.isEmpty ? null : result;
      errorMessage = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.isEmpty
              ? 'API Key हटा दी गई।'
              : 'Gemini API Key सेव हो गई। अब आप AI समाधान प्राप्त कर सकते हैं।',
        ),
      ),
    );
  }

  Future<void> findSolution() async {
    FocusScope.of(context).unfocus();
    final problem = problemController.text.trim();

    if (problem.length < 5) {
      setState(() {
        inlineError = 'कृपया अपनी समस्या कम से कम 5 अक्षरों में लिखें।';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please describe your problem.'),
        ),
      );
      return;
    }

    setState(() {
      inlineError = null;
      isLoading = true;
      answer = null;
      errorMessage = null;
      isDemoResponse = false;
    });

    if (!_hasApiKey) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        isDemoResponse = true;
        answer =
            'Your problem has been submitted successfully!\n\n'
            'Category: $category\n\n'
            'Problem: $problem\n\n'
            'असली AI उत्तर पाने के लिए ऊपर दिए गए Key (🔑) आइकन पर टैप करके अपनी Gemini API Key जोड़ें।';
      });
      return;
    }

    try {
      final result = await GeminiService.getSolution(
        category: category,
        problem: problem,
        apiKeyOverride: customApiKey,
      );

      if (!mounted) return;
      setState(() {
        answer = result;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        errorMessage =
            'अनुरोध का समय समाप्त हो गया। कृपया इंटरनेट जाँचकर दोबारा प्रयास करें।';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _copyAnswer() async {
    if (answer == null || answer!.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: answer!));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('समाधान कॉपी हो गया!')),
    );
  }

  @override
  void dispose() {
    problemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff101d35),
        foregroundColor: Colors.white,
        title: const Text(
          '🌍 WHAT IF?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Gemini API Key',
            icon: Icon(
              _hasApiKey ? Icons.key : Icons.key_off,
              color: _hasApiKey ? Colors.lightGreenAccent : Colors.white70,
            ),
            onPressed: _openApiKeyDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 15),
              const Text(
                'Think Global. Solve Everything.',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ask your question. Discover solutions.',
                style: TextStyle(color: Colors.grey, fontSize: 15),
              ),
              const SizedBox(height: 25),
              Card(
                elevation: 2,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'What is your problem?',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),
                      DropdownButtonFormField<String>(
                        key: ValueKey(category),
                        initialValue: category,
                        decoration: const InputDecoration(
                          labelText: 'Select Category',
                          border: OutlineInputBorder(),
                        ),
                        items: categories.map((item) {
                          return DropdownMenuItem<String>(
                            value: item['name'],
                            child: Text(item['name']!),
                          );
                        }).toList(),
                        onChanged: isLoading
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    category = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: problemController,
                        enabled: !isLoading,
                        maxLines: 5,
                        onChanged: (_) {
                          setState(() {
                            if (inlineError != null) {
                              inlineError = null;
                            }
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Describe your problem here...',
                          errorText: inlineError,
                          border: const OutlineInputBorder(),
                          suffixIcon: problemController.text.isNotEmpty &&
                                  !isLoading
                              ? IconButton(
                                  tooltip: 'Clear',
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    setState(() {
                                      problemController.clear();
                                      inlineError = null;
                                    });
                                  },
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isLoading ? null : findSolution,
                          icon: isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.search),
                          label: Text(
                            isLoading ? 'Finding Solution...' : 'Find Solution',
                            style: const TextStyle(fontSize: 17),
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.all(15),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (errorMessage != null)
                Card(
                  color: const Color(0xffffebee),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (answer != null)
                Card(
                  color: const Color(0xffe5efff),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isDemoResponse ? 'Your Result' : 'AI Solution',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Copy',
                              icon: const Icon(Icons.copy),
                              onPressed: _copyAnswer,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SelectableText(answer!),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              const Text(
                'Explore Categories',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories.map((item) {
                  final name = item['name']!;
                  return ChoiceChip(
                    label: Text(item['label']!),
                    selected: category == name,
                    onSelected: isLoading
                        ? null
                        : (_) {
                            setState(() {
                              category = name;
                            });
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 30),
              const Center(
                child: Text(
                  'WHAT IF? © 2026',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
