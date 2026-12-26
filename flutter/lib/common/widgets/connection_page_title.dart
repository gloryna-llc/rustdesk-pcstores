import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../common.dart';

Widget getConnectionPageTitle(BuildContext context, bool isWeb) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final accent = isDark ? MyTheme.cyanGlow : const Color(0xFF0284C7);
  return Row(
    children: [
      Expanded(
          child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(right: 9),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent,
              boxShadow: [
                BoxShadow(
                  color: accent.withOpacity(0.55),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
          AutoSizeText(
            translate('Control Remote Desktop'),
            maxLines: 1,
            style: Theme.of(context).textTheme.titleLarge?.merge(TextStyle(
                  height: 1,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                )),
          ).marginOnly(right: 6),
          Tooltip(
            waitDuration: Duration(milliseconds: 300),
            message: translate(isWeb ? "web_id_input_tip" : "id_input_tip"),
            child: Icon(
              Icons.help_outline_outlined,
              size: 15,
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
