class UserInventory {
  final List<String> ownedFurniturePaths; // image paths or IDs
   int currency;

  UserInventory({
    required this.ownedFurniturePaths,
    required this.currency,
  });

  factory UserInventory.fromMap(Map<String, dynamic> data) {
    return UserInventory(
      ownedFurniturePaths: List<String>.from(data['furniture'] ?? []),
      currency: data['currency'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'furniture': ownedFurniturePaths,
      'currency': currency,
    };
  }
}
