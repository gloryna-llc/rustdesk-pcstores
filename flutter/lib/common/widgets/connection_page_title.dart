import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../common.dart';

Widget getConnectionPageTitle(BuildContext context, bool isWeb) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Row(
    children: [
      Expanded(
          child: Row(
        children: [
          Icon(
            Icons.desktop_windows_outlined,
            size: 17,
            color: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF475569),
          ).marginOnly(right: 8),
          AutoSizeText(
            translate('Control Remote Desktop'),
            maxLines: 1,
            style: Theme.of(context).textTheme.titleLarge?.merge(const TextStyle(
                  height: 1,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                )),
          ).marginOnly(right: 6),
          Tooltip(
            waitDuration: const Duration(milliseconds: 300),
            message: translate(isWeb ? "web_id_input_tip" : "id_input_tip"),
            child: Icon(
              Icons.help_outline_outlined,
              size: 14,
              color: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.color
                  ?.withOpacity(0.45),
            ),
          ),
        ],
      )),
    ],
  );
}
