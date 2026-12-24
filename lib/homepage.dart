import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:ui'; // Required for BackdropFilter

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final DatabaseReference _databaseReference = FirebaseDatabase.instance.ref('insightReader/current');
  final FlutterTts _flutterTts = FlutterTts();

  String _displayText = "Welcome! Tap an option below to get started.";
  bool _isSpeaking = false;
  bool _isLoading = false;
  bool _isDarkMode = true;

  List<String> _textWords = [];
  int _currentWordIndex = -1;


  @override
  void initState() {
    super.initState();
    _setupTts();
    _textWords = _displayText.split(RegExp(r'\s+'));
  }

  // MODIFIED: Made the setup function async and awaited the configuration calls.
  // This helps ensure the engine is configured before use, preventing race conditions.
  Future<void> _setupTts() async {
    // Wait for each configuration to complete before proceeding.
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);

    _flutterTts.setCompletionHandler(() {
      if (mounted) setState(() {
        _isSpeaking = false;
        _currentWordIndex = -1;
      });
    });
    _flutterTts.setCancelHandler(() {
      if (mounted) setState(() {
        _isSpeaking = false;
        _currentWordIndex = -1;
      });
    });
    _flutterTts.setErrorHandler((msg) {
      if (mounted) setState(() {
        _isSpeaking = false;
        _currentWordIndex = -1;
      });
    });
    _flutterTts.setProgressHandler((String text, int start, int end, String word) {
      if (mounted) {
        final int wordIndex = _findWordIndexFromCharIndex(start);
        if (wordIndex != -1 && wordIndex != _currentWordIndex) {
          setState(() {
            _currentWordIndex = wordIndex;
          });
        }
      }
    });
  }

  int _findWordIndexFromCharIndex(int charIndex) {
    int cumulativeLength = 0;
    for (int i = 0; i < _textWords.length; i++) {
      int wordLength = _textWords[i].length;
      if (charIndex >= cumulativeLength && charIndex < cumulativeLength + wordLength) {
        return i;
      }
      cumulativeLength += wordLength + 1;
    }
    return -1;
  }

  void _toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  Future<void> _fetchAndProcessText(String prompt, {bool isAnalysis = false}) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _displayText = isAnalysis ? "Analyzing text..." : "Reconstructing text...";
      _textWords = [];
      _currentWordIndex = -1;
    });

    try {
      DataSnapshot snapshot = await _databaseReference.get();
      if (!snapshot.exists) {
        _updateDisplayText("No raw text available in the database.");
        return;
      }

      Map<dynamic, dynamic> data = snapshot.value as Map<dynamic, dynamic>;
      List<String> rawTextSegments = [];
      data.forEach((key, value) {
        if (key.toString().startsWith("rawText") && value is String) {
          rawTextSegments.add(value);
        }
      });

      if (rawTextSegments.isEmpty) {
        _updateDisplayText("No 'rawText' entries found.");
        return;
      }

      // The Pi now sends one ordered rawText string per scan.
      String rawText = rawTextSegments.join(" ");
      String cleanRawText = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();

      int maxLength = 1500;
      String limitedText = cleanRawText.length > maxLength
          ? cleanRawText.substring(0, maxLength)
          : cleanRawText;

      // Public source edition. A trusted backend must authenticate readers,
      // hold the provider key and enforce usage limits.
      const gateway = String.fromEnvironment('READER_GATEWAY');
      final uri = Uri.tryParse(gateway);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
        _updateDisplayText("AI processing requires a configured reading service.");
        return;
      }
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "model": isAnalysis ? "gpt-4" : "gpt-3.5-turbo",
          "messages": [
            {"role": "system", "content": prompt},
            {"role": "user", "content": limitedText}
          ],
          "max_tokens": 500,
          "temperature": 0.5,
        }),
      );

      if (response.statusCode == 200) {
        final decodedResponse = jsonDecode(response.body);
        String content = decodedResponse['choices'][0]['message']['content'].trim();
        _updateDisplayText(content);
      } else {
        _updateDisplayText("Reading service unavailable.");
      }
    } catch (e) {
      _updateDisplayText("Unable to process this scan.");
    }
  }

  Future<void> _showRawText() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _textWords = [];
      _currentWordIndex = -1;
    });
    try {
      DataSnapshot snapshot = await _databaseReference.get();
      if (snapshot.exists) {
        Map<dynamic, dynamic> data = snapshot.value as Map<dynamic, dynamic>;
        List<String> rawTextSegments = [];
        data.forEach((key, value) {
          if (key.toString().startsWith("rawText") && value is String) {
            rawTextSegments.add(value);
          }
        });
        // The Pi now sends one ordered rawText string per scan.
        _updateDisplayText(rawTextSegments.isNotEmpty ? rawTextSegments.join("\n") : "No raw text available.");
      } else {
        _updateDisplayText("No data available.");
      }
    } catch (e) {
      _updateDisplayText("Unable to load this scan.");
    }
  }

  Future<void> _showFilledText() async {
    const prompt = "Reconstruct the following incomplete or broken text to make it coherent and readable. Use your best judgment to infer the intended meaning and fill in gaps where necessary. Maintain a tone appropriate for a textbook passage.";
    await _fetchAndProcessText(prompt);
  }

  Future<void> _showAnalysis() async {
    const prompt = "Analyze the following text and provide insights about its content, tone, and key ideas. Focus on interpreting the topic and meaning, even if the text appears incomplete or broken. Avoid making corrections unless necessary to understand the analysis.";
    await _fetchAndProcessText(prompt, isAnalysis: true);
  }

  Future<void> _toggleSpeakText() async {
    if (_isSpeaking) {
      await _flutterTts.stop();
    } else if (_displayText.isNotEmpty && !_isLoading) {
      setState(() => _isSpeaking = true);
      await _flutterTts.speak(_displayText);
    }
  }

  void _updateDisplayText(String text) {
    if (mounted) {
      setState(() {
        _displayText = text;
        _textWords = text.split(RegExp(r'\s+'));
        _currentWordIndex = -1;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor = _isDarkMode ? Color(0xFF121212) : Color(0xFFF5F5F5);
    final Color primaryTextColor = _isDarkMode ? Colors.white.withOpacity(0.85) : Colors.black87;
    final Color appBarTextColor = _isDarkMode ? Colors.white70 : Colors.black87;
    final Color glassColor = _isDarkMode ? Colors.white.withOpacity(0.1) : Colors.white;
    final Color glassBorderColor = _isDarkMode ? Colors.white.withOpacity(0.2) : Colors.grey.shade300;
    final Color buttonBgColor = _isDarkMode ? Colors.tealAccent : Colors.blueAccent;
    final Color buttonFgColor = _isDarkMode ? Color(0xFF121212) : Colors.white;
    final Color progressColor = _isDarkMode ? Colors.tealAccent : Colors.blueAccent;
    final IconData themeIcon = _isDarkMode ? Icons.wb_sunny_rounded : Icons.nightlight_round;
    final Color highlightColor = _isDarkMode ? Colors.yellowAccent.withOpacity(0.4) : Colors.yellowAccent.withOpacity(0.3);


    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          'Text Processor',
          style: TextStyle(fontWeight: FontWeight.bold, color: appBarTextColor),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTextDisplay(primaryTextColor, glassColor, glassBorderColor, progressColor, themeIcon, highlightColor),
              SizedBox(height: 24),
              _buildActionButtons(buttonBgColor, buttonFgColor),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextDisplay(Color textColor, Color glassColor, Color borderColor, Color progressColor, IconData themeIcon, Color highlightColor) {
    return Expanded(
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24.0),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: Container(
                  key: ValueKey<bool>(_isLoading),
                  decoration: BoxDecoration(
                    color: glassColor,
                    borderRadius: BorderRadius.circular(24.0),
                    border: Border.all(color: borderColor),
                  ),
                  child: Center(
                    child: _isLoading
                        ? CircularProgressIndicator(color: progressColor)
                        : SingleChildScrollView(
                      padding: const EdgeInsets.all(24.0),
                      child: _buildHighlightedText(textColor, highlightColor),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: Icon(themeIcon, color: textColor.withOpacity(0.7)),
              onPressed: _toggleTheme,
              tooltip: 'Toggle Theme',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightedText(Color defaultColor, Color highlightColor) {
    if (_textWords.isEmpty) {
      return Text(
        _displayText,
        textAlign: TextAlign.center,
        style: TextStyle(color: defaultColor, fontSize: 16.0, height: 1.5),
      );
    }

    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: TextStyle(fontSize: 16.0, height: 1.5, color: defaultColor),
        children: List.generate(_textWords.length, (index) {
          return TextSpan(
            text: "${_textWords[index]} ",
            style: TextStyle(
              backgroundColor: index == _currentWordIndex ? highlightColor : Colors.transparent,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildActionButtons(Color buttonBgColor, Color buttonFgColor) {
    final Color stopButtonColor = _isDarkMode ? Colors.redAccent.withOpacity(0.7) : Colors.red.withOpacity(0.8);

    final List<Widget> buttons = [
      _buildActionButton(
        icon: Icons.text_fields_rounded,
        label: "Show Raw",
        onPressed: _showRawText,
        bgColor: buttonBgColor,
        fgColor: buttonFgColor,
      ),
      _buildActionButton(
        icon: Icons.auto_fix_high_rounded,
        label: "Fill Text",
        onPressed: _showFilledText,
        bgColor: buttonBgColor,
        fgColor: buttonFgColor,
      ),
      _buildActionButton(
        icon: Icons.analytics_rounded,
        label: "Analyze",
        onPressed: _showAnalysis,
        bgColor: buttonBgColor,
        fgColor: buttonFgColor,
      ),
      _buildActionButton(
        icon: _isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
        label: _isSpeaking ? "Stop" : "Read Aloud",
        onPressed: _toggleSpeakText,
        bgColor: _isSpeaking ? stopButtonColor : buttonBgColor,
        fgColor: buttonFgColor,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isTablet = constraints.maxWidth > 550;

        if (isTablet) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: buttons.map((button) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: button,
              ),
            )).toList(),
          );
        } else {
          return GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 2.5,
            children: buttons,
          );
        }
      },
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required Color bgColor,
    required Color fgColor,
  }) {
    return FilledButton.icon(
      icon: Icon(icon, size: 20),
      label: Text(label),
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bgColor.withOpacity(0.9),
        foregroundColor: fgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        padding: EdgeInsets.symmetric(vertical: 16),
        textStyle: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }
}

