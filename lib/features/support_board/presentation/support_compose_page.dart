// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/privacy_policy.dart';
import '../application/support_board_providers.dart';
import '../domain/support_board.dart';
import 'support_board_widgets.dart';

class SupportComposePage extends ConsumerStatefulWidget {
  const SupportComposePage({
    super.key,
    this.post_id,
    this.launch_external = launchExternalPage,
  });

  final String? post_id;
  final ExternalPageLauncher launch_external;

  @override
  ConsumerState<SupportComposePage> createState() => _SupportComposePageState();
}

class _SupportComposePageState extends ConsumerState<SupportComposePage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _title_focus = FocusNode();
  final _body_focus = FocusNode();

  SupportCategory _category = SupportCategory.bug;
  bool _publish = true;
  bool _saving = false;
  bool _asking_terms = false;
  bool _confirming = false;
  bool _checked_fields = false;
  SupportDraft? _last_draft;
  String? _request_key;
  String? _error;
  Timer? _retry_timer;

  bool get _is_reply => widget.post_id != null;
  bool get _has_input => _title.text.isNotEmpty || _body.text.isNotEmpty;

  @override
  void dispose() {
    _retry_timer?.cancel();
    _title.dispose();
    _body.dispose();
    _title_focus.dispose();
    _body_focus.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_saving || _confirming) return;
    _confirming = true;
    final discard =
        !_has_input ||
        await confirmSupportAction(
          context,
          title: '작성을 그만할까요?',
          message: '입력한 내용이 지워집니다.',
          action: '나가기',
          destructive: true,
        );
    _confirming = false;
    if (mounted && discard) Navigator.of(context).pop();
  }

  Future<bool> _agreeToTerms(SupportTerms terms) async =>
      await showCupertinoDialog<bool>(
        context: context,
        useRootNavigator: false,
        builder: (dialog_context) => CupertinoAlertDialog(
          title: const Text('게시판 이용 규칙'),
          content: const Text('문의와 추가 설명을 보내려면 이용 규칙을 읽고 동의해 주세요.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => openExternalPage(
                dialog_context,
                url: terms.url,
                page_name: '게시판 이용 규칙',
                launcher: widget.launch_external,
                use_root_navigator: false,
              ),
              child: const Text('이용 규칙 보기'),
            ),
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialog_context).pop(false),
              child: const Text('나중에'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(dialog_context).pop(true),
              child: const Text('동의하고 보내기'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _submit() async {
    if (_saving || _retry_timer?.isActive == true) return;
    setState(() {
      _checked_fields = true;
      _error = null;
    });
    if (!_is_reply && _fieldError(_title.text, 100) != null) {
      _title_focus.requestFocus();
      return;
    }
    if (_fieldError(_body.text, _is_reply ? 2000 : 4000) != null) {
      _body_focus.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    final draft = (
      category: _category,
      title: _title.text.trim(),
      body: _body.text.trim(),
      publish: !_is_reply && _publish,
    );
    if (draft != _last_draft) {
      _last_draft = draft;
      _request_key = const Uuid().v4();
    }

    final account_id = ref.read(supportAccountProvider);
    bool isCurrentAccount() =>
        mounted &&
        account_id != null &&
        ref.read(supportAccountProvider) == account_id;

    setState(() => _saving = true);
    try {
      final capability = await ref.read(supportCapabilitiesProvider.future);
      if (!isCurrentAccount()) return;
      final terms = capability.terms;
      if (capability.mode != SupportBoardMode.open || terms == null) {
        setState(() => _error = '현재 문의와 추가 설명을 보낼 수 없습니다.');
        return;
      }

      final repository = ref.read(supportRepositoryProvider);
      if (!terms.accepted) {
        setState(() => _asking_terms = true);
        if (!await _agreeToTerms(terms) || !isCurrentAccount()) return;
        setState(() => _asking_terms = false);
        await repository.acceptTerms(terms.version);
        if (!isCurrentAccount()) return;
        ref.invalidate(supportCapabilitiesProvider);
      }

      final reply_to = widget.post_id;
      final String post_id;
      if (reply_to == null) {
        post_id = await repository.createPost(draft, _request_key!);
      } else {
        await repository.addReply(reply_to, draft.body, _request_key!);
        post_id = reply_to;
      }
      if (mounted && isCurrentAccount()) Navigator.of(context).pop(post_id);
    } catch (error) {
      if (!isCurrentAccount()) return;
      if (error is ApiException) _handleApiFailure(error);
      setState(() => _error = supportErrorText(error));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _asking_terms = false;
        });
      }
    }
  }

  void _handleApiFailure(ApiException error) {
    switch (error.code) {
      case 'SUPPORT_TERMS_REQUIRED':
      case 'SUPPORT_TERMS_UPDATED':
      case 'SUPPORT_BOARD_DISABLED':
      case 'SUPPORT_BOARD_READ_ONLY':
        ref.invalidate(supportCapabilitiesProvider);
      case 'SUPPORT_POST_CLOSED':
      case 'SUPPORT_POST_NOT_FOUND':
      case 'SUPPORT_WRITE_RESTRICTED':
        if (widget.post_id case final post_id?) {
          ref.invalidate(
            supportThreadProvider((post_id: post_id, focus_reply_id: null)),
          );
        }
        if (error.statusCode == 404) ref.invalidate(supportPostsProvider);
      case 'IDEMPOTENCY_CONFLICT':
        _last_draft = null;
    }
    if (error.statusCode == 429 && error.retry_after_seconds != null) {
      _retry_timer?.cancel();
      _retry_timer = Timer(Duration(seconds: error.retry_after_seconds!), () {
        if (mounted) setState(() => _error = null);
      });
    }
  }

  String? _fieldError(String text, int limit) {
    final value = text.trim();
    if (value.isEmpty) return '내용을 입력해 주세요.';
    if (value.runes.length > limit) return '$limit 글자 이내로 입력해 주세요.';
    if (value.runes.any(
      (code) =>
          code < 32 && code != 9 && code != 10 && code != 13 ||
          code == 127 ||
          code >= 0xd800 && code <= 0xdfff,
    )) {
      return '입력에 사용할 수 없는 문자가 포함되어 있습니다.';
    }
    return null;
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required FocusNode focus,
    required int limit,
    required int lines,
  }) {
    final error = _checked_fields ? _fieldError(controller.text, limit) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: AppTheme.of(
                    context,
                  ).heading_small.copyWith(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SupportNotice('${controller.text.trim().runes.length}/$limit'),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: ListenableBuilder(
            listenable: focus,
            builder: (context, _) => CupertinoTextField(
              controller: controller,
              focusNode: focus,
              enabled: !_saving,
              placeholder: hint,
              placeholderStyle: AppTheme.of(
                context,
              ).body_large.copyWith(color: AppTheme.of(context).outline_color),
              minLines: lines,
              maxLines: lines == 1 ? 1 : null,
              keyboardType: lines == 1
                  ? TextInputType.text
                  : TextInputType.multiline,
              textInputAction: lines == 1
                  ? TextInputAction.next
                  : TextInputAction.newline,
              onSubmitted: lines == 1
                  ? (_) => _body_focus.requestFocus()
                  : null,
              padding: AppTheme.card_insets,
              decoration: BoxDecoration(
                color: AppTheme.of(context).surface_color,
                borderRadius: AppTheme.input_border_radius,
                border: Border.all(
                  color: switch ((error != null, focus.hasFocus)) {
                    (true, _) => AppTheme.of(context).error_text_color,
                    (_, true) => AppTheme.of(context).primary_color,
                    _ => AppTheme.of(context).outline_variant_color,
                  },
                  width: focus.hasFocus ? 2 : 1,
                ),
              ),
              style: AppTheme.of(context).body_large,
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 4),
          SupportNotice(error, error: true),
        ],
      ],
    );
  }

  Future<void> _pickCategory() async {
    final selection = await selectSupportCategory(context, selected: _category);
    final category = selection?.category;
    if (!mounted || _saving || category == null) return;
    setState(() => _category = category);
  }

  @override
  Widget build(BuildContext context) {
    final capability = ref.watch(supportCapabilitiesProvider);
    final can_send = capability.asData?.value.mode == SupportBoardMode.open;
    final keyboard_open = MediaQuery.viewInsetsOf(context).bottom > 0;
    final field_label = AppTheme.of(
      context,
    ).heading_small.copyWith(fontSize: 16);

    final submit = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_error case final message?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SupportNotice(message, error: true),
          ),
        if (capability.hasError)
          CupertinoButton(
            minimumSize: support_button_size,
            onPressed: () => ref.invalidate(supportCapabilitiesProvider),
            child: const Text('다시 시도'),
          ),
        if (!can_send && capability.hasValue)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: SupportNotice('현재 문의와 추가 설명을 보낼 수 없습니다.'),
          ),
        SupportPrimaryAction(
          label: _is_reply ? '추가 설명 보내기' : '문의 보내기',
          on_pressed: !can_send || _saving || _retry_timer?.isActive == true
              ? null
              : _submit,
          busy: _saving && !_asking_terms,
        ),
      ],
    );

    return PopScope<String>(
      canPop: !_saving && !_has_input,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _close();
      },
      child: SupportScaffold(
        title: _is_reply ? '추가 설명' : '문의 작성',
        on_back: _close,
        footer: keyboard_open ? null : submit,
        slivers: [
          SupportSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: CupertinoButton(
                    minimumSize: support_button_size,
                    padding: const EdgeInsets.only(left: 8),
                    onPressed: _saving
                        ? null
                        : () => openCustomerSupport(
                            context,
                            launcher: widget.launch_external,
                          ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text('고객지원')),
                        SizedBox(width: 6),
                        ExcludeSemantics(
                          child: Icon(CupertinoIcons.arrow_up_right, size: 14),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_is_reply)
                  Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: SupportPanel(
                      color: AppTheme.of(context).info_container_color,
                      child: SupportNotice('추가 설명은 비공개로 전송됩니다.'),
                    ),
                  )
                else ...[
                  const SizedBox(height: 4),
                  ExcludeSemantics(child: Text('문의 유형', style: field_label)),
                  const SizedBox(height: 8),
                  Semantics(
                    label: '문의 유형',
                    child: SupportSelector(
                      value: _category.label,
                      expand: true,
                      on_pressed: _saving ? null : _pickCategory,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacing_lg),
                  _field(
                    label: '제목',
                    hint: '문의 내용을 한 줄로 요약해 주세요.',
                    controller: _title,
                    focus: _title_focus,
                    limit: 100,
                    lines: 1,
                  ),
                  const SizedBox(height: AppTheme.spacing_lg),
                ],
                _field(
                  label: _is_reply ? '추가 설명 내용' : '문의 내용',
                  hint: _is_reply
                      ? '추가로 전달할 내용을 적어 주세요.'
                      : '어떤 도움이 필요한지 알려 주세요.',
                  controller: _body,
                  focus: _body_focus,
                  limit: _is_reply ? 2000 : 4000,
                  lines: 4,
                ),
                if (!_is_reply) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: ExcludeSemantics(
                            child: Text(
                              '공개',
                              style: AppTheme.of(context).body_medium,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          label: '문의 공개',
                          hint: _publish ? '승인 후 익명으로 공개됩니다.' : null,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: CupertinoSwitch(
                              value: _publish,
                              activeTrackColor: AppTheme.of(
                                context,
                              ).primary_color,
                              onChanged: _saving
                                  ? null
                                  : (value) => setState(() => _publish = value),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (keyboard_open) ...[
                  const SizedBox(height: AppTheme.spacing_lg),
                  submit,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
