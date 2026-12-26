import 'package:flutter/material.dart';

import '../services/calculation_service.dart';
import 'calculation_history_screen.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _display = '0';

  final CalculationService _calculationService = CalculationService();

  final ImagePicker _imagePicker = ImagePicker();

  final CloudinaryService _cloudinaryService = CloudinaryService();

  XFile? _selectedImage;

  String _expression = '';

  double? _storedValue;

  String? _operator;

  bool _waitingForSecondValue = false;

  bool _justCalculated = false;

  // Enter a number.
  void _addDigit(String digit) {
    setState(() {
      if (_waitingForSecondValue || _justCalculated) {
        _display = digit;
        _waitingForSecondValue = false;

        if (_operator == null) {
          _expression = '';
        }

        _justCalculated = false;
      } else if (_display == '0') {
        _display = digit;
      } else if (_display.length < 15) {
        _display += digit;
      }
    });
  }

  // Add a decimal point.
  void _addDecimalPoint() {
    setState(() {
      if (_waitingForSecondValue || _justCalculated) {
        _display = '0.';
        _waitingForSecondValue = false;

        if (_operator == null) {
          _expression = '';
        }

        _justCalculated = false;
      } else if (!_display.contains('.')) {
        _display += '.';
      }
    });
  }

  // Select an arithmetic operator.
  void _selectOperator(String selectedOperator) {
    double currentValue = double.parse(_display);

    setState(() {
      if (_storedValue != null &&
          _operator != null &&
          !_waitingForSecondValue) {
        final intermediateResult = _applyOperation(
          _storedValue!,
          currentValue,
          _operator!,
        );

        if (intermediateResult == null) {
          _showError('Cannot divide by zero.');
          return;
        }

        currentValue = intermediateResult;
        _display = _formatNumber(intermediateResult);
      }

      _storedValue = currentValue;
      _operator = selectedOperator;

      _expression = '${_formatNumber(currentValue)} $selectedOperator';

      _waitingForSecondValue = true;
      _justCalculated = false;
    });
  }

  // Perform the arithmetic operation.
  double? _applyOperation(double first, double second, String operator) {
    switch (operator) {
      case '+':
        return first + second;

      case '−':
        return first - second;

      case '×':
        return first * second;

      case '÷':
        if (second == 0) {
          return null;
        }
        return first / second;

      default:
        return null;
    }
  }

  // Calculate and save the result.

  Future<void> _calculate() async {
    if (_storedValue == null || _operator == null || _waitingForSecondValue) {
      return;
    }

    final secondValue = double.parse(_display);

    final result = _applyOperation(_storedValue!, secondValue, _operator!);

    if (result == null) {
      _showError('Cannot divide by zero.');
      return;
    }

    final completedExpression =
        '${_formatNumber(_storedValue!)} '
        '$_operator ${_formatNumber(secondValue)}';

    // Update the calculator display.
    setState(() {
      _display = _formatNumber(result);
      _expression = completedExpression;

      _storedValue = null;
      _operator = null;

      _waitingForSecondValue = false;
      _justCalculated = true;
    });

    try {
      String? imageUrl;

      // Upload the selected image if one exists.
      if (_selectedImage != null) {
        imageUrl = await _cloudinaryService.uploadImage(_selectedImage!);
      }

      // Save the calculation and image URL in Firebase.
      await _calculationService.addCalculation(
        expression: completedExpression,
        result: result,
        imageUrl: imageUrl,
      );

      if (!mounted) return;

      // Clear the selected image after successful saving.
      setState(() {
        _selectedImage = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Calculation saved successfully.')),
      );
    } catch (error) {
      if (!mounted) return;

      debugPrint('Failed to save calculation: $error');

      _showError(
        'Calculation completed, but saving failed. '
        'Your selected image has been kept.',
      );
    }
  }

  // Clear everything.
  void _clearAll() {
    setState(() {
      _display = '0';
      _expression = '';
      _storedValue = null;
      _operator = null;
      _waitingForSecondValue = false;
      _justCalculated = false;
    });
  }

  // Delete the last digit.
  void _deleteLastDigit() {
    if (_waitingForSecondValue) return;

    setState(() {
      if (_display.length <= 1 ||
          (_display.length == 2 && _display.startsWith('-'))) {
        _display = '0';
      } else {
        _display = _display.substring(0, _display.length - 1);
      }

      _justCalculated = false;
    });
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (image == null || !mounted) return;

      final shouldAttach = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Attach Image'),
            content: Image.file(
              File(image.path),
              height: 180,
              width: 230,
              fit: BoxFit.cover,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Attach'),
              ),
            ],
          );
        },
      );

      if (shouldAttach == true && mounted) {
        setState(() {
          _selectedImage = image;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image attached successfully.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      _showError('Could not select image: $e');
    }
  }

  // Format numbers without unnecessary zeros.
  String _formatNumber(double value) {
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }

    String formatted = value.toStringAsPrecision(12);

    if (formatted.contains('.')) {
      formatted = formatted
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');
    }

    return formatted;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Handle calculator button presses.
  Future<void> _handleKey(String label) async {
    if (label == 'AC') {
      _clearAll();
    } else if (label == 'DEL') {
      _deleteLastDigit();
    } else if (label == '.') {
      _addDecimalPoint();
    } else if (label == '=') {
      await _calculate();
    } else if (['+', '−', '×', '÷'].contains(label)) {
      _selectOperator(label);
    } else {
      _addDigit(label);
    }
  }

  // Build one calculator button.
  Widget _buildKey(String label, {int flex = 1}) {
    final colors = Theme.of(context).colorScheme;

    final isOperator = ['+', '−', '×', '÷', '='].contains(label);

    final isClear = label == 'AC' || label == 'DEL';

    final backgroundColor =
        isClear
            ? colors.errorContainer
            : isOperator
            ? colors.primaryContainer
            : colors.surfaceContainerHighest;

    final foregroundColor =
        isClear ? colors.onErrorContainer : colors.onSurface;

    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: SizedBox.expand(
          child: FilledButton(
            onPressed: () async {
              await _handleKey(label);
            },
            style: FilledButton.styleFrom(
              backgroundColor: backgroundColor,
              foregroundColor: foregroundColor,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Arrange buttons into one row.
  Widget _buildKeyRow(List<Widget> keys) {
    return Expanded(child: Row(children: keys));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mini Calculator'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _selectedImage == null
                  ? Icons.add_photo_alternate_outlined
                  : Icons.image,
              color:
                  _selectedImage == null
                      ? null
                      : Theme.of(context).colorScheme.primary,
            ),
            tooltip: 'Attach Image',
            onPressed: _pickImage,
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Calculation History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CalculationHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),

      // Keep the content away from the phone navigation bar.
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxHeight < 600;

            return Column(
              children: [
                // Calculator display.
                Expanded(
                  flex: 2,
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    padding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: isCompact ? 8 : 12,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (_expression.isNotEmpty)
                          Flexible(
                            child: SizedBox(
                              width: double.infinity,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  _expression,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: isCompact ? 16 : 20,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),

                        SizedBox(height: isCompact ? 2 : 6),

                        Flexible(
                          child: SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                _display,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: isCompact ? 40 : 48,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Calculator keyboard.

                // Calculator keyboard.
                Expanded(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                    child: Column(
                      children: [
                        // Row 1: AC, DEL, divide
                        _buildKeyRow([
                          _buildKey('AC'),
                          _buildKey('DEL'),
                          _buildKey('÷'),
                          const Expanded(child: SizedBox()),
                        ]),

                        // Row 2: 7, 8, 9, multiply
                        _buildKeyRow([
                          _buildKey('7'),
                          _buildKey('8'),
                          _buildKey('9'),
                          _buildKey('×'),
                        ]),

                        // Row 3: 4, 5, 6, subtract
                        _buildKeyRow([
                          _buildKey('4'),
                          _buildKey('5'),
                          _buildKey('6'),
                          _buildKey('−'),
                        ]),

                        // Row 4: 1, 2, 3, add
                        _buildKeyRow([
                          _buildKey('1'),
                          _buildKey('2'),
                          _buildKey('3'),
                          _buildKey('+'),
                        ]),

                        // Row 5: 0, decimal, equals
                        _buildKeyRow([
                          _buildKey('0', flex: 2),
                          _buildKey('.'),
                          _buildKey('='),
                        ]),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
