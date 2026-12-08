import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Feedback ViewModel/feedback_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/haptics.dart';

/// Opens the feedback form; [draft] fills it in (from the AI chat).
Future<void> openFeedbackView(
  NavigatorState navigator, {
  FeedbackDraft? draft,
  FeedbackSource source = FeedbackSource.settings,
}) => navigator.push(
  MaterialPageRoute<void>(
    builder: (_) => FeedbackView(draft: draft, source: source),
  ),
);

String feedbackTopicLabel(AppLocalizations l10n, FeedbackTopic topic) =>
    switch (topic) {
      FeedbackTopic.aiAssistant => l10n.feedbackTopicAi,
      FeedbackTopic.reminders => l10n.feedbackTopicReminders,
      FeedbackTopic.safety => l10n.feedbackTopicSafety,
      FeedbackTopic.messages => l10n.feedbackTopicMessages,
      FeedbackTopic.health => l10n.feedbackTopicHealth,
      FeedbackTopic.other => l10n.feedbackTopicOther,
    };

/// The feedback form, in large type: what it is about, how happy the user
/// is (five faces), and what went wrong or could be better.
class FeedbackView extends StatefulWidget {
  const FeedbackView({
    super.key,
    this.draft,
    this.source = FeedbackSource.settings,
  });

  final FeedbackDraft? draft;
  final FeedbackSource source;

  @override
  State<FeedbackView> createState() => _FeedbackViewState();
}

class _FeedbackViewState extends State<FeedbackView> {
  late FeedbackTopic _topic = widget.draft?.topic ?? FeedbackTopic.other;
  late final TextEditingController _message = TextEditingController(
    text: widget.draft?.message ?? '',
  );
  int? _rating;
  bool _includeChat = false;

  static const List<(int, IconData)> _faces = [
    (1, Icons.sentiment_very_dissatisfied_rounded),
    (2, Icons.sentiment_dissatisfied_rounded),
    (3, Icons.sentiment_neutral_rounded),
    (4, Icons.sentiment_satisfied_rounded),
    (5, Icons.sentiment_very_satisfied_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _message.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  String _faceLabel(AppLocalizations l10n, int rating) => switch (rating) {
    1 => l10n.feedbackRating1,
    2 => l10n.feedbackRating2,
    3 => l10n.feedbackRating3,
    4 => l10n.feedbackRating4,
    _ => l10n.feedbackRating5,
  };

  Future<void> _send() async {
    Haptics.confirm();
    final l10n = context.l10n;
    final sent = await context.read<FeedbackViewModel>().submit(
      topic: _topic,
      rating: _rating,
      message: _message.text,
      includeChat: _includeChat,
      source: widget.source,
    );
    if (!mounted) return;
    if (!sent) {
      showAppSnackBar(context, l10n.feedbackNeedSomething, isError: true);
      return;
    }
    showAppSnackBar(context, l10n.feedbackThanks);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final feedback = context.watch<FeedbackViewModel>();
    final chat = feedback.chatPreview;
    final canSend = FeedbackViewModel.canSend(
      rating: _rating,
      message: _message.text,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.feedbackTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.feedbackIntro, style: const TextStyle(fontSize: 18)),
            SectionHeader(
              l10n.feedbackTopicQuestion,
              icon: Icons.topic_rounded,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in FeedbackTopic.values)
                  ChoiceChip(
                    label: Text(
                      feedbackTopicLabel(l10n, t),
                      style: const TextStyle(fontSize: 17),
                    ),
                    selected: _topic == t,
                    onSelected: (_) => setState(() => _topic = t),
                  ),
              ],
            ),
            SectionHeader(
              l10n.feedbackRatingQuestion,
              icon: Icons.emoji_emotions_rounded,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (value, icon) in _faces)
                  Semantics(
                    selected: _rating == value,
                    button: true,
                    label: _faceLabel(l10n, value),
                    excludeSemantics: true,
                    child: IconButton(
                      iconSize: 44,
                      tooltip: _faceLabel(l10n, value),
                      onPressed: () {
                        Haptics.select();
                        setState(() => _rating = value);
                      },
                      icon: Icon(
                        icon,
                        color: _rating == value
                            ? (value <= 2
                                  ? AppTheme.sosRed
                                  : value == 3
                                  ? AppTheme.orangeDark
                                  : AppTheme.safeGreen)
                            : AppTheme.mutedText,
                      ),
                    ),
                  ),
              ],
            ),
            if (_rating != null)
              Text(
                _faceLabel(l10n, _rating!),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            SectionHeader(
              l10n.feedbackMessageQuestion,
              icon: Icons.edit_rounded,
            ),
            TextField(
              controller: _message,
              minLines: 4,
              maxLines: 8,
              maxLength: FeedbackRepository.maxLength,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 18),
              decoration: InputDecoration(
                hintText: l10n.feedbackMessageHint,
                border: const OutlineInputBorder(),
              ),
            ),
            if (chat.isNotEmpty)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _includeChat,
                onChanged: (v) => setState(() => _includeChat = v ?? false),
                title: Text(l10n.feedbackIncludeChat),
                subtitle: Text(l10n.feedbackIncludeChatHint(chat.length)),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: feedback.isSending || !canSend ? null : _send,
              icon: const Icon(Icons.send_rounded),
              label: Text(l10n.feedbackSend),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.feedbackPrivacy,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}
