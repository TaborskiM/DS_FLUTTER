// lib/screens/chat/eco_assistant_chatbot_page.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class EcoAssistantChatbotPage extends StatefulWidget {
  const EcoAssistantChatbotPage({Key? key}) : super(key: key);

  @override
  State<EcoAssistantChatbotPage> createState() => _EcoAssistantChatbotPageState();
}

class _EcoAssistantChatbotPageState extends State<EcoAssistantChatbotPage> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _serverController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = false;
  StreamSubscription<String>? _subscription;

  String _serverUrl = "http://10.0.2.2:8000"; // default for Android emulator

  @override
  void initState() {
    super.initState();
    _loadServerUrl();
    _loadChatHistory();
  }

  // ------------------------------------------
  // LOAD & SAVE CHAT HISTORY (Option B)
  // ------------------------------------------

  Future<void> _loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString("chat_history");

    if (data != null) {
      setState(() {
        final List<dynamic> decoded = jsonDecode(data);
        for (var msg in decoded) {
          _messages.add({
            "role": msg["role"],
            "content": msg["content"],
          });
        }
      });

      // Scroll after loading
      Future.delayed(const Duration(milliseconds: 300), _scrollToBottom);
    }
  }

  Future<void> _saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("chat_history", jsonEncode(_messages));
  }

  void _addMessage(String role, String content) {
    setState(() {
      _messages.add({"role": role, "content": content});
    });
    _saveChatHistory();
    _scrollToBottom();
  }

  // ------------------------------------------

  Future<void> _loadServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _serverUrl = prefs.getString("server_url") ?? _serverUrl;
      _serverController.text = _serverUrl;
    });
  }

  Future<void> _saveServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("server_url", url);
  }

  Future<void> sendMessage() async {
    if (_controller.text.isEmpty) return;

    String userMessage = _controller.text;
    _controller.clear();

    // Save user message
    _addMessage("user", userMessage);

    // Create empty assistant placeholder for streaming
    _messages.add({"role": "assistant", "content": ""});
    _isLoading = true;
    setState(() {});

    try {
      final request = http.Request(
        "POST",
        Uri.parse("$_serverUrl/generate"),
      );

      request.headers["Content-Type"] = "application/json";
      request.body = jsonEncode({
        "prompt": userMessage,
        "max_tokens": 2048,
        "stream": true,
      });

      final response = await request.send();

      if (response.statusCode == 200) {
        _subscription = response.stream.transform(utf8.decoder).listen(
              (chunk) {
            setState(() {
              _messages[_messages.length - 1]["content"] =
                  (_messages.last["content"] ?? "") + chunk;
            });
            _scrollToBottom();
          },
          onDone: () {
            setState(() {
              _isLoading = false;
            });
            _saveChatHistory(); // save full assistant response
            _scrollToBottom();
          },
          onError: (e) {
            _addMessage("assistant", "⚠️ خطأ في البث: $e");
            setState(() => _isLoading = false);
          },
        );
      } else {
        _addMessage("assistant",
            "⚠️ خطأ في الاتصال بالخادم ($_serverUrl). رمز: ${response.statusCode}");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _addMessage("assistant", "⚠️ فشل الاتصال: $e");
      setState(() => _isLoading = false);
    }
  }

  void stopResponse() {
    _subscription?.cancel();
    setState(() {
      _isLoading = false;
    });
  }

  void clearMessages() async {
    _subscription?.cancel();
    setState(() {
      _messages.clear();
      _isLoading = false;
    });

    final prefs = await SharedPreferences.getInstance();
    prefs.remove("chat_history"); // clear from device
  }

  void changeServerDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("🔧 تحوير عنوان الخادم", textAlign: TextAlign.right),
        content: TextField(
          controller: _serverController,
          decoration: const InputDecoration(labelText: "عنوان الخادم (http://IP:PORT)"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _serverUrl = _serverController.text.trim();
              });
              _saveServerUrl(_serverUrl);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("✅ تمّ تسجيل عنوان الخادم بنجاح.")),
              );
            },
            child: const Text("تسجيل"),
          ),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _controller.dispose();
    _serverController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("🤖 المساعد البيئي"),
          backgroundColor: Colors.green.shade700,
          actions: [
            IconButton(icon: const Icon(Icons.settings_ethernet), onPressed: changeServerDialog, tooltip: "تغيير الخادم"),
            IconButton(icon: const Icon(Icons.delete_forever), onPressed: clearMessages, tooltip: "مسح المحادثة"),
            IconButton(icon: const Icon(Icons.stop_circle), onPressed: stopResponse, tooltip: "إيقاف الاستجابة"),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final isUser = msg["role"] == "user";

                  return Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                      decoration: BoxDecoration(
                        color: isUser ? Colors.green[300] : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        msg["content"] ?? '',
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Colors.black),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_isLoading)
              const Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()),
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.grey[200],
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: Colors.black),
                      textDirection: TextDirection.rtl,
                      decoration: InputDecoration(
                        hintText: "اكتب سؤالك هنا...",
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(icon: const Icon(Icons.send, color: Colors.green), onPressed: sendMessage),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
