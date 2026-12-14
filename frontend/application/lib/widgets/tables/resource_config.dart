import 'package:flutter/material.dart';

import '../../models/base_model.dart';

typedef Loader<T> = Future<List<T>> Function();

/// A value shown in the detail view (and as a table column when [column]).
class InfoField<T> {
  const InfoField(this.label, this.value, {this.column = false});

  final String label;
  final String? Function(T item) value;
  final bool column;
}

/// An operation on one record. [run] returns true when data changed.
class ItemAction<T> {
  const ItemAction({
    required this.label,
    required this.icon,
    required this.run,
    this.visible,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final Future<bool> Function(BuildContext context, T item) run;
  final bool Function(T item)? visible;
  final bool danger;
}

/// An operation on the whole list (create, generate, ...).
class ListAction {
  const ListAction(this.label, this.icon, this.run);

  final String label;
  final IconData icon;
  final Future<bool> Function(BuildContext context) run;
}

/// A server side filter. [pick] returns the loader to use, or null if cancelled.
class ListFilter<T> {
  const ListFilter(this.label, this.pick);

  factory ListFilter.fixed(String label, Loader<T> load) =>
      ListFilter<T>(label, (_) async => load);

  final String label;
  final Future<Loader<T>?> Function(BuildContext context) pick;
}

/// Extra behaviour of a list that is shown as an inbox.
class Inbox<T> {
  const Inbox({
    required this.isRead,
    required this.typeLabel,
    required this.dateLabel,
    required this.unread,
    required this.byType,
    required this.types,
    required this.markRead,
    required this.markAllRead,
  });

  final bool Function(T item) isRead;
  final String Function(T item) typeLabel;
  final String Function(T item) dateLabel;
  final Loader<T> unread;
  final Loader<T> Function(String type) byType;

  /// Backend value to label.
  final Map<String, String> types;
  final Future<bool> Function(BuildContext context, T item) markRead;
  final Future<bool> Function(BuildContext context) markAllRead;
}

/// Everything needed to list, show and act on one kind of record.
class ResourceConfig<T extends BaseModel> {
  const ResourceConfig({
    required this.title,
    required this.icon,
    required this.load,
    required this.titleOf,
    required this.fields,
    this.subtitleOf,
    this.statusOf,
    this.actions = const [],
    this.listActions = const [],
    this.filters = const [],
    this.emptyMessage = 'Nothing to show yet.',
    this.notice,
    this.detailBuilder,
    this.detailTitle,
    this.extra,
    this.onOpen,
    this.inbox,
  });

  final String title;
  final IconData icon;
  final Loader<T> load;
  final String Function(T item) titleOf;
  final String Function(T item)? subtitleOf;
  final String? Function(T item)? statusOf;
  final List<InfoField<T>> fields;
  final List<ItemAction<T>> actions;
  final List<ListAction> listActions;
  final List<ListFilter<T>> filters;
  final String emptyMessage;

  /// Short explanation shown above the list.
  final String? notice;

  /// Optional title for the record details route.
  final String? detailTitle;

  /// Optional replacement for the standard identity card and detail rows.
  final Widget Function(BuildContext context, T item)? detailBuilder;

  /// Extra content below the details of a record.
  final Widget Function(BuildContext context, T item)? extra;

  /// Called before a record is opened; true reloads the list afterwards.
  final Future<bool> Function(T item)? onOpen;
  final Inbox<T>? inbox;
}
