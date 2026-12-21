import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../domain/enums/app_permission.dart';
import '../../enums/permission_content.dart';

class PermissionPromptView extends StatelessWidget {
  const PermissionPromptView({
    required this.permission,
    required this.onContinue,
    required this.onSkip,
    super.key,
    this.isLoading = false,
  });

  final AppPermission permission;
  final VoidCallback onContinue;
  final VoidCallback onSkip;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    Localizations.localeOf(context);
    return AppContent(
      maxWidth: 560,
      alignment: Alignment.center,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SaddleSpacing.xxxl),
        child: Entrance(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: SaddleTone.accent.soft(c),
                    shape: SaddleRadii.shape(SaddleRadii.xl),
                  ),
                  child: SizedBox.square(
                    dimension: 96,
                    child: Icon(permission.icon, size: 44, color: c.accent),
                  ),
                ),
              ),
              const SizedBox(height: SaddleSpacing.xxl),
              Semantics(
                header: true,
                child: Text(
                  permission.title,
                  key: const Key('permission_title'),
                  textAlign: TextAlign.center,
                  style: t.title2.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(height: SaddleSpacing.md),
              Text(
                permission.messageKey.tr(),
                textAlign: TextAlign.center,
                style: t.body.copyWith(color: c.inkSecondary),
              ),
              const SizedBox(height: SaddleSpacing.xxxl),
              Semantics(
                identifier: 'permission_continue_button',
                liveRegion: isLoading,
                child: SaddleButton(
                  key: const Key('permission_continue_button'),
                  label: LocaleKeys.common_words_continue.tr(),
                  expand: true,
                  loading: isLoading,
                  onPressed: isLoading ? null : onContinue,
                ),
              ),
              const SizedBox(height: SaddleSpacing.md),
              Semantics(
                identifier: 'permission_skip_button',
                child: SaddleButton(
                  key: const Key('permission_skip_button'),
                  label: LocaleKeys.common_sentences_mayBeLater.tr(),
                  variant: SaddleButtonVariant.ghost,
                  expand: true,
                  onPressed: isLoading ? null : onSkip,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
