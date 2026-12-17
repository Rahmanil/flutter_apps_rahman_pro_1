import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The standard logo sizes. Every screen uses one of these, so the logo
/// looks the same wherever it appears.
enum LogoSize {
  /// In-app headers and banners (home, character select, learning path).
  header(56),

  /// The large logo on the welcome / login screen.
  hero(128);

  const LogoSize(this.extent);

  /// Width and height of the square slot the logo sits in.
  final double extent;
}

/// The OrienQuest logo, drawn with no background, box or shadow so it sits
/// directly on the screen behind it.
///
/// To change the logo, replace the file at [AppLogo.asset]. Use a PNG with a
/// transparent background; a square image fits best, but any shape is
/// scaled to fit inside the slot without being cropped or stretched. If the
/// file is missing, a faint placeholder outline is shown instead.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = LogoSize.header});

  /// The one place the logo image is referenced.
  static const asset = 'assets/images/logo.png';

  final LogoSize size;

  @override
  Widget build(BuildContext context) {
    final extent = size.extent;
    return Semantics(
      label: 'OrienQuest logo',
      image: true,
      child: SizedBox.square(
        dimension: extent,
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          alignment: Alignment.center,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => _Placeholder(extent: extent),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.extent});
  final double extent;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(extent * 0.22),
      border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.5), width: 1.5),
    ),
    child: Center(
      child: Icon(
        Icons.image_outlined,
        size: extent * 0.4,
        color: AppColors.goldLight.withValues(alpha: 0.6),
      ),
    ),
  );
}
