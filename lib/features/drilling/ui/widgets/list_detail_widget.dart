import 'package:flutter/material.dart';

class ListDetailWidget extends StatelessWidget {
  const ListDetailWidget({
    required this.list,
    required this.detail,
    this.emptyDetail,
    super.key,
  });

  final Widget list;
  final Widget? detail;
  final Widget? emptyDetail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 360, child: list),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(
          child: detail ?? emptyDetail ?? const SizedBox.shrink(),
        ),
      ],
    );
  }
}
