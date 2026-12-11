import 'package:flutter/material.dart';

import '../../data/models/user.dart';

extension ActivityTypeIcon on ActivityType {
  IconData get icon => switch (this) {
        ActivityType.bookListed => Icons.menu_book_outlined,
        ActivityType.requestSent => Icons.swap_horiz,
        ActivityType.requestAccepted => Icons.check_circle_outline,
      };
}