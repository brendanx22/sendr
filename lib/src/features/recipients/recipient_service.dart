import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'recipient.dart';

part 'recipient_service.g.dart';

@riverpod
class RecipientService extends _$RecipientService {
  @override
  List<Recipient> build() {
    return [
      Recipient(
        id: '1',
        name: 'John Doe',
        bankName: 'GTBank',
        accountNumber: '0123456789',
      ),
      Recipient(
        id: '2',
        name: 'Jane Smith',
        bankName: 'Zenith Bank',
        accountNumber: '9876543210',
      ),
    ];
  }

  void addRecipient(Recipient recipient) {
    state = [...state, recipient];
  }

  void updateRecipient(Recipient recipient) {
    state = [
      for (final current in state)
        if (current.id == recipient.id) recipient else current,
    ];
  }

  void removeRecipient(String id) {
    state = state.where((recipient) => recipient.id != id).toList();
  }
}
