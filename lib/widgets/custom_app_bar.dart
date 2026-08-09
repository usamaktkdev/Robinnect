import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? trailing;
  final bool showBack;
  final double preferredHeight;
  final double radius;

  const CustomAppBar({
    super.key,
    required this.title,
    this.trailing,
    this.showBack = false,
    this.preferredHeight = 70.0,
    this.radius = 28.0,
  });

  @override
  Size get preferredSize => Size.fromHeight(preferredHeight);

  @override
  Widget build(BuildContext context) {
    
    final topInset = MediaQuery.of(context).padding.top;
    final innerHeight = (preferredHeight - topInset).clamp(
      40.0,
      preferredHeight,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(radius),
          bottomRight: Radius.circular(radius),
        ),
      ),
      child: SafeArea(
        child: SizedBox(
          height: innerHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 64.0),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: const Color.fromARGB(255, 0, 0, 0),
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              
              if (showBack)
                Positioned(
                  left: 0,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Color.fromARGB(255, 255, 255, 255)),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),

              
              if (trailing != null) Positioned(right: 0, child: trailing!),
            ],
          ),
        ),
      ),
    );
  }
}

// UI for chat screen
