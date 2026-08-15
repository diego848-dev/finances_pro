import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ai/models/financial_ai_models.dart';
import '../../viewmodels/ai_assistant_viewmodel.dart';

class AIAssistantPage extends StatefulWidget {
  const AIAssistantPage({super.key});

  @override
  State<AIAssistantPage> createState() => _AIAssistantPageState();
}

class _AIAssistantPageState extends State<AIAssistantPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _tipTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<AIAssistantViewModel>().initialize();
      _tipTimer ??= Timer.periodic(const Duration(seconds: 18), (_) {
        if (!mounted) return;
        context.read<AIAssistantViewModel>().advanceSmartTip();
      });
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(BuildContext context) async {
    final message = _messageController.text;
    if (message.trim().isEmpty) return;

    _messageController.clear();
    await context.read<AIAssistantViewModel>().sendMessage(message);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent + 120,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.background,
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, size: 18),
            SizedBox(width: 8),
            Text('Assistente Financeiro'),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cs.surface, cs.background],
          ),
        ),
        child: Consumer<AIAssistantViewModel>(
          builder: (context, viewModel, child) {
            return Column(
              children: [
                _buildSmartTipsHeader(viewModel),
                _buildQuickSuggestions(context, viewModel),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    itemCount: viewModel.messages.length,
                    itemBuilder: (context, index) {
                      final message = viewModel.messages[index];
                      return _buildMessageBubble(message);
                    },
                  ),
                ),
                _buildComposer(context, viewModel),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSmartTipsHeader(AIAssistantViewModel viewModel) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final currentTip = viewModel.currentSmartTip;
    final tipText =
        (currentTip?.message ??
                'Analisando todo o histórico financeiro para montar dicas confiáveis...')
            .trim();
    final tipTitle = currentTip?.title ?? 'Dicas Inteligentes';
    final tipsCount = viewModel.smartTips.length;

    return Column(
      children: [
        // Status de conexão
        Container(
          margin: const EdgeInsets.fromLTRB(14, 6, 14, 0),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: viewModel.isOnline
                ? cs.primaryContainer.withOpacity(0.08)
                : cs.surfaceVariant.withOpacity(0.06),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
            border: Border(
              top: BorderSide(
                color: viewModel.isOnline
                    ? cs.primaryContainer.withOpacity(0.22)
                    : cs.surfaceVariant.withOpacity(0.22),
              ),
              left: BorderSide(
                color: viewModel.isOnline
                    ? cs.primaryContainer.withOpacity(0.22)
                    : cs.surfaceVariant.withOpacity(0.22),
              ),
              right: BorderSide(
                color: viewModel.isOnline
                    ? cs.primaryContainer.withOpacity(0.22)
                    : cs.surfaceVariant.withOpacity(0.22),
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                viewModel.connectionStatusText,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: viewModel.isOnline ? cs.primary : cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (viewModel.isOnline)
                Text(
                  'Powered by ChatGPT',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.primary.withOpacity(0.9),
                    fontSize: 11,
                  ),
                )
              else
                Text(
                  'Modo Local',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant.withOpacity(0.9),
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ),
        // Insight header
        Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.surfaceVariant,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
            border: Border(
              left: BorderSide(color: cs.outline.withOpacity(0.12)),
              right: BorderSide(color: cs.outline.withOpacity(0.12)),
              bottom: BorderSide(color: cs.outline.withOpacity(0.12)),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.insights_outlined,
                  size: 16,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tipTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, animation) {
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.08, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: SizedBox(
                        key: ValueKey<String>(tipText),
                        height: 62,
                        child: AutoScrollingTipText(
                          text: tipText,
                          style:
                              theme.textTheme.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontSize: 13,
                                height: 1.25,
                              ) ??
                              TextStyle(
                                color: cs.onSurfaceVariant,
                                fontSize: 13,
                                height: 1.25,
                              ),
                        ),
                      ),
                    ),
                    if (tipsCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '1 dica por vez • $tipsCount dica(s) disponível(is)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant.withOpacity(0.85),
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: viewModel.isLoadingTips
                    ? null
                    : () {
                        viewModel.refreshSmartTips(force: true);
                      },
                icon: viewModel.isLoadingTips
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: cs.onSurface,
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickSuggestions(
    BuildContext context,
    AIAssistantViewModel viewModel,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemBuilder: (context, index) {
          final suggestion = viewModel.quickSuggestions[index];
          return ActionChip(
            side: BorderSide(color: cs.outline.withOpacity(0.14)),
            backgroundColor: cs.surfaceVariant,
            label: Text(
              suggestion,
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () async {
              await context.read<AIAssistantViewModel>().sendMessage(
                suggestion,
              );
              _scrollToBottom();
            },
          );
        },
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemCount: viewModel.quickSuggestions.length,
      ),
    );
  }

  Widget _buildMessageBubble(AIChatMessage message) {
    final isUser = message.role == AIMessageRole.user;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: isUser
              ? Theme.of(context).colorScheme.surface
              : Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.3),
            ),
            const SizedBox(height: 6),
            Text(
              _formatTime(message.createdAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(BuildContext context, AIAssistantViewModel viewModel) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outline.withOpacity(0.08))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 4,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: 'Pergunte algo sobre suas finanças...',
                  hintStyle: TextStyle(
                    color: cs.onSurfaceVariant.withOpacity(0.75),
                  ),
                  filled: true,
                  fillColor: cs.surfaceVariant,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: cs.outline.withOpacity(0.14)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: cs.outline.withOpacity(0.14)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: cs.primary.withOpacity(0.34)),
                  ),
                ),
                onSubmitted: (_) => _sendMessage(context),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 48,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: viewModel.isSending
                    ? null
                    : () => _sendMessage(context),
                child: viewModel.isSending
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.arrow_upward_rounded, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime value) {
    final hh = value.hour.toString().padLeft(2, '0');
    final mm = value.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class AutoScrollingTipText extends StatefulWidget {
  const AutoScrollingTipText({
    super.key,
    required this.text,
    required this.style,
  });

  final String text;
  final TextStyle style;

  @override
  State<AutoScrollingTipText> createState() => _AutoScrollingTipTextState();
}

class _AutoScrollingTipTextState extends State<AutoScrollingTipText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late Animation<double> _animation;
  bool _hasOverflow = false;
  double _textHeight = 0;
  double _availableHeight = 0;
  bool _isVisibleOnScreen = true;
  bool _visibilityCheckScheduled = false;
  Size? _lastLayoutSize;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this);
    _animation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _updateLayout(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.start,
      maxLines: null,
    );
    painter.layout(maxWidth: width);
    final textHeight = painter.height;
    final availableHeight = constraints.maxHeight;

    if (textHeight != _textHeight || availableHeight != _availableHeight) {
      _textHeight = textHeight;
      _availableHeight = availableHeight;
      _updateAnimationState();
    }
  }

  void _updateAnimationState() {
    final scrollDistance = (_textHeight - _availableHeight).clamp(
      0.0,
      double.infinity,
    );
    final hasOverflow = scrollDistance > 1.0;

    if (!hasOverflow) {
      if (_animationController.isAnimating) {
        _animationController.stop();
      }
      setState(() {
        _hasOverflow = false;
        _animation = Tween<double>(begin: 0, end: 0).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );
      });
      return;
    }

    if (!_hasOverflow || _animation.value != scrollDistance) {
      final duration = Duration(
        milliseconds: (3800 + scrollDistance * 55).clamp(2600, 9000).toInt(),
      );
      _animationController.duration = duration;
      _animation = Tween<double>(begin: 0, end: scrollDistance).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
      );
      _hasOverflow = true;
    }

    if (_isVisibleOnScreen) {
      _animationController.repeat(reverse: true);
    } else {
      _animationController.stop();
    }
    _scheduleVisibilityCheck();
  }

  void _scheduleVisibilityCheck() {
    if (_visibilityCheckScheduled) return;
    _visibilityCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilityCheckScheduled = false;
      _checkVisibility();
    });
  }

  void _checkVisibility() {
    if (!mounted) return;
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.attached) return;

    final topLeft = renderBox.localToGlobal(Offset.zero);
    final bottomRight = renderBox.localToGlobal(
      Offset(renderBox.size.width, renderBox.size.height),
    );
    final screenHeight = MediaQuery.of(context).size.height;
    final isVisible = bottomRight.dy > 0 && topLeft.dy < screenHeight;

    if (isVisible != _isVisibleOnScreen) {
      _isVisibleOnScreen = isVisible;
      if (_hasOverflow) {
        if (_isVisibleOnScreen) {
          _animationController.repeat(reverse: true);
        } else {
          _animationController.stop();
        }
      }
    }

    if (_animationController.isAnimating) {
      _scheduleVisibilityCheck();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final currentLayoutSize = Size(
          constraints.maxWidth,
          constraints.maxHeight,
        );
        if (_lastLayoutSize != currentLayoutSize) {
          _lastLayoutSize = currentLayoutSize;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _updateLayout(constraints);
            }
          });
        }

        return ClipRect(
          child: AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, -_animation.value),
                child: child,
              );
            },
            child: Align(
              alignment: Alignment.topLeft,
              child: Text(
                widget.text,
                style: widget.style,
                textAlign: TextAlign.start,
              ),
            ),
          ),
        );
      },
    );
  }
}
