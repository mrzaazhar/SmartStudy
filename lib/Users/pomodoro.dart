import 'package:flutter/material.dart';
import 'dart:async';
import '../services/quotes_service.dart';

class PomodoroPage extends StatefulWidget {
  const PomodoroPage({super.key});

  @override
  State<PomodoroPage> createState() => _PomodoroPageState();
}

class _PomodoroPageState extends State<PomodoroPage> {
  Timer? _timer;
  int _timeInSeconds = 25 * 60; // Default 25 minutes
  bool _isRunning = false;
  bool _isBreak = false;
  int _completedSessions = 0;
  int _totalSessions = 4; // Default 4 sessions before long break

  // Customizable settings
  int _workDuration = 25;
  int _breakDuration = 5;
  int _longBreakDuration = 15;
  int _sessionsBeforeLongBreak = 4;

  // Session tracking
  int _currentSession = 1;
  bool _showSettings = false;

  // Quotes functionality
  Quote? _currentQuote;
  bool _isLoadingQuote = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (_isRunning) {
      _pauseTimer();
    } else {
      _resumeTimer();
    }
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
    });
  }

  void _resumeTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_timeInSeconds > 0) {
          _timeInSeconds--;
        } else {
          _timer?.cancel();
          _isRunning = false;
          _handleSessionComplete();
        }
      });
    });
    setState(() {
      _isRunning = true;
    });
  }

  void _handleSessionComplete() {
    if (_isBreak) {
      // Break completed, start work session
      setState(() {
        _isBreak = false;
        _timeInSeconds = _workDuration * 60;
        _currentSession++;
        _currentQuote = null; // Clear quote for work session
      });
    } else {
      // Work session completed
      setState(() {
        _completedSessions++;
        _isBreak = true;

        // Check if it's time for a long break
        if (_completedSessions % _sessionsBeforeLongBreak == 0) {
          _timeInSeconds = _longBreakDuration * 60;
        } else {
          _timeInSeconds = _breakDuration * 60;
        }
      });

      // Load a motivational quote for the break
      _loadBreakQuote();
    }
  }

  void _loadBreakQuote() async {
    setState(() {
      _isLoadingQuote = true;
    });

    try {
      final quote = await QuotesService.getBreakQuote();
      setState(() {
        _currentQuote = quote;
        _isLoadingQuote = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingQuote = false;
      });
    }
  }

  void _loadNewQuote() async {
    setState(() {
      _isLoadingQuote = true;
    });

    try {
      final quote = await QuotesService.getRandomQuote();
      setState(() {
        _currentQuote = quote;
        _isLoadingQuote = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingQuote = false;
      });
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isBreak = false;
      _timeInSeconds = _workDuration * 60;
      _completedSessions = 0;
      _currentSession = 1;
    });
  }

  void _skipSession() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isBreak = !_isBreak;
      if (_isBreak) {
        if (_completedSessions % _sessionsBeforeLongBreak == 0) {
          _timeInSeconds = _longBreakDuration * 60;
        } else {
          _timeInSeconds = _breakDuration * 60;
        }
        // Load quote for break
        _loadBreakQuote();
      } else {
        _timeInSeconds = _workDuration * 60;
        _currentSession++;
        _currentQuote = null; // Clear quote for work session
      }
    });
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  double _getProgressValue() {
    int totalTime =
        _isBreak
            ? (_completedSessions % _sessionsBeforeLongBreak == 0
                    ? _longBreakDuration
                    : _breakDuration) *
                60
            : _workDuration * 60;
    return 1 - (_timeInSeconds / totalTime);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro Timer'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: Icon(_showSettings ? Icons.close : Icons.settings),
            onPressed: () {
              setState(() {
                _showSettings = !_showSettings;
              });
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Settings Panel
            if (_showSettings) _buildSettingsPanel(),

            // Main Timer Content
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Responsive sizing based on screen size
                  final isSmallScreen = constraints.maxHeight < 700;
                  final isMediumScreen =
                      constraints.maxHeight >= 700 &&
                      constraints.maxHeight < 900;

                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: constraints.maxWidth < 400 ? 16.0 : 24.0,
                      vertical: isSmallScreen ? 16.0 : 24.0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Session Progress
                        _buildSessionProgress(),
                        SizedBox(height: isSmallScreen ? 24 : 40),

                        // Timer Display
                        _buildTimerDisplay(constraints),
                        SizedBox(height: isSmallScreen ? 24 : 40),

                        // Control Buttons
                        _buildControlButtons(constraints),
                        SizedBox(height: isSmallScreen ? 24 : 40),

                        // Quote Display (only during breaks)
                        if (_isBreak) ...[
                          SizedBox(height: isSmallScreen ? 24 : 40),
                          _buildQuoteDisplay(constraints),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isSmallScreen = constraints.maxWidth < 600;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.settings,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Timer Settings',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (isSmallScreen) ...[
                // Stack vertically for small screens
                _buildSettingSlider(
                  'Work Duration (min)',
                  _workDuration,
                  1,
                  60,
                  (value) {
                    setState(() {
                      _workDuration = value.round();
                      if (!_isBreak && !_isRunning) {
                        _timeInSeconds = _workDuration * 60;
                      }
                    });
                  },
                ),
                const SizedBox(height: 16),
                _buildSettingSlider(
                  'Break Duration (min)',
                  _breakDuration,
                  1,
                  30,
                  (value) {
                    setState(() {
                      _breakDuration = value.round();
                    });
                  },
                ),
                const SizedBox(height: 16),
                _buildSettingSlider(
                  'Long Break (min)',
                  _longBreakDuration,
                  5,
                  60,
                  (value) {
                    setState(() {
                      _longBreakDuration = value.round();
                    });
                  },
                ),
                const SizedBox(height: 16),
                _buildSettingSlider(
                  'Sessions before long break',
                  _sessionsBeforeLongBreak,
                  2,
                  8,
                  (value) {
                    setState(() {
                      _sessionsBeforeLongBreak = value.round();
                    });
                  },
                ),
              ] else ...[
                // Two columns for larger screens
                Row(
                  children: [
                    Expanded(
                      child: _buildSettingSlider(
                        'Work Duration (min)',
                        _workDuration,
                        1,
                        60,
                        (value) {
                          setState(() {
                            _workDuration = value.round();
                            if (!_isBreak && !_isRunning) {
                              _timeInSeconds = _workDuration * 60;
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildSettingSlider(
                        'Break Duration (min)',
                        _breakDuration,
                        1,
                        30,
                        (value) {
                          setState(() {
                            _breakDuration = value.round();
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildSettingSlider(
                        'Long Break (min)',
                        _longBreakDuration,
                        5,
                        60,
                        (value) {
                          setState(() {
                            _longBreakDuration = value.round();
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildSettingSlider(
                        'Sessions before long break',
                        _sessionsBeforeLongBreak,
                        2,
                        8,
                        (value) {
                          setState(() {
                            _sessionsBeforeLongBreak = value.round();
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSettingSlider(
    String label,
    int value,
    int min,
    int max,
    Function(double) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          label: label.contains('Duration') ? '${value}min' : '$value',
          onChanged: onChanged,
          activeColor: Theme.of(context).colorScheme.primary,
        ),
      ],
    );
  }

  Widget _buildSessionProgress() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Session $_currentSession of $_sessionsBeforeLongBreak',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Completed: $_completedSessions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (_currentSession - 1) / _sessionsBeforeLongBreak,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(
            Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildTimerDisplay(BoxConstraints constraints) {
    // Responsive timer size based on screen size
    final timerSize =
        constraints.maxWidth < 400
            ? constraints.maxWidth * 0.7
            : constraints.maxWidth < 600
            ? 280.0
            : 320.0;

    final fontSize = timerSize * 0.15; // Responsive font size

    return Column(
      children: [
        // Timer Circle
        Container(
          width: timerSize,
          height: timerSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: timerSize,
                height: timerSize,
                child: CircularProgressIndicator(
                  value: _getProgressValue(),
                  strokeWidth: timerSize * 0.05, // Responsive stroke width
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _isBreak ? Colors.orange : Colors.green,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTime(_timeInSeconds),
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: fontSize,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isBreak
                        ? (_completedSessions % _sessionsBeforeLongBreak == 0
                            ? 'Long Break'
                            : 'Short Break')
                        : 'Work Session',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey[600],
                      fontSize: fontSize * 0.3,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Session Type Indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color:
                _isBreak
                    ? Colors.orange.withOpacity(0.1)
                    : Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _isBreak ? Colors.orange : Colors.green,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isBreak ? Icons.coffee : Icons.work,
                color: _isBreak ? Colors.orange : Colors.green,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                _isBreak ? 'Break Time' : 'Work Time',
                style: TextStyle(
                  color: _isBreak ? Colors.orange : Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlButtons(BoxConstraints constraints) {
    final isSmallScreen = constraints.maxWidth < 400;
    final buttonPadding =
        isSmallScreen
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
            : const EdgeInsets.symmetric(horizontal: 24, vertical: 12);

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        ElevatedButton.icon(
          onPressed: _startTimer,
          icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
          label: Text(_isRunning ? 'Pause' : 'Start'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _isRunning ? Colors.orange : Colors.green,
            foregroundColor: Colors.white,
            padding: buttonPadding,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
          ),
        ),
        ElevatedButton.icon(
          onPressed: _resetTimer,
          icon: const Icon(Icons.refresh),
          label: const Text('Reset'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey[600],
            foregroundColor: Colors.white,
            padding: buttonPadding,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
          ),
        ),
        ElevatedButton.icon(
          onPressed: _skipSession,
          icon: const Icon(Icons.skip_next),
          label: const Text('Skip'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            padding: buttonPadding,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteDisplay(BoxConstraints constraints) {
    final isSmallScreen = constraints.maxWidth < 400;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.orange.withOpacity(0.1),
              Colors.orange.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.format_quote, color: Colors.orange, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Motivational Quote',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_isLoadingQuote)
              const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
                ),
              )
            else if (_currentQuote != null)
              Column(
                children: [
                  Text(
                    '"${_currentQuote!.content}"',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '— ${_currentQuote!.author}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (_currentQuote!.tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children:
                          _currentQuote!.tags
                              .take(3)
                              .map(
                                (tag) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    tag,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.orange[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                  ],
                ],
              )
            else
              Text(
                'Take a moment to reflect and recharge.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}
