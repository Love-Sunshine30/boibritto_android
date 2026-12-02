import 'package:flutter/material.dart';

/// Shared 2-column sizing for [BookCard] — Feed, My Shelf, and
/// PublicProfileScreen all use this so proportions stay identical
/// everywhere. Lower aspect ratio = taller cell, giving the text block
/// headroom for larger system font-size settings rather than being
/// exactly tight at default scale.
const bookGridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 2,
  mainAxisSpacing: 12,
  crossAxisSpacing: 12,
  childAspectRatio: 0.48,
);