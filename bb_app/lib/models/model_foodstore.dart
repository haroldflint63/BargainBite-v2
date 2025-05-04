class FoodStore {
  int? id;
  String name;
  String? location;
  String? opening; // Representing time as String in "HH:mm:ss" format
  String? closing; // Representing time as String in "HH:mm:ss" format
  List<String>? daysOpen;
  List<String>? daysClosed;

  FoodStore({
    this.id,
    required this.name,
    this.location,
    this.opening,
    this.closing,
    this.daysOpen,
    this.daysClosed,
  });

  factory FoodStore.fromJson(Map<String, dynamic> json) {
    return FoodStore(
      id: json['id'] as int?,
      name: json['name'] as String,
      location: json['location'] as String?,
      opening: json['opening'] as String?,
      closing: json['closing'] as String?,
      daysOpen:
          json['daysOpen'] != null ? List<String>.from(json['daysOpen']) : null,
      daysClosed: json['daysClosed'] != null
          ? List<String>.from(json['daysClosed'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'opening': opening,
      'closing': closing,
      'daysOpen': daysOpen,
      'daysClosed': daysClosed,
    };
  }

  @override
  String toString() {
    return 'FoodStore{id: \$id, name: \$name, location: \$location, opening: \$opening, closing: \$closing, daysOpen: \$daysOpen, daysClosed: \$daysClosed}';
  }
}
