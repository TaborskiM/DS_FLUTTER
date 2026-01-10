// lib/screens/chat/eco_assistant_chatbot_page.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class EcoAssistantChatbotPage extends StatefulWidget {
  const EcoAssistantChatbotPage({Key? key}) : super(key: key);

  @override
  State<EcoAssistantChatbotPage> createState() => _EcoAssistantChatbotPageState();
}

class _EcoAssistantChatbotPageState extends State<EcoAssistantChatbotPage> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _serverController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, String>> _messages = [];
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = false;
  StreamSubscription<String>? _subscription;

  String _serverUrl = "http://10.0.2.2:8000"; // default emulator URL
  String _searchText = "";

  @override
  void initState() {
    super.initState();
    _loadServerUrl();
    _loadChatHistory();
  }

  // ============================================================
  //                  LOAD & SAVE CHAT HISTORY
  // ============================================================

  Future<void> _loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString("chat_history");

    if (data != null) {
      try {
        final List decoded = jsonDecode(data);

        setState(() {
          _messages.clear();
          for (var msg in decoded) {
            _messages.add({
              "role": msg["role"] ?? "assistant",
              "content": msg["content"] ?? "",
              "time": msg["time"] ?? DateTime.now().toIso8601String(),
            });
          }
        });

        Future.delayed(const Duration(milliseconds: 300), _scrollToBottom);
      } catch (e) {
        print("Error loading history: $e");
      }
    }
  }

  Future<void> _saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("chat_history", jsonEncode(_messages));
  }

  void _addMessage(String role, String content) {
    final time = DateTime.now().toIso8601String();
    setState(() {
      _messages.add({"role": role, "content": content, "time": time});
    });
    _saveChatHistory();
    _scrollToBottom();
  }

  // ============================================================
  //                        SEARCH FILTER
  // ============================================================

  List<Map<String, String>> get _filteredMessages {
    if (_searchText.trim().isEmpty) return _messages;

    return _messages.where((m) {
      final text = m["content"]?.toLowerCase() ?? "";
      return text.contains(_searchText.toLowerCase());
    }).toList();
  }

  // ============================================================
  //                     MESSAGE SENDING
  // ============================================================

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

    _addMessage("user", userMessage);

    // Create placeholder for streaming bot reply
    setState(() {
      _messages.add({
        "role": "assistant",
        "content": "",
        "time": DateTime.now().toIso8601String(),
      });
      _isLoading = true;
    });

    try {
      final req = http.Request("POST", Uri.parse("$_serverUrl/generate"));
      req.headers["Content-Type"] = "application/json";
      req.body = jsonEncode({
        "prompt": userMessage,
        "max_tokens": 2048,
        "stream": true,
      });

      final response = await req.send();

      if (response.statusCode == 200) {
        _subscription = response.stream.transform(utf8.decoder).listen(
              (chunk) {
            setState(() {
              _messages.last["content"] =
                  (_messages.last["content"] ?? "") + chunk;
            });
            _scrollToBottom();
          },
          onDone: () {
            setState(() => _isLoading = false);
            _saveChatHistory();
            _scrollToBottom();
          },
          onError: (e) {
            _addMessage("assistant", "⚠️ Streaming error: $e");
            setState(() => _isLoading = false);
          },
        );
      } else {
        _addMessage(
            "assistant", "⚠️ Server error ($_serverUrl). Code: ${response.statusCode}");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _addMessage("assistant", "⚠️ Connection failed: $e");
      setState(() => _isLoading = false);
    }
  }

  // ============================================================
  //                    ACTION BUTTONS
  // ============================================================

  void stopResponse() {
    _subscription?.cancel();
    setState(() => _isLoading = false);
  }

  void clearMessages() async {
    _subscription?.cancel();
    setState(() {
      _messages.clear();
      _isLoading = false;
    });

    final prefs = await SharedPreferences.getInstance();
    prefs.remove("chat_history");
  }

  void changeServerDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("🔧 تغيير عنوان الخادم", textAlign: TextAlign.right),
        content: TextField(
          controller: _serverController,
          decoration: const InputDecoration(labelText: "http://IP:PORT"),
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
                  const SnackBar(content: Text("✅ تم حفظ عنوان الخادم")));
            },
            child: const Text("حفظ"),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //                        HELPERS
  // ============================================================

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _copyMessage(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("📋 تم النسخ")));
  }

  void _shareMessage(String text) {
    Share.share(text);
  }

  // ============================================================
  //                        UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("🤖 المساعد البيئي", style: TextStyle(color: Colors.black)),
          backgroundColor: Colors.green.shade400,
          iconTheme: const IconThemeData(color: Colors.black),
          actions: [
            IconButton(icon: const Icon(Icons.settings), onPressed: changeServerDialog),
            IconButton(icon: const Icon(Icons.delete), onPressed: clearMessages),
            IconButton(icon: const Icon(Icons.stop), onPressed: stopResponse),
          ],
        ),

        body: Column(
          children: [
            // ================= SEARCH BAR =======================
            Padding(
              padding: const EdgeInsets.all(10),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, color: Colors.black),
                  hintText: "بحث في المحادثة...",
                  hintStyle: const TextStyle(color: Colors.black87),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (text) => setState(() => _searchText = text),
              ),
            ),

            // ================== CHAT LIST ========================
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: _filteredMessages.length,
                itemBuilder: (context, index) {
                  final msg = _filteredMessages[index];
                  final isUser = msg["role"] == "user";

                  final time = DateTime.parse(msg["time"]!);
                  final formattedTime =
                      "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";

                  return Dismissible(
                    key: Key(msg["time"]!),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      color: Colors.red,
                      padding: const EdgeInsets.only(right: 20),
                      alignment: Alignment.centerRight,
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) async {
                      _messages.remove(msg);
                      await _saveChatHistory();
                      setState(() {});
                    },

                    child: GestureDetector(
                      onLongPress: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (_) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.copy),
                                title: const Text("نسخ"),
                                onTap: () {
                                  _copyMessage(msg["content"]!);
                                  Navigator.pop(context);
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.share),
                                title: const Text("مشاركة"),
                                onTap: () {
                                  _shareMessage(msg["content"]!);
                                  Navigator.pop(context);
                                },
                              ),
                            ],
                          ),
                        );
                      },

                      child: Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isUser ? Colors.green[200] : Colors.grey[300],
                            borderRadius: BorderRadius.circular(12),
                          ),

                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                msg["content"] ?? '',
                                textAlign: TextAlign.right,
                                style: const TextStyle(color: Colors.black),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                formattedTime,
                                style: TextStyle(fontSize: 10, color: Colors.black87),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            if (_isLoading)
              const Padding(
                  padding: EdgeInsets.all(8), child: CircularProgressIndicator()),

            // ================= INPUT AREA ========================
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.grey[300],
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.black),
                      decoration: InputDecoration(
                        hintText: "اكتب رسالتك هنا...",
                        hintStyle: const TextStyle(color: Colors.black54),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send, color: Colors.black),
                    onPressed: sendMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
