import 'dart:async';

import 'package:flutter/material.dart';

import '../core/services/notification_service.dart';
import '../models/pending_launch_model.dart';
import '../models/transacao_model.dart';
import '../repositories/pending_launch_repository.dart';
import 'transacao_viewmodel.dart';

class PendingLaunchViewModel extends ChangeNotifier {
  final PendingLaunchRepository _repository = PendingLaunchRepository();
  final NotificationService _notificationService;
  final DateTime Function() _nowProvider;
  final int _firstAllowedReminderHour;

  Timer? _reminderTimer;

  List<PendingLaunchModel> _pendingLaunches = [];
  bool _isLoading = false;
  bool _isProcessing = false;

  PendingLaunchViewModel({
    NotificationService? notificationService,
    DateTime Function()? nowProvider,
    int firstAllowedReminderHour = 8,
  }) : _notificationService = notificationService ?? NotificationService(),
       _nowProvider = nowProvider ?? DateTime.now,
       _firstAllowedReminderHour = firstAllowedReminderHour;

  List<PendingLaunchModel> get pendingLaunches =>
      List.unmodifiable(_pendingLaunches);
  bool get isLoading => _isLoading;
  bool get isProcessing => _isProcessing;

  List<PendingLaunchModel> get queuedLaunches => _pendingLaunches
      .where((item) => item.status == PendingLaunchStatus.queued)
      .toList(growable: false);

  List<PendingLaunchModel> get deferredLaunches => _pendingLaunches
      .where((item) => item.status == PendingLaunchStatus.deferred)
      .toList(growable: false);

  PendingLaunchModel? get activeNotice {
    if (queuedLaunches.isEmpty) return null;
    return queuedLaunches.first;
  }

  int get unresolvedCount => _pendingLaunches.length;
  bool get hasPendingLaunches => _pendingLaunches.isNotEmpty;

  Future<void> initialize() async {
    startReminderMonitoring();
    await carregarPendencias();
  }

  void startReminderMonitoring({
    Duration interval = const Duration(minutes: 1),
  }) {
    _reminderTimer?.cancel();
    _reminderTimer = Timer.periodic(interval, (_) async {
      await processarLembretesPendentes();
    });
  }

  Future<void> processarLembretesPendentes() async {
    final atualizadas = await _repository.reativarPendenciasComLembreteVencido(
      now: _nowProvider(),
    );
    if (atualizadas > 0) {
      await carregarPendencias();
    }
  }

  Future<void> carregarPendencias() async {
    _isLoading = true;
    notifyListeners();

    _pendingLaunches = await _repository.listarPendentes();
    _ordenarPendencias();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> adiarAvisoAtivo() async {
    final notice = activeNotice;
    if (notice?.id == null || _isProcessing) return;

    _isProcessing = true;
    notifyListeners();

    try {
      final agora = _nowProvider();
      final proximoLembrete = _calcularProximoLembrete(agora);

      await _repository.atualizarAdiamento(
        id: notice!.id!,
        deferredAt: agora,
        remindAt: proximoLembrete,
      );

      final notificationId = _notificationIdForNotice(notice);
      await _notificationService.cancelNotification(notificationId);
      await _notificationService.scheduleNotification(
        id: notificationId,
        title: 'Lançamento pendente',
        body: '${notice.description} está aguardando sua confirmação.',
        scheduledDate: proximoLembrete,
        payload: 'pending_launch:${notice.id}',
      );
    } finally {
      _isProcessing = false;
      await carregarPendencias();
    }
  }

  Future<void> lancarAvisoAtivo(TransacaoViewModel transacaoViewModel) async {
    final notice = activeNotice;
    if (notice == null) return;

    await lancarAviso(notice, transacaoViewModel);
  }

  Future<void> lancarAviso(
    PendingLaunchModel notice,
    TransacaoViewModel transacaoViewModel,
  ) async {
    if (notice.id == null || _isProcessing) return;

    _isProcessing = true;
    notifyListeners();

    try {
      await transacaoViewModel.adicionarTransacao(_toTransaction(notice));
      await _repository.excluir(notice.id!);
      await _notificationService.cancelNotification(
        _notificationIdForNotice(notice),
      );
    } finally {
      _isProcessing = false;
      await carregarPendencias();
    }
  }

  TransacaoModel _toTransaction(PendingLaunchModel notice) {
    return TransacaoModel(
      descricao: notice.description,
      valor: notice.amount,
      data: notice.transactionDate,
      categoriaId: notice.categoryId,
      tipo: notice.transactionType,
      formaPagamento: notice.paymentMethod,
      cartaoCreditoId: notice.creditCardId,
      foodCardId: notice.foodCardId,
      quantidadeParcelas: notice.installmentTotal ?? 1,
      origem: notice.sourceType == PendingLaunchSourceType.recurring
          ? 'recorrencia'
          : 'parcelamento',
      recorrente: true,
    );
  }

  void _ordenarPendencias() {
    _pendingLaunches.sort((a, b) {
      final prioridadeA = _prioridadePorData(_parseDate(a.transactionDate));
      final prioridadeB = _prioridadePorData(_parseDate(b.transactionDate));

      if (prioridadeA != prioridadeB) {
        return prioridadeA.compareTo(prioridadeB);
      }

      final dataA = _parseDate(a.transactionDate);
      final dataB = _parseDate(b.transactionDate);

      final cmpData = dataA.compareTo(dataB);
      if (cmpData != 0) return cmpData;

      final cmpStatus = a.status.index.compareTo(b.status.index);
      if (cmpStatus != 0) return cmpStatus;

      return a.createdAt.compareTo(b.createdAt);
    });
  }

  int _prioridadePorData(DateTime data) {
    final hoje = _normalizarData(_nowProvider());
    final d = _normalizarData(data);

    if (d.isBefore(hoje)) return 0;
    if (_isSameDay(d, hoje)) return 1;

    final amanha = hoje.add(const Duration(days: 1));
    if (_isSameDay(d, amanha)) return 2;

    return 3;
  }

  DateTime _calcularProximoLembrete(DateTime agora) {
    final candidato = agora.add(const Duration(hours: 3));
    if (_isSameDay(candidato, agora)) {
      return candidato;
    }

    return DateTime(
      candidato.year,
      candidato.month,
      candidato.day,
      _firstAllowedReminderHour,
    );
  }

  int _notificationIdForNotice(PendingLaunchModel notice) {
    final key =
        '${notice.sourceType.name}|${notice.sourceId}|${notice.transactionDate}|${notice.installmentNumber ?? 0}';
    return key.hashCode.abs();
  }

  DateTime _parseDate(String value) {
    return DateTime.tryParse(value) ?? _nowProvider();
  }

  DateTime _normalizarData(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    super.dispose();
  }
}
