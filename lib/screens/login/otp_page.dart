import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';

class OtpPage extends StatefulWidget {
  const OtpPage({Key? key}) : super(key: key);

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> with TickerProviderStateMixin {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  static const Color _accent = Color(0xFF00D2FF); // Neon cyan
  static const Color _backgroundAccent = Color(0xFF0F1B2F); // Dark cyber surface
  
  late AnimationController _mainAnimationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  
  late List<AnimationController> _fieldControllers;
  late List<Animation<double>> _fieldAnimations;

  @override
  void initState() {
    super.initState();
    
    // Initialize field controllers list
    _fieldControllers = [];
    _fieldAnimations = [];
    
    // Main animation controller
    _mainAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    
    // Different animations
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _mainAnimationController, curve: Curves.elasticOut),
    );
    
    _rotateAnimation = Tween<double>(begin: -0.5, end: 0.0).animate(
      CurvedAnimation(parent: _mainAnimationController, curve: Curves.elasticOut),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _mainAnimationController,
      curve: Curves.easeOutCubic,
    ));
    
    _fadeAnimation = CurvedAnimation(
      parent: _mainAnimationController,
      curve: const Interval(0.2, 1.0, curve: Curves.easeIn),
    );
    
    // Create animations for each field (6 fields)
    for (int i = 0; i < 6; i++) {
      final controller = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 350 + (i * 80)),
      );
      _fieldControllers.add(controller);
      
      final animation = CurvedAnimation(
        parent: controller,
        curve: Curves.elasticOut,
      );
      _fieldAnimations.add(animation);
      
      // Start field animation after main animation
      Future.delayed(Duration(milliseconds: 250 + (i * 80)), () {
        if (mounted) {
          controller.forward();
        }
      });
    }
    
    // Start main animation
    _mainAnimationController.forward();
    
    // focus first field when page opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focusNodes.isNotEmpty) {
        _focusNodes[0].requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _mainAnimationController.dispose();
    for (final c in _fieldControllers) {
      c.dispose();
    }
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onFieldChanged(String value, int index) {
    // Animate field when filled
    if (value.isNotEmpty && mounted) {
      _fieldControllers[index].reverse().then((_) {
        if (mounted) {
          _fieldControllers[index].forward();
        }
      });
    }
    
    if (value.length == 1) {
      if (index < 5) {
        FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
        if (mounted) {
          _fieldControllers[index + 1].forward(from: 0.0);
        }
      } else {
        _focusNodes[index].unfocus();
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            _fieldControllers[index].reverse().then((_) {
              if (mounted) {
                _fieldControllers[index].forward();
              }
            });
            _submitOtp();
          }
        });
      }
    } else if (value.isEmpty && index > 0) {
      FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
    }
  }

  Widget _pinField(int index, {double width = 50}) {
    return AnimatedBuilder(
      animation: _fieldAnimations[index],
      builder: (context, child) {
        return Transform.scale(
          scale: 0.8 + (0.3 * _fieldAnimations[index].value),
          child: child,
        );
      },
      child: Container(
        width: width,
        height: 60,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: _accent.withOpacity(0.18 * _fieldAnimations[index].value),
              blurRadius: 12 * _fieldAnimations[index].value,
              spreadRadius: 1 * _fieldAnimations[index].value,
            ),
          ],
        ),
        child: TextFormField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          textInputAction: index < 5 ? TextInputAction.next : TextInputAction.done,
          onChanged: (value) => _onFieldChanged(value, index),
          onFieldSubmitted: (v) {
            if (index == 5) _submitOtp();
          },
          style: const TextStyle(
            color: Colors.white, 
            fontSize: 22, 
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
          cursorColor: _accent,
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: const Color(0xFF0D172A),
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14), 
              borderSide: BorderSide(color: _accent.withOpacity(0.25)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14), 
              borderSide: BorderSide(color: _accent.withOpacity(0.25)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14), 
              borderSide: const BorderSide(color: _accent, width: 2),
            ),
          ),
          keyboardType: TextInputType.number,
          maxLength: 1,
        ),
      ),
    );
  }

  void _submitOtp() {
    final otp = _controllers.map((c) => c.text.trim()).join();
    if (otp.length == 6) {
      for (var controller in _fieldControllers) {
        controller.repeat(reverse: true, period: const Duration(milliseconds: 200));
      }
      
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          Navigator.of(context).pop(otp);
        }
      });
    } else {
      for (var controller in _fieldControllers) {
        controller.repeat(reverse: true, period: const Duration(milliseconds: 100));
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: AutoSizeText(AppLocalizations.of(context)!.enterSixDigitOtp),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
      
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          for (int i = 0; i < _fieldControllers.length; i++) {
            _fieldControllers[i].forward(from: 0.0);
          }
        }
      });
    }
  }

  void _resendOtp() {
    for (int i = 0; i < _controllers.length; i++) {
      _controllers[i].clear();
      if (mounted) {
        _fieldControllers[i].forward(from: 0.0);
      }
    }
    
    _focusNodes[0].requestFocus();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Flexible(
              child: AutoSizeText(AppLocalizations.of(context)!.otpResentSuccess),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: const Color(0xFF00E676),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CommonHrTheme.bgDark,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: CommonHrTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 10),
                  
                  // Animated glowing cyber icon
                  AnimatedBuilder(
                    animation: _mainAnimationController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _scaleAnimation.value,
                        child: Transform.rotate(
                          angle: _rotateAnimation.value,
                          child: FadeTransition(
                            opacity: _fadeAnimation,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0066FE).withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: _accent, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _accent.withOpacity(0.35),
                            blurRadius: 28,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.mark_email_read_rounded, 
                          size: 38, 
                          color: _accent,
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Animated title
                  AnimatedBuilder(
                    animation: _mainAnimationController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, 20 * (1 - _mainAnimationController.value)),
                        child: Opacity(
                          opacity: _mainAnimationController.value,
                          child: child,
                        ),
                      );
                    },
                    child: const AutoSizeText(
                      'Enter OTP Code',
                      style: TextStyle(
                        fontSize: 24, 
                        fontWeight: FontWeight.w800, 
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 10),
                  
                  // Animated subtitle
                  SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        children: [
                          const AutoSizeText(
                            'We have sent a 6-digit confirmation code to your device',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14, 
                              color: CommonHrTheme.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                            decoration: BoxDecoration(
                              color: _backgroundAccent,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: _accent.withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.shield_outlined, size: 18, color: _accent),
                                SizedBox(width: 8),
                                AutoSizeText(
                                  'Secure Verification',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 36),
                  
                  // OTP fields (6 fields)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final totalSpacing = 8.0 * 5;
                      final available = constraints.maxWidth - totalSpacing - 24;
                      final fieldWidth = (available / 6).clamp(42.0, 52.0);
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(6, (i) => _pinField(i, width: fieldWidth)),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 40),
                  
                  // Glowing Verify Button
                  AnimatedBuilder(
                    animation: _mainAnimationController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, 30 * (1 - _mainAnimationController.value)),
                        child: Opacity(
                          opacity: _mainAnimationController.value,
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      height: 54,
                      decoration: CommonHrTheme.glowingButtonDecoration(
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: ElevatedButton(
                        onPressed: _submitOtp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: const AutoSizeText(
                          'Verify OTP',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Animated resend section
                  SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: GestureDetector(
                        onTap: _resendOtp,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: const TextStyle(fontSize: 14),
                              children: [
                                const TextSpan(
                                  text: "Didn't receive the code? ",
                                  style: TextStyle(color: CommonHrTheme.textMuted),
                                ),
                                TextSpan(
                                  text: 'Resend Code',
                                  style: TextStyle(
                                    color: _accent,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}