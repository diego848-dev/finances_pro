import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/pending_launch_model.dart';
import '../../viewmodels/pending_launch_viewmodel.dart';
import '../../viewmodels/transacao_viewmodel.dart';

class PendingLaunchNoticeHost extends StatefulWidget {
  const PendingLaunchNoticeHost({super.key});

  @override
  State<PendingLaunchNoticeHost> createState() =>
      _PendingLaunchNoticeHostState();
}

class _PendingLaunchNoticeHostState extends State<PendingLaunchNoticeHost> {
  int? _lastPlayedNoticeId;

  @override
  Widget build(BuildContext context) {
    return Consumer2<PendingLaunchViewModel, TransacaoViewModel>(
      builder: (context, pendingViewModel, transacaoViewModel, child) {
        final notice = pendingViewModel.activeNotice;

        if (notice?.id != null && notice!.id != _lastPlayedNoticeId) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (!mounted || notice.id == _lastPlayedNoticeId) return;
            _lastPlayedNoticeId = notice.id;
            await SystemSound.play(SystemSoundType.click);
            await HapticFeedback.vibrate();
          });
        }

        return IgnorePointer(
          ignoring: notice == null,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final offsetAnimation = Tween<Offset>(
                      begin: const Offset(0, -0.18),
                      end: Offset.zero,
                    ).animate(animation);

                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: offsetAnimation,
                        child: child,
                      ),
                    );
                  },
                  child: notice == null
                      ? const SizedBox.shrink(key: ValueKey('empty-notice'))
                      : _PendingLaunchNoticeCard(
                          key: ValueKey(notice.id),
                          notice: notice,
                          isProcessing: pendingViewModel.isProcessing,
                          onLaunch: () async {
                            await pendingViewModel.lancarAvisoAtivo(
                              transacaoViewModel,
                            );
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Row(
                                  children: [
                                    Icon(Icons.check_circle_outline),
                                    SizedBox(width: 8),
                                    Text('Lançamento realizado com sucesso'),
                                  ],
                                ),
                                behavior: SnackBarBehavior.floating,
                                duration: Duration(milliseconds: 1600),
                              ),
                            );
                          },
                          onLater: pendingViewModel.adiarAvisoAtivo,
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PendingLaunchNoticeCard extends StatelessWidget {
  final PendingLaunchModel notice;
  final bool isProcessing;
  final Future<void> Function() onLaunch;
  final Future<void> Function() onLater;

  const _PendingLaunchNoticeCard({
    super.key,
    required this.notice,
    required this.isProcessing,
    required this.onLaunch,
    required this.onLater,
  });

  @override
  Widget build(BuildContext context) {
    final color = notice.isRevenue
        ? const Color(0xFF2E7D32)
        : const Color(0xFFC62828);
    final subtitle = notice.isRevenue ? 'Receita pendente' : 'Despesa pendente';

    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 560),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withValues(alpha: 0.18)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    notice.isRevenue
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notice.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${notice.sourceLabel} em ${_formatDate(notice.transactionDate)}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              _formatCurrency(notice.amount),
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isProcessing ? null : onLater,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Mais tarde'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: isProcessing ? null : onLaunch,
                    style: FilledButton.styleFrom(
                      backgroundColor: color,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: isProcessing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Lançar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double value) {
    return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}
