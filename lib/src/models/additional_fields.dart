/// Allows adding arbitrary custom fields to the request JSON.
///
/// Dart port of `AdditionalFields` from begateway-android-sdk:
/// every request model mixes this in, and custom fields are merged
/// into the serialized JSON object.
mixin AdditionalFields {
  final Map<String, Object?> _customFields = <String, Object?>{};

  /// Custom fields added to this object (unmodifiable view).
  Map<String, Object?> get customFields => Map.unmodifiable(_customFields);

  /// Adds a custom field. [value] must be a JSON-encodable value
  /// (num, String, bool, List, Map or null).
  void addCustomField(String name, Object? value) {
    _customFields[name] = value;
  }

  /// Adds several custom fields at once.
  void addCustomFields(Map<String, Object?> fields) {
    _customFields.addAll(fields);
  }

  /// Merges custom fields into the base JSON of the model.
  /// Custom fields override base fields with the same name,
  /// matching the behavior of `CustomSerializer` in the Android SDK.
  Map<String, Object?> mergeCustomFields(Map<String, Object?> json) =>
      <String, Object?>{...json, ..._customFields};
}

/// Removes entries with null values, mimicking Gson's default
/// behavior of omitting nulls during serialization.
Map<String, Object?> compact(Map<String, Object?> map) {
  map.removeWhere((_, value) => value == null);
  return map;
}
