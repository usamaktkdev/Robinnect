import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MessageBubble extends StatelessWidget {
  final String text;
  final bool isMe;
  final DateTime timestamp;
  final String status;

  const MessageBubble({
    super.key,
    required this.text,
    required this.isMe,
    required this.timestamp,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final maxBubbleWidth = screenWidth * 0.75; 
    final time =
        "${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}";

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.symmetric(
          vertical: screenWidth * 0.015, 
          horizontal: screenWidth * 0.03,
        ),
        child: Row(
          mainAxisAlignment: isMe
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) SizedBox(width: screenWidth * 0.02),
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: maxBubbleWidth,
                  minWidth: screenWidth * 0.2, 
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.04,
                    vertical: screenWidth * 0.03,
                  ),
                  decoration: BoxDecoration(
                    gradient: isMe
                        ? const LinearGradient(
                            colors: [
                              Colors.white,
                              Color(0xFFF0F9FF),
                              Color(0xFFE8F5E8),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          )
                        : const LinearGradient(
                            colors: [
                              Color(0xFF2C2C2C), 
                              Color(0xFF191919), 
                              Color(0xFF1B3D2D), 
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(screenWidth * 0.05),
                      topRight: Radius.circular(screenWidth * 0.05),
                      bottomLeft: isMe
                          ? Radius.circular(screenWidth * 0.05)
                          : Radius.circular(screenWidth * 0.01),
                      bottomRight: isMe
                          ? Radius.circular(screenWidth * 0.01)
                          : Radius.circular(screenWidth * 0.05),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: isMe
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        text,
                        style: GoogleFonts.inter(
                          fontSize: screenWidth * 0.038, 
                          fontWeight: FontWeight.w400,
                          color: isMe ? const Color(0xFF1F2937) : Colors.white,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: screenWidth * 0.015),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            time,
                            style: GoogleFonts.inter(
                              fontSize:
                                  screenWidth * 0.028, 
                              fontWeight: FontWeight.w400,
                              color: isMe
                                  ? const Color(0xFF6B7280)
                                  : const Color(0xFFD1D5DB),
                            ),
                          ),
                          if (isMe && status.isNotEmpty) ...[
                            SizedBox(width: screenWidth * 0.015),
                            Text(
                              status,
                              style: GoogleFonts.inter(
                                fontSize: screenWidth * 0.028,
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                            SizedBox(width: screenWidth * 0.005),
                            Icon(
                              status == 'Seen' ? Icons.done_all : Icons.done,
                              size: screenWidth * 0.035,
                              color: status == 'Seen'
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF6B7280),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isMe) SizedBox(width: screenWidth * 0.02),
          ],
        ),
      ),
    );
  }
}

// Refined bubble margins

// Improved timestamp rendering

// delete message function
