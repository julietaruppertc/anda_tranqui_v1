import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BotonFiltros extends StatelessWidget {
  const BotonFiltros({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minWidth: 100,
        maxWidth: 180,
      ),
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xFF4A949A),
        borderRadius: BorderRadius.circular(24),
      ),
      child: TextButton(
        onPressed: null, // Por ahora sin lógica
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        child: Center(
          child: Text(
            'Filtros',
            style: GoogleFonts.rubik(
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
