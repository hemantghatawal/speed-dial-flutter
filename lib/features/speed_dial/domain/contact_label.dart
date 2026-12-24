/// Fixed label set (mirrored by the Firestore security rules).
enum ContactLabel {
  family('family', 'Family'),
  friends('friends', 'Friends'),
  work('work', 'Work'),
  emergency('emergency', 'Emergency');

  const ContactLabel(this.id, this.displayName);

  final String id;
  final String displayName;

  static ContactLabel? fromId(String id) =>
      values.where((l) => l.id == id).firstOrNull;
}
