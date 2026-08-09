import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TextInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final TextInputType keyboardType;

  const TextInputField({
    super.key,
    required this.controller,
    required this.label,
    this.obscure = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      style: GoogleFonts.poppins(
        
        color: Colors.white,
        fontSize: 16,
      ),
      cursorColor: Colors.white, 
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(
          
          color: Colors.white70,
          fontSize: 14,
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(
          0.05,
        ), 
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white),
        ),
      ),
    );
  }
}

// Trim text input before validation

// updated logic

// auth bug fix
