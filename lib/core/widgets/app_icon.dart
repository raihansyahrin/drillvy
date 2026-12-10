import 'package:flutter/widgets.dart';
import 'package:iconoir_flutter/iconoir_flutter.dart' as iconoir;

import '../theme/app_tokens.dart';

enum AppIcons {
  home,
  settings,
  plus,
  trash,
  check,
  moreHorizCircle,
  xmark,
  calendar,
  camera,
  mediaImage,
  mediaImageXmark,
  navArrowDown,
  navArrowRight,
  navArrowLeft,
  arrowDown,
  lock,
  infoCircle,
  activity,
  warningTriangle,
  warningCircle,
  archive,
  pasteClipboard,
  filter,
  search,
  editPencil,
  viewGrid,
  tableRows,
}

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    this.size = AppTokens.icon24,
    this.color,
    this.semanticLabel,
    this.selected = false,
    super.key,
  });

  final AppIcons icon;
  final double size;
  final Color? color;
  final String? semanticLabel;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? IconTheme.of(context).color;
    final Widget glyph = switch (icon) {
      AppIcons.home => iconoir.Home(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.settings => iconoir.Settings(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.plus => iconoir.Plus(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.trash =>
        selected
            ? iconoir.TrashSolid(
                width: size,
                height: size,
                color: effectiveColor,
              )
            : iconoir.Trash(width: size, height: size, color: effectiveColor),
      AppIcons.check => iconoir.Check(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.moreHorizCircle => iconoir.MoreHorizCircle(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.xmark => iconoir.Xmark(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.calendar => iconoir.Calendar(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.camera =>
        selected
            ? iconoir.CameraSolid(
                width: size,
                height: size,
                color: effectiveColor,
              )
            : iconoir.Camera(width: size, height: size, color: effectiveColor),
      AppIcons.mediaImage => iconoir.MediaImage(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.mediaImageXmark => iconoir.MediaImageXmark(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.navArrowDown => iconoir.NavArrowDown(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.navArrowRight => iconoir.NavArrowRight(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.navArrowLeft => iconoir.NavArrowLeft(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.arrowDown => iconoir.ArrowDown(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.lock => iconoir.Lock(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.infoCircle =>
        selected
            ? iconoir.InfoCircleSolid(
                width: size,
                height: size,
                color: effectiveColor,
              )
            : iconoir.InfoCircle(
                width: size,
                height: size,
                color: effectiveColor,
              ),
      AppIcons.activity => iconoir.Activity(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.warningTriangle => iconoir.WarningTriangle(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.filter => iconoir.Filter(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.search => iconoir.Search(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.viewGrid => iconoir.ViewGrid(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.tableRows => iconoir.TableRows(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.warningCircle => iconoir.WarningCircle(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.archive => iconoir.Archive(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.pasteClipboard => iconoir.PasteClipboard(
        width: size,
        height: size,
        color: effectiveColor,
      ),
      AppIcons.editPencil => iconoir.EditPencil(
        width: size,
        height: size,
        color: effectiveColor,
      ),
    };

    final sized = SizedBox.square(dimension: size, child: glyph);
    if (semanticLabel == null) return sized;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: sized,
    );
  }
}
