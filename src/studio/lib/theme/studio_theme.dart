import 'package:flutter/material.dart';

/// 量潮课程云 Studio 视觉设计令牌（编辑工作室 + 专业创作工作台）。
abstract final class StudioColors {
  /// 纸白：页面底色（暖纸白）
  static const paper = Color(0xFFF4F1E9);

  /// 内容白：内容表面（纯白）
  static const surface = Color(0xFFFFFFFF);

  /// 墨黑：主文字与标题
  static const ink = Color(0xFF202A36);

  /// 深钴蓝：主色（替代默认亮蓝）
  static const cobalt = Color(0xFF203C70);

  /// 分隔灰：必要位置的边框与分隔线
  static const divider = Color(0xFFD8D3C9);

  /// 辅助灰：辅助信息与次要文字
  static const muted = Color(0xFF74766F);

  /// 浅蓝：选中态与弱强调背景
  static const softBlue = Color(0xFFDCE6F3);

  /// 警示红：校验错误与破坏性提示
  static const danger = Color(0xFFA44D40);
}

/// 构建 Studio 全局主题：暖纸白底色、纯白表面、深钴蓝主色、克制边框与适度圆角。
ThemeData buildStudioTheme() {
  const radius4 = BorderRadius.all(Radius.circular(4));
  const radius6 = BorderRadius.all(Radius.circular(6));
  const inputBorder = OutlineInputBorder(
    borderRadius: radius4,
    borderSide: BorderSide(color: StudioColors.divider),
  );
  const focusedBorder = OutlineInputBorder(
    borderRadius: radius4,
    borderSide: BorderSide(color: StudioColors.cobalt, width: 1.5),
  );
  const errorBorder = OutlineInputBorder(
    borderRadius: radius4,
    borderSide: BorderSide(color: StudioColors.danger),
  );

  const colorScheme = ColorScheme.light(
    primary: StudioColors.cobalt,
    onPrimary: StudioColors.surface,
    primaryContainer: StudioColors.softBlue,
    onPrimaryContainer: StudioColors.cobalt,
    secondary: StudioColors.cobalt,
    onSecondary: StudioColors.surface,
    secondaryContainer: StudioColors.softBlue,
    onSecondaryContainer: StudioColors.ink,
    surface: StudioColors.surface,
    onSurface: StudioColors.ink,
    onSurfaceVariant: StudioColors.muted,
    error: StudioColors.danger,
    onError: StudioColors.surface,
    outline: StudioColors.divider,
    outlineVariant: StudioColors.divider,
  );

  const textTheme = TextTheme(
    headlineMedium: TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
      height: 1.2,
      color: StudioColors.ink,
    ),
    headlineSmall: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      height: 1.25,
      color: StudioColors.ink,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
      height: 1.3,
      color: StudioColors.ink,
    ),
    titleMedium: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: StudioColors.ink,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.4,
      color: StudioColors.ink,
    ),
    bodyLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.6,
      color: StudioColors.ink,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.55,
      color: StudioColors.ink,
    ),
    bodySmall: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: StudioColors.muted,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      color: StudioColors.ink,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      color: StudioColors.muted,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
      color: StudioColors.muted,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: StudioColors.paper,
    canvasColor: StudioColors.paper,
    cardColor: StudioColors.surface,
    dividerColor: StudioColors.divider,
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: StudioColors.surface,
      foregroundColor: StudioColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: StudioColors.divider)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: StudioColors.surface,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: focusedBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius4,
        borderSide: BorderSide(color: StudioColors.danger, width: 1.5),
      ),
      labelStyle: TextStyle(color: StudioColors.muted, fontSize: 13),
      floatingLabelStyle: TextStyle(
        color: StudioColors.cobalt,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(color: StudioColors.muted, fontSize: 13),
      helperStyle: TextStyle(color: StudioColors.muted, fontSize: 12),
      errorStyle: TextStyle(color: StudioColors.danger, fontSize: 12.5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: StudioColors.cobalt,
        foregroundColor: StudioColors.surface,
        disabledBackgroundColor: StudioColors.divider,
        disabledForegroundColor: StudioColors.muted,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: radius4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: StudioColors.ink,
        side: const BorderSide(color: StudioColors.divider),
        shape: const RoundedRectangleBorder(borderRadius: radius4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: StudioColors.cobalt,
        shape: const RoundedRectangleBorder(borderRadius: radius4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: StudioColors.ink,
        shape: const RoundedRectangleBorder(borderRadius: radius4),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: StudioColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: radius6,
        side: BorderSide(color: StudioColors.divider),
      ),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: StudioColors.ink,
      ),
      contentTextStyle: TextStyle(
        fontSize: 14,
        height: 1.55,
        color: StudioColors.ink,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: StudioColors.ink,
      contentTextStyle: TextStyle(color: StudioColors.surface, fontSize: 14),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: radius4),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return StudioColors.cobalt;
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(StudioColors.surface),
      side: WidgetStateBorderSide.resolveWith((states) {
        return BorderSide(
          color: states.contains(WidgetState.selected)
              ? StudioColors.cobalt
              : StudioColors.divider,
          width: 1.5,
        );
      }),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(3)),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: StudioColors.divider,
      thickness: 1,
      space: 1,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: StudioColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: radius4,
        side: BorderSide(color: StudioColors.divider),
      ),
    ),
  );
}

/// 顶栏：品牌标识 + 当前位置 + 刷新 + 管理员登录/退出。
class StudioTopBar extends StatelessWidget implements PreferredSizeWidget {
  const StudioTopBar({
    super.key,
    required this.narrow,
    required this.inCourse,
    required this.loading,
    required this.loggedIn,
    required this.onRefresh,
    required this.onToggleLogin,
    this.breadcrumb,
    this.onOpenDrawer,
  });

  final bool narrow;
  final bool inCourse;
  final bool loading;
  final bool loggedIn;
  final String? breadcrumb;
  final VoidCallback onRefresh;
  final VoidCallback onToggleLogin;
  final VoidCallback? onOpenDrawer;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final showMenu = narrow && inCourse && onOpenDrawer != null;
    final brandText = (narrow && inCourse)
        ? 'QUANTTIDE STUDIO'
        : 'QUANTTIDE COURSE STUDIO';

    return AppBar(
      titleSpacing: showMenu ? 0 : 20,
      leading: showMenu
          ? IconButton(
              tooltip: '打开导航',
              icon: const Icon(Icons.menu, size: 20),
              onPressed: onOpenDrawer,
            )
          : null,
      title: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: StudioColors.cobalt,
              borderRadius: BorderRadius.all(Radius.circular(4)),
            ),
            child: const Text(
              'Q',
              style: TextStyle(
                color: StudioColors.surface,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            brandText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: StudioColors.ink,
            ),
          ),
          if (breadcrumb != null && breadcrumb!.isNotEmpty) ...[
            const SizedBox(width: 16),
            Container(width: 1, height: 16, color: StudioColors.divider),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                breadcrumb!,
                key: const ValueKey('topbar-breadcrumb'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: StudioColors.muted,
                ),
              ),
            ),
          ] else
            const Spacer(),
        ],
      ),
      actions: [
        IconButton(
          tooltip: '刷新',
          onPressed: loading ? null : onRefresh,
          icon: const Icon(Icons.refresh, size: 20),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16, left: 4),
          child: TextButton.icon(
            onPressed: onToggleLogin,
            icon: Icon(loggedIn ? Icons.logout : Icons.login, size: 18),
            label: Text(loggedIn ? '退出管理员' : '管理员登录'),
          ),
        ),
      ],
    );
  }
}

/// 编辑式眉标（如 `WORKSPACE / COURSES`、`COURSE / 01`）。
class StudioEyebrow extends StatelessWidget {
  const StudioEyebrow(this.text, {super.key, this.color = StudioColors.muted});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
        color: color,
      ),
    );
  }
}

/// 行内校验错误提示（警示红）。
class StudioErrorText extends StatelessWidget {
  const StudioErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: StudioColors.danger,
      ),
    );
  }
}

/// 克制的扁平标签（如验收归属 `课时级`）。
class StudioTag extends StatelessWidget {
  const StudioTag(
    this.label, {
    super.key,
    this.background = StudioColors.softBlue,
    this.foreground = StudioColors.cobalt,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

/// 警示红描边按钮（用于删除等破坏性操作）。
class StudioDangerOutlinedButton extends StatelessWidget {
  const StudioDangerOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      foregroundColor: StudioColors.danger,
      side: const BorderSide(color: StudioColors.danger),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    );
    if (icon != null) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        style: style,
        icon: Icon(icon, size: 18),
        label: Text(label),
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: style,
      child: Text(label),
    );
  }
}

/// 警示红实心按钮（用于确认删除）。
class StudioDangerFilledButton extends StatelessWidget {
  const StudioDangerFilledButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: StudioColors.danger,
        foregroundColor: StudioColors.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
      ),
      child: Text(label),
    );
  }
}

/// 两位序号格式化（1 -> `01`）。
String formatIndex(int index) => index.toString().padLeft(2, '0');
