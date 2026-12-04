import 'package:equatable/equatable.dart';
import 'package:rolodex/data/contact_group.dart';

sealed class ContactGroupsState extends Equatable {
  const ContactGroupsState();
  @override
  List<Object?> get props => const [];
}

final class ContactGroupsLoading extends ContactGroupsState {
  const ContactGroupsLoading();
}

final class ContactGroupsLoaded extends ContactGroupsState {
  const ContactGroupsLoaded(
    this.groups, {
    this.isSaving = false,
    this.saveError,
  });

  final List<ContactGroup> groups;
  final bool isSaving;
  final String? saveError;

  ContactGroupsLoaded copyWith({
    List<ContactGroup>? groups,
    bool? isSaving,
    String? saveError,
    bool clearSaveError = false,
  }) {
    return ContactGroupsLoaded(
      groups ?? this.groups,
      isSaving: isSaving ?? this.isSaving,
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
    );
  }

  @override
  List<Object?> get props => [groups, isSaving, saveError];
}

final class ContactGroupsError extends ContactGroupsState {
  const ContactGroupsError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
