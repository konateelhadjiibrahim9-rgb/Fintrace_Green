import 'package:fin_trace/data/models/invoice_model.dart';
import 'package:fin_trace/data/repositories/invoice_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final invoiceRepositoryProvider = Provider<InvoiceRepository>((ref) {
  return InvoiceRepository();
});

final invoicesProvider = StreamProvider.family<List<InvoiceModel>, String>((
  ref,
  userId,
) {
  final repository = ref.watch(invoiceRepositoryProvider);
  return repository.streamByUserId(userId);
});

final pendingInvoicesProvider =
    FutureProvider.family<List<InvoiceModel>, String>((ref, userId) {
      final repository = ref.watch(invoiceRepositoryProvider);
      return repository.getPendingByUserId(userId);
    });

final overdueInvoicesProvider =
    FutureProvider.family<List<InvoiceModel>, String>((ref, userId) {
      final repository = ref.watch(invoiceRepositoryProvider);
      return repository.getOverdueByUserId(userId);
    });

class InvoiceNotifier extends StateNotifier<AsyncValue<List<InvoiceModel>>> {
  final InvoiceRepository _repository;

  InvoiceNotifier(this._repository) : super(const AsyncValue.loading());

  Future<void> loadInvoices(String userId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getByUserId(userId));
  }

  Future<void> create(InvoiceModel invoice) async {
    final previous = state;
    try {
      final created = await _repository.create(invoice);
      if (state.hasValue) {
        state = AsyncValue.data([...state.value!, created]);
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> update(InvoiceModel invoice) async {
    final previous = state;
    try {
      final updated = await _repository.update(invoice);
      if (state.hasValue) {
        final list = state.value!;
        final index = list.indexWhere((i) => i.id == invoice.id);
        if (index >= 0) {
          list[index] = updated;
          state = AsyncValue.data([...list]);
        }
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> markAsPaid(
    String userId,
    String invoiceId,
    String? paymentNote,
  ) async {
    final previous = state;
    try {
      await _repository.markAsPaid(userId, invoiceId, paymentNote);
      if (state.hasValue) {
        final list = state.value!;
        final index = list.indexWhere((i) => i.id == invoiceId);
        if (index >= 0) {
          list[index] = list[index].copyWith(
            status: 'PAID',
            paidAt: DateTime.now(),
            paymentNote: paymentNote,
          );
          state = AsyncValue.data([...list]);
        }
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> delete(String userId, String invoiceId) async {
    final previous = state;
    try {
      await _repository.delete(userId, invoiceId);
      if (state.hasValue) {
        state = AsyncValue.data(
          state.value!.where((i) => i.id != invoiceId).toList(),
        );
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }
}

final invoiceNotifierProvider =
    StateNotifierProvider<InvoiceNotifier, AsyncValue<List<InvoiceModel>>>(
      (ref) => InvoiceNotifier(ref.watch(invoiceRepositoryProvider)),
    );
