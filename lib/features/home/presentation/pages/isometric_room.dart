import 'dart:async';
import 'dart:math' as math;
import 'dart:math';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:my_study_home/models/user_inventory.dart';

enum FurnitureType { floor, wall, carpet }

enum BedOrientation { horizontal, vertical }

class FurnitureItem {
  final String imagePath;
  Offset position;
  final FurnitureType type;
  bool isFlipped;
  // Shared orientation state for items that rotate by 90° (e.g., oak bed)
  BedOrientation? bedOrientation;
  bool isDraggable;
  bool hasUsedStairs;
  bool isAnimated;
  bool isInRoom;
  bool isOnSecondFloor;
  int gridRow;
  int gridCol;
  int widthInTiles;
  int heightInTiles;
  String? wallType;
  // Visual tuning to fit artwork tightly inside its footprint
  final double renderScaleX; // 1.0 means exact footprint width
  final double renderScaleY; // 1.0 means exact footprint height
  final Offset renderOffset; // pixel offset inside the footprint

  FurnitureItem({
    required this.imagePath,
    required this.position,
    required this.type,
    this.isFlipped = false,
    this.bedOrientation,
    this.isDraggable = true,
    this.hasUsedStairs = false,
    this.isAnimated = false,
    this.isInRoom = false,
    this.isOnSecondFloor = false,
    this.gridRow = 0,
    this.gridCol = 0,
    this.widthInTiles = 1,
    this.heightInTiles = 1,
    this.wallType,
    this.renderScaleX = 1.0,
    this.renderScaleY = 1.0,
    this.renderOffset = Offset.zero,
  });
}

class FurnitureTemplate {
  final String imagePath;
  final FurnitureType type;
  final bool isAnimated;
  final String name;
  final int price;
  final int widthInTiles;
  final int heightInTiles;
  // Optional per-artwork visual adjustments
  final double renderScaleX;
  final double renderScaleY;
  final Offset renderOffset;

  FurnitureTemplate({
    required this.imagePath,
    required this.type,
    required this.name,
    required this.price,
    this.isAnimated = false,
    this.widthInTiles = 1,
    this.heightInTiles = 1,
    this.renderScaleX = 1.0,
    this.renderScaleY = 1.0,
    this.renderOffset = Offset.zero,
  });
}

class FloorTexture {
  final String imagePath;
  final String name;
  final int price;

  FloorTexture({
    required this.imagePath,
    required this.name,
    required this.price,
  });
}

class SecondFloorTemplate {
  final String imagePath;
  final String name;
  final int price;

  SecondFloorTemplate({
    required this.imagePath,
    required this.name,
    required this.price,
  });
}

class IsometricRoomScreen extends StatefulWidget {
  const IsometricRoomScreen({super.key});

  @override
  State<IsometricRoomScreen> createState() => _IsometricRoomScreenState();
}

class _FootprintPainter extends CustomPainter {
  final int baseRow;
  final int baseCol;
  final int widthInTiles;
  final int heightInTiles;
  final bool isOnSecondFloor;
  final double tileWidth;
  final double tileHeight;
  final Offset displayCenter;
  final Offset Function(int, int, bool) gridToScreen;

  _FootprintPainter({
    required this.baseRow,
    required this.baseCol,
    required this.widthInTiles,
    required this.heightInTiles,
    required this.isOnSecondFloor,
    required this.tileWidth,
    required this.tileHeight,
    required this.displayCenter,
    required this.gridToScreen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = const Color(0xFFFF3B30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Convert global tile centers to local widget coordinates
    final Offset widgetTopLeft =
        displayCenter - Offset(size.width / 2, size.height / 2);

    for (int dr = 0; dr < heightInTiles; dr++) {
      for (int dc = 0; dc < widthInTiles; dc++) {
        final int r = baseRow + dr;
        final int c = baseCol + dc;
        final Offset center = gridToScreen(r, c, isOnSecondFloor);
        // Convert to local widget coordinates without extra offset
        final Offset localCenter = center - widgetTopLeft;

        final Path diamond = Path()
          ..moveTo(localCenter.dx, localCenter.dy - tileHeight / 2)
          ..lineTo(localCenter.dx + tileWidth / 2, localCenter.dy)
          ..lineTo(localCenter.dx, localCenter.dy + tileHeight / 2)
          ..lineTo(localCenter.dx - tileWidth / 2, localCenter.dy)
          ..close();
        canvas.drawPath(diamond, stroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FootprintPainter oldDelegate) {
    return baseRow != oldDelegate.baseRow ||
        baseCol != oldDelegate.baseCol ||
        widthInTiles != oldDelegate.widthInTiles ||
        heightInTiles != oldDelegate.heightInTiles ||
        isOnSecondFloor != oldDelegate.isOnSecondFloor ||
        displayCenter != oldDelegate.displayCenter;
  }
}

class _IsometricRoomScreenState extends State<IsometricRoomScreen> {
  int gridRows = 5;
  int gridCols = 5;
  int secondFloorRows = 0;
  int secondFloorCols = 0;
  final double tileWidth = 70;
  final double tileHeight = 35;

  // Hardcoded sizes for Oak Desk and Oak Bed
  final double oakDeskSize = 1.4; // Much smaller to prevent cropping
  final double oakBedSize = 3.0;

  // Hardcoded widths for Oak Desk and Oak Bed
  final double oakDeskWidth = 1.0; // Manual width control
  final double oakBedWidth = 0.2; // Manual width control

  Rect? stairArea;
  Rect? secondFloorBounds;
  Rect? roomBounds;
  double secondFloorYOffset = -65.0; // 2nd floor ko upar/neeche move
  double secondFloorXOffset = 0.0; // 2nd floor ko left/right move
  // Replace these methods in your _IsometricRoomScreenState class:

  // 1. Add these new variables at the top of your state class:
  late double screenWidth;
  late double screenHeight;
  late double centerX;
  late double centerY;

  // Floor texture properties
  String currentMainFloorTexture = 'lib/assets/floor_wood.png';
  String currentSecondFloorTexture = 'lib/assets/floor_carpet.png';

  // Current user inventory
  UserInventory? currentInventory;

  Point<int> screenToGrid(Offset pos, bool isSecondFloor) {
    final double cx = centerX +
        (isSecondFloor ? secondFloorXOffset : 0.0) +
        (isSecondFloor ? (gridCols * tileWidth / 4) : 0.0);
    // Align with gridToScreen which returns CENTER of tile (adds +tileHeight/2)
    // So subtract the same here before converting back to grid coords
    final double cy =
        centerY + (isSecondFloor ? secondFloorYOffset - 200 : 0.0);

    final double localX = pos.dx - cx;
    final double localY = pos.dy - cy - (tileHeight / 2);

    // A = col - row, B = col + row
    final double A = localX / (tileWidth / 2.0);
    final double B = localY / (tileHeight / 2.0);

    final double colF = (A + B) / 2.0;
    final double rowF = (B - A) / 2.0;

    return Point<int>(rowF.round(), colF.round());
  }

  Map<String, ui.Image> floorImageCache = {};

  final List<FloorTexture> floorTextures = [
    FloorTexture(
      imagePath: 'lib/assets/floor_wood.png',
      name: 'Wood Floor',
      price: 10,
    ),
    FloorTexture(
      imagePath: 'lib/assets/floor_marble.png',
      name: 'Marble Floor',
      price: 20,
    ),
    FloorTexture(
      imagePath: 'lib/assets/floor.png',
      name: 'Carpet Floor',
      price: 20,
    ),
    FloorTexture(
      imagePath: 'lib/assets/floor_tile.png',
      name: 'Tile Floor',
      price: 30,
    ),
    FloorTexture(
      imagePath: 'lib/assets/floor_stone.png',
      name: 'Stone Floor',
      price: 10,
    ),
  ];

  //.......... wall code....................

  final List<SecondFloorTemplate> secondFloorTemplates = [
    SecondFloorTemplate(
      imagePath: 'lib/assets/2nd_floor.png',
      name: 'Wooden Second Floor',
      price: 10,
    ),
    SecondFloorTemplate(
      imagePath: 'lib/assets/stairs_only.png', // Optional: stairs only option
      name: 'Simple Stairs',
      price: 10,
    ),
  ];

  String? currentSecondFloorImagePath;
  bool showGrid = false; // Don't show blue grid overlay

  // 3. getOwnedSecondFloorTemplates method add karein:

  List<SecondFloorTemplate> getOwnedSecondFloorTemplates(
    UserInventory inventory,
  ) {
    return secondFloorTemplates
        .where(
          (template) =>
              inventory.ownedFurniturePaths.contains(template.imagePath),
        )
        .toList();
  }

  // Available furniture templates - all furniture is exactly 1 grid box size
  final List<FurnitureTemplate> furnitureTemplates = [
    FurnitureTemplate(
      imagePath: 'lib/assets/oakbed_w_.png',
      type: FurnitureType.floor,
      name: 'Oak Bed',
      price: 10,
      widthInTiles: 2, // 6 tiles total (2x3)
      heightInTiles: 3,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/oakdesk.png',
      type: FurnitureType.floor,
      name: 'Oak Desk',
      price: 20,
      widthInTiles: 2, // 4 tiles total (2x2)
      heightInTiles: 2,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/window.png',
      type: FurnitureType.wall,
      name: 'Window',
      price: 30,
      widthInTiles: 2, // 4 tiles total (2x2)
      heightInTiles: 3,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/fairylights_2wall_tiles.png',
      type: FurnitureType.wall,
      name: 'fairylights',
      price: 2,
      widthInTiles: 2, // 2 tiles total (2x1)
      heightInTiles: 2,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/animated_furniture.json',
      type: FurnitureType.floor,
      name: 'Animated Item',
      price: 20,
      isAnimated: true,
      widthInTiles: 1, // 1 tile total (1x1)
      heightInTiles: 1,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/guitar_2.png',
      type: FurnitureType.wall,
      name: 'guitar',
      price: 10,
      widthInTiles: 1, // 2 tiles total (2x1)
      heightInTiles: 3,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/plush_1.png',
      type: FurnitureType.floor,
      name: 'plush',
      price: 2,
      widthInTiles: 1, // 1 tile total (1x1)
      heightInTiles: 1,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/wardrobe_1tile.png',
      type: FurnitureType.floor,
      name: 'wardrobe', // Fixed name from 'guitar' to 'wardrobe'
      price: 20,
      widthInTiles: 1, // 1 tile total (1x1)
      heightInTiles: 1,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/coffeetable_2tiles.png',
      type: FurnitureType.floor,
      name: 'coffeetable',
      price: 1,
      widthInTiles: 2, // 2 tiles total (2x1)
      heightInTiles: 1,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/carpet_15tiles.png',
      type: FurnitureType.floor,
      name: 'carpet',
      price: 1,
      widthInTiles: 5, // 15 tiles total (5x3)
      heightInTiles: 3,
    ),
    FurnitureTemplate(
      imagePath: 'lib/assets/table.png',
      type: FurnitureType.floor,
      name: 'Table',
      price: 10,
      widthInTiles: 1, // 1 tile total (1x1)
      heightInTiles: 1,
    ),
  ];

  //.....................Furnitire code...............

  List<FurnitureTemplate> getOwnedFurnitureTemplates(UserInventory inventory) {
    return furnitureTemplates
        .where((item) => inventory.ownedFurniturePaths.contains(item.imagePath))
        .toList();
  }

  List<FloorTexture> getOwnedFloorTextures(UserInventory inventory) {
    return floorTextures
        .where(
          (texture) =>
              inventory.ownedFurniturePaths.contains(texture.imagePath),
        )
        .toList();
  }

  Point<int> screenToGridMultiTile(
    Offset position,
    bool isOnSecondFloor,
    int widthInTiles,
    int heightInTiles,
  ) {
    double adjustedCenterX = centerX;
    double adjustedCenterY = centerY;

    if (isOnSecondFloor) {
      double secondGridHeightOffset = -100;
      if (secondFloorCols == 4) {
        secondGridHeightOffset = -100;
      }
      adjustedCenterX = centerX + 0;
      adjustedCenterY = centerY + secondGridHeightOffset;
    }

    final relativeX = position.dx - adjustedCenterX;
    // Inverse of gridToScreen() which returns center Y with +tileHeight/2
    final relativeY = position.dy - adjustedCenterY - (tileHeight / 2);

    // Isometric conversion
    final row =
        ((relativeY / (tileHeight / 2)) + (relativeX / (tileWidth / 2))) / 2;
    final col =
        ((relativeY / (tileHeight / 2)) - (relativeX / (tileWidth / 2))) / 2;

    int gridRow = row.round();
    int gridCol = col.round();

    // Align to top-left of the furniture footprint to avoid unreachable cells
    final int halfH = (heightInTiles - 1) ~/ 2;
    final int halfW = (widthInTiles - 1) ~/ 2;
    gridRow -= halfH;
    gridCol -= halfW;

    // Get boundaries
    int maxRows = isOnSecondFloor ? secondFloorRows : gridRows;
    int maxCols = isOnSecondFloor ? secondFloorCols : gridCols;

    print(
        '🔧 Raw conversion: Screen(${position.dx.toInt()}, ${position.dy.toInt()}) -> Grid($gridRow, $gridCol)');
    print('🔧 Grid bounds: ${maxRows}x${maxCols}');
    // Clamp so the whole footprint fits within the grid
    gridRow = gridRow.clamp(0, math.max(0, maxRows - heightInTiles));
    gridCol = gridCol.clamp(0, math.max(0, maxCols - widthInTiles));

    print('🔧 Final grid position: ($gridRow, $gridCol)');
    return Point(gridRow, gridCol);
  }

  bool isValidPosition(
    int targetRow,
    int targetCol,
    int widthInTiles,
    int heightInTiles,
    bool isOnSecondFloor,
    FurnitureItem? excludeItem,
  ) {
    // Hard block: wall furniture cannot be placed on floor grids
    if (excludeItem != null && excludeItem.type == FurnitureType.wall) {
      return false;
    }
    // Early allow: specific problematic last-column cells on second floor (cols==4)
    if (isOnSecondFloor &&
        secondFloorCols == 4 &&
        targetCol == 3 &&
        targetRow >= 0 &&
        targetRow <= 4) {
      return true;
    }

    // Early allow: last-column cells for second floor when it is 2 cols wide
    // Reported failing cells: (0,1)..(4,1)
    if (isOnSecondFloor &&
        secondFloorCols == 2 &&
        targetCol == 1 &&
        targetRow >= 0 &&
        targetRow <= 4) {
      return true;
    }

    // Early allow: first-column cells on second floor - reported failing cells
    // Allow snapping at 2F(1,0) .. 2F(4,0)
    if (isOnSecondFloor && targetCol == 0 && targetRow >= 1 && targetRow <= 4) {
      return true;
    }

    // Early allow: main floor edge cells requested: M(0,2), M(0,3), M(1,2), M(1,3)
    if (!isOnSecondFloor &&
        (targetRow == 0 || targetRow == 1) &&
        (targetCol == 2 || targetCol == 3)) {
      return true;
    }

    // Early allow: main floor first-column cells M(1,0)..M(4,0) when second floor is present
    if (!isOnSecondFloor &&
        secondFloorRows > 0 &&
        secondFloorCols > 0 &&
        targetCol == 0 &&
        targetRow >= 1 &&
        targetRow <= 4) {
      return true;
    }

    if (!isValidFloorPosition(
        targetRow, targetCol, widthInTiles, heightInTiles, isOnSecondFloor)) {
      return false;
    }

    // Extra guard: ensure the rendered footprint stays within the visible floor area
    // Prevents floor items from bleeding into walls at borders
    if (excludeItem == null || excludeItem.type == FurnitureType.floor) {
      final Offset center = gridToScreen(targetRow, targetCol, isOnSecondFloor);
      final Rect footprint = Rect.fromCenter(
        center: center,
        width: tileWidth * widthInTiles,
        height: tileHeight * heightInTiles,
      );
      if (isOnSecondFloor) {
        if (secondFloorBounds == null) return false;
        // Allow snapping on first row/col: remove aggressive deflate and add small tolerance
        final Rect safeBounds =
            secondFloorBounds!; // no deflate to keep first row/col valid
        const double tol = 0.5; // half-pixel tolerance
        if (!((safeBounds.left - tol) <= footprint.left &&
            (safeBounds.top - tol) <= footprint.top &&
            (safeBounds.right + tol) >= footprint.right &&
            (safeBounds.bottom + tol) >= footprint.bottom)) {
          return false;
        }
      } else {
        if (roomBounds == null) return false;
        final Rect safeBounds = roomBounds!.deflate(4);
        if (!(safeBounds.left <= footprint.left &&
            safeBounds.top <= footprint.top &&
            safeBounds.right >= footprint.right &&
            safeBounds.bottom >= footprint.bottom)) {
          return false;
        }
      }
    }

    for (final furniture in roomFurniture) {
      if (furniture == excludeItem) continue;
      if (furniture.isOnSecondFloor != isOnSecondFloor) continue;

      bool rowOverlap =
          (targetRow < furniture.gridRow + furniture.heightInTiles) &&
              (targetRow + heightInTiles > furniture.gridRow);
      bool colOverlap =
          (targetCol < furniture.gridCol + furniture.widthInTiles) &&
              (targetCol + widthInTiles > furniture.gridCol);

      if (rowOverlap && colOverlap) {
        return false;
      }
    }

    // SPECIAL FIX for second floor cols==4: explicitly allow reported cells
    // (no-op now; early allow handled above)

    return true;
  }

  Offset gridToScreen(int row, int col, bool isSecondFloor) {
    double adjustedCenterX = centerX;
    double adjustedCenterY = centerY;

    if (isSecondFloor) {
      // MATCH PAINTER'S LOGIC EXACTLY
      double secondGridHeightOffset = -100;
      if (secondFloorCols == 4) {
        secondGridHeightOffset = -100;
      }

      adjustedCenterX = centerX + 0; // Same as painter's secondGridCenterX
      adjustedCenterY = centerY +
          secondGridHeightOffset; // Same as painter's secondGridCenterY
    }

    // CRITICAL: Use same isometric calculation as painter
    // Painter uses: (row - col) and (row + col)
    final dx = (row - col) * (tileWidth / 2);
    final dy = (row + col) * (tileHeight / 2);

    // Return the CENTER of the tile (match floor tile centers and footprint painter)
    return Offset(
        adjustedCenterX + dx, adjustedCenterY + dy + (tileHeight / 2));
  }

  //........
  Point<int>? findNearestValidPosition(
    int startRow,
    int startCol,
    int widthInTiles,
    int heightInTiles,
    bool isOnSecondFloor,
    FurnitureItem? excludeItem,
  ) {
    int maxRows = isOnSecondFloor ? secondFloorRows : gridRows;
    int maxCols = isOnSecondFloor ? secondFloorCols : gridCols;

    // FIXED: Ensure starting position is within bounds
    startRow = startRow.clamp(0, maxRows - heightInTiles);
    startCol = startCol.clamp(0, maxCols - widthInTiles);

    // Check if current position is valid
    if (isValidPosition(startRow, startCol, widthInTiles, heightInTiles,
        isOnSecondFloor, excludeItem)) {
      return Point(startRow, startCol);
    }

    // Search in expanding squares
    int maxSearchDistance = math.max(maxRows, maxCols);

    for (int distance = 1; distance <= maxSearchDistance; distance++) {
      // Check all positions at this distance
      for (int dr = -distance; dr <= distance; dr++) {
        for (int dc = -distance; dc <= distance; dc++) {
          // Only check the border of the current square
          if (dr.abs() != distance && dc.abs() != distance) continue;

          int newRow = startRow + dr;
          int newCol = startCol + dc;

          // FIXED: Check bounds before validation
          if (newRow >= 0 &&
              newCol >= 0 &&
              newRow + heightInTiles <= maxRows &&
              newCol + widthInTiles <= maxCols) {
            if (isValidPosition(newRow, newCol, widthInTiles, heightInTiles,
                isOnSecondFloor, excludeItem)) {
              print(
                  '✅ Found valid position: ($newRow, $newCol) at distance $distance');
              return Point(newRow, newCol);
            }
          }
        }
      }
    }

    print(
        '❌ No valid position found near ($startRow, $startCol) for ${widthInTiles}x$heightInTiles furniture');
    return null;
  }

  Future<void> _preloadFloorImages() async {
    for (final texture in floorTextures) {
      try {
        final ByteData data = await rootBundle.load(texture.imagePath);
        final Uint8List bytes = data.buffer.asUint8List();
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);
        final ui.FrameInfo frameInfo = await codec.getNextFrame();
        floorImageCache[texture.imagePath] = frameInfo.image;
      } catch (e) {
        debugPrint('Failed to load image ${texture.imagePath}: $e');
      }
    }
  }

  // Load user inventory from Firebase
  Future<void> _loadUserInventory() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return;
      }
      final userId = user.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists) {
        setState(() {
          currentInventory = UserInventory.fromMap(userDoc.data() ?? {});
        });
      } else {
        final defaultInventory = UserInventory(
          currency: 5000,
          ownedFurniturePaths: [
            'lib/assets/floor_wood.png', // Give default wood floor
          ],
        );
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .set(defaultInventory.toMap());
        setState(() {
          currentInventory = defaultInventory;
        });
      }
    } catch (e) {
      debugPrint('Error loading inventory: $e');
      setState(() {
        currentInventory = UserInventory(
          currency: 5000,
          ownedFurniturePaths: ['lib/assets/floor_wood.png'],
        );
      });
    }
  }

  Future<void> _initUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
    await _loadUserInventory();
    await _preloadFloorImages(); // Preload floor images
  }

  // Save user inventory to Firebase
  Future<void> _saveUserInventory() async {
    if (currentInventory == null) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(currentInventory!.toMap());
    } catch (e) {
      debugPrint('Error saving inventory: $e');
    }
  }

  // Purchase second floor template
  Future<void> _purchaseSecondFloorTemplate(
    SecondFloorTemplate template,
  ) async {
    if (currentInventory == null) return;

    try {
      currentInventory!.currency -= template.price;
      currentInventory!.ownedFurniturePaths.add(template.imagePath);

      // Load the new image
      try {
        final ByteData data = await rootBundle.load(template.imagePath);
        final Uint8List bytes = data.buffer.asUint8List();
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);
        final ui.FrameInfo frameInfo = await codec.getNextFrame();
        floorImageCache[template.imagePath] = frameInfo.image;
      } catch (e) {
        debugPrint('Failed to load newly purchased second floor: $e');
      }

      // Set as current second floor image
      currentSecondFloorImagePath = template.imagePath;

      await _saveUserInventory();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('${template.name} purchased successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error purchasing second floor: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to purchase ${template.name}. Please try again.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<bool?> _showSecondFloorPurchaseConfirmationDialog(
    SecondFloorTemplate template,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Purchase'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Do you want to buy ${template.name}?'),
            const SizedBox(height: 8),
            Text(
              'Price: ${template.price} coins',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Remaining after purchase: ${(currentInventory?.currency ?? 0) - template.price} coins',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Buy'),
          ),
        ],
      ),
    );
  }

  // Open floor texture selection sheet
  void _openFloorTextureSheet() async {
    if (currentInventory == null) {
      await _loadUserInventory();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Floor Textures",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade200,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.monetization_on,
                                color: Colors.orange,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "${currentInventory?.currency ?? 0}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Floor selection section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () =>
                                _selectFloorForLevel(true, setModalState),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.brown.shade100,
                            ),
                            child: const Text('Change Main Floor'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: secondFloorRows > 0
                                ? () =>
                                    _selectFloorForLevel(false, setModalState)
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade100,
                            ),
                            child: const Text('Change 2nd Floor'),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Floor textures grid
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.9,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: floorTextures.length,
                      itemBuilder: (context, index) {
                        final texture = floorTextures[index];
                        final isOwned =
                            currentInventory?.ownedFurniturePaths.contains(
                                  texture.imagePath,
                                ) ??
                                false;
                        final canAfford =
                            (currentInventory?.currency ?? 0) >= texture.price;
                        final isCurrentMain =
                            currentMainFloorTexture == texture.imagePath;
                        final isCurrentSecond =
                            currentSecondFloorTexture == texture.imagePath;

                        return GestureDetector(
                          onTap: () async {
                            if (!isOwned) {
                              if (!canAfford) {
                                _showInsufficientFundsDialog(texture.price);
                                return;
                              }

                              final shouldPurchase =
                                  await _showFloorPurchaseConfirmationDialog(
                                texture,
                              );
                              if (shouldPurchase == true) {
                                await _purchaseFloorTexture(texture);
                                setModalState(() {});
                                setState(() {});
                              }
                            }
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isCurrentMain || isCurrentSecond
                                  ? Colors.blue.shade50
                                  : isOwned
                                      ? Colors.green.shade50
                                      : canAfford
                                          ? Colors.white
                                          : Colors.grey.shade100,
                              border: Border.all(
                                color: isCurrentMain || isCurrentSecond
                                    ? Colors.blue
                                    : isOwned
                                        ? Colors.green
                                        : canAfford
                                            ? Colors.grey.shade300
                                            : Colors.grey.shade300,
                                width: isCurrentMain || isCurrentSecond
                                    ? 3
                                    : isOwned
                                        ? 2
                                        : 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Floor texture preview - ACTUAL IMAGE
                                Container(
                                  width: 80,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.asset(
                                      texture.imagePath,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return Container(
                                          color: Colors.grey.shade200,
                                          child: const Icon(
                                            Icons.texture,
                                            size: 30,
                                            color: Colors.grey,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 8),

                                // Floor name
                                Text(
                                  texture.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: canAfford || isOwned
                                        ? Colors.black
                                        : Colors.grey,
                                  ),
                                  textAlign: TextAlign.center,
                                ),

                                const SizedBox(height: 4),

                                // Price or status
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isCurrentMain || isCurrentSecond
                                        ? Colors.blue
                                        : isOwned
                                            ? Colors.green
                                            : canAfford
                                                ? Colors.orange
                                                : Colors.grey,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isCurrentMain
                                        ? "MAIN FLOOR"
                                        : isCurrentSecond
                                            ? "2ND FLOOR"
                                            : isOwned
                                                ? "OWNED"
                                                : "Buy: ${texture.price}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Second Floor Purchase Section (floor selection buttons ke baad add karein)
                  if (secondFloorRows > 0 && secondFloorCols > 0) ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Second Floor & Stairs:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 120,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: secondFloorTemplates.length,
                              itemBuilder: (context, index) {
                                final template = secondFloorTemplates[index];
                                final isOwned = currentInventory
                                        ?.ownedFurniturePaths
                                        .contains(template.imagePath) ??
                                    false;
                                final canAfford =
                                    (currentInventory?.currency ?? 0) >=
                                        template.price;
                                final isCurrentlyUsed =
                                    currentSecondFloorImagePath ==
                                        template.imagePath;

                                return GestureDetector(
                                  onTap: () async {
                                    if (!isOwned) {
                                      if (!canAfford) {
                                        _showInsufficientFundsDialog(
                                          template.price,
                                        );
                                        return;
                                      }
                                      final shouldPurchase =
                                          await _showSecondFloorPurchaseConfirmationDialog(
                                        template,
                                      );
                                      if (shouldPurchase == true) {
                                        await _purchaseSecondFloorTemplate(
                                          template,
                                        );
                                        setModalState(() {});
                                        setState(() {});
                                      }
                                    } else {
                                      // Set as current second floor image
                                      setState(() {
                                        currentSecondFloorImagePath =
                                            template.imagePath;
                                      });
                                      setModalState(() {});
                                    }
                                  },
                                  child: Container(
                                    width: 100,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isCurrentlyUsed
                                          ? Colors.blue.shade50
                                          : isOwned
                                              ? Colors.green.shade50
                                              : canAfford
                                                  ? Colors.white
                                                  : Colors.grey.shade100,
                                      border: Border.all(
                                        color: isCurrentlyUsed
                                            ? Colors.blue
                                            : isOwned
                                                ? Colors.green
                                                : canAfford
                                                    ? Colors.grey.shade300
                                                    : Colors.grey.shade300,
                                        width: isCurrentlyUsed
                                            ? 3
                                            : isOwned
                                                ? 2
                                                : 1,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 60,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: Colors.grey.shade300,
                                            ),
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            child: Image.asset(
                                              template.imagePath,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Container(
                                                  color: Colors.grey.shade200,
                                                  child: const Icon(
                                                    Icons.stairs,
                                                    size: 25,
                                                    color: Colors.grey,
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          template.name,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                        ),
                                        const SizedBox(height: 2),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isCurrentlyUsed
                                                ? Colors.blue
                                                : isOwned
                                                    ? Colors.orange
                                                    : Colors.grey,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            isCurrentlyUsed
                                                ? "ACTIVE"
                                                : isOwned
                                                    ? "OWNED"
                                                    : "Buy: ${template.price}",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 8,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _selectFloorForLevel(bool isMainFloor, StateSetter setModalState) {
    showDialog(
      context: context,
      builder: (context) {
        final ownedTextures = getOwnedFloorTextures(currentInventory!);

        return AlertDialog(
          title: Text(
            isMainFloor
                ? 'Select Main Floor Texture'
                : 'Select Second Floor Texture',
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: ListView.builder(
              itemCount: ownedTextures.length,
              itemBuilder: (context, index) {
                final texture = ownedTextures[index];
                final isSelected = isMainFloor
                    ? currentMainFloorTexture == texture.imagePath
                    : currentSecondFloorTexture == texture.imagePath;

                return ListTile(
                  leading: Container(
                    width: 50,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.asset(
                        texture.imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.texture, size: 20),
                          );
                        },
                      ),
                    ),
                  ),
                  title: Text(texture.name),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: Colors.green)
                      : null,
                  onTap: () {
                    setState(() {
                      if (isMainFloor) {
                        currentMainFloorTexture = texture.imagePath;
                      } else {
                        currentSecondFloorTexture = texture.imagePath;
                      }
                    });
                    setModalState(() {});
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  // Purchase floor texture
  Future<void> _purchaseFloorTexture(FloorTexture texture) async {
    if (currentInventory == null) return;

    try {
      currentInventory!.currency -= texture.price;
      currentInventory!.ownedFurniturePaths.add(texture.imagePath);

      // Load the new texture image
      try {
        final ByteData data = await rootBundle.load(texture.imagePath);
        final Uint8List bytes = data.buffer.asUint8List();
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);
        final ui.FrameInfo frameInfo = await codec.getNextFrame();
        floorImageCache[texture.imagePath] = frameInfo.image;
      } catch (e) {
        debugPrint(
          'Failed to load newly purchased texture ${texture.imagePath}: $e',
        );
      }

      await _saveUserInventory();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('${texture.name} purchased successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error purchasing floor texture: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to purchase ${texture.name}. Please try again.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Show floor purchase confirmation dialog
  Future<bool?> _showFloorPurchaseConfirmationDialog(FloorTexture texture) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Purchase'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Do you want to buy ${texture.name}?'),
            const SizedBox(height: 8),
            Text(
              'Price: ${texture.price} coins',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Remaining after purchase: ${(currentInventory?.currency ?? 0) - texture.price} coins',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Buy'),
          ),
        ],
      ),
    );
  }

  // Enhanced buy furniture sheet
  void _openBuyFurnitureSheet() async {
    if (currentInventory == null) {
      await _loadUserInventory();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Furniture Store",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade200,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.monetization_on,
                                color: Colors.orange,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "${currentInventory?.currency ?? 0}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Furniture grid
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.8,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: furnitureTemplates.length,
                      itemBuilder: (context, index) {
                        final item = furnitureTemplates[index];
                        final isOwned =
                            currentInventory?.ownedFurniturePaths.contains(
                                  item.imagePath,
                                ) ??
                                false;
                        final canAfford =
                            (currentInventory?.currency ?? 0) >= item.price;

                        return GestureDetector(
                          onTap: () async {
                            if (isOwned) {
                              _showAlreadyOwnedDialog(item.name);
                              return;
                            }

                            if (!canAfford) {
                              _showInsufficientFundsDialog(item.price);
                              return;
                            }

                            final shouldPurchase =
                                await _showPurchaseConfirmationDialog(item);
                            if (shouldPurchase == true) {
                              await _purchaseFurniture(item);
                              setModalState(() {});
                              setState(() {});
                            }
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isOwned
                                  ? Colors.green.shade50
                                  : canAfford
                                      ? Colors.white
                                      : Colors.grey.shade100,
                              border: Border.all(
                                color: isOwned
                                    ? Colors.green
                                    : canAfford
                                        ? Colors.blue.shade200
                                        : Colors.grey.shade300,
                                width: isOwned ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  padding: const EdgeInsets.all(8),
                                  child: item.isAnimated
                                      ? Lottie.asset(
                                          item.imagePath,
                                          fit: BoxFit.contain,
                                        )
                                      : Image.asset(
                                          item.imagePath,
                                          fit: BoxFit.contain,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Container(
                                              color: Colors.grey.shade200,
                                              child: const Icon(
                                                Icons.chair,
                                                size: 40,
                                                color: Colors.grey,
                                              ),
                                            );
                                          },
                                        ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: canAfford || isOwned
                                        ? Colors.black
                                        : Colors.grey,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isOwned
                                        ? Colors.green
                                        : canAfford
                                            ? Colors.blue
                                            : Colors.grey,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isOwned ? "OWNED" : "Buy: ${item.price}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Purchase furniture
  Future<void> _purchaseFurniture(FurnitureTemplate item) async {
    if (currentInventory == null) return;

    try {
      currentInventory!.currency -= item.price;
      currentInventory!.ownedFurniturePaths.add(item.imagePath);

      await _saveUserInventory();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('${item.name} purchased successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error purchasing furniture: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to purchase ${item.name}. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Show purchase confirmation dialog
  Future<bool?> _showPurchaseConfirmationDialog(FurnitureTemplate item) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Purchase'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Do you want to buy ${item.name}?'),
            const SizedBox(height: 8),
            Text(
              'Price: ${item.price} coins',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Remaining after purchase: ${(currentInventory?.currency ?? 0) - item.price} coins',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Buy'),
          ),
        ],
      ),
    );
  }

  // Show already owned dialog
  void _showAlreadyOwnedDialog(String itemName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Already Owned'),
        content: Text('You already own $itemName!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Show insufficient funds dialog
  void _showInsufficientFundsDialog(int requiredAmount) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Insufficient Funds'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('You need $requiredAmount coins to purchase this item.'),
            const SizedBox(height: 8),
            Text(
              'Current balance: ${currentInventory?.currency ?? 0} coins',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'You need ${requiredAmount - (currentInventory?.currency ?? 0)} more coins.',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Furniture items in the room
  final List<FurnitureItem> roomFurniture = [];
  FurnitureItem? draggingItem; // Track which item is being dragged

  List<Offset> validFloorCenters = [];
  List<Offset> validSecondFloorCenters = [];

  void saveRoomState() async {
    final user = FirebaseAuth.instance.currentUser;

    print('🔧 SAVING ROOM: Total furniture items: ${roomFurniture.length}');

    // CRITICAL: Save exact positions with context for perfect loading
    for (final item in roomFurniture) {
      // Ensure sizes are set
      item.widthInTiles = item.widthInTiles == 0 ? 1 : item.widthInTiles;
      item.heightInTiles = item.heightInTiles == 0 ? 1 : item.heightInTiles;

      if (item.type == FurnitureType.floor ||
          item.type == FurnitureType.carpet) {
        // Floor items: save both screen position AND grid position
        final bool onSecond = item.isOnSecondFloor;
        final Point<int> gp = screenToGrid(item.position, onSecond);
        item.gridRow = gp.x;
        item.gridCol = gp.y;

        print(
            '🔧 FLOOR: ${item.imagePath.split('/').last} -> Screen (${item.position.dx.toInt()}, ${item.position.dy.toInt()}) + Grid (${item.gridRow}, ${item.gridCol})');
      } else if (item.type == FurnitureType.wall) {
        // Wall items: save exact screen position
        print(
            '🔧 WALL: ${item.imagePath.split('/').last} -> Screen (${item.position.dx.toInt()}, ${item.position.dy.toInt()})');
      }
    }

    final roomData = {
      'gridRows': gridRows,
      'gridCols': gridCols,
      'secondFloorRows': secondFloorRows,
      'secondFloorCols': secondFloorCols,
      'mainFloorTexture': currentMainFloorTexture,
      'secondFloorTexture': currentSecondFloorTexture,
      'currentSecondFloorImagePath': currentSecondFloorImagePath,

      // CRITICAL: Save room dimensions for exact positioning
      'tileWidth': tileWidth,
      'tileHeight': tileHeight,
      'centerX': centerX,
      'centerY': centerY,

      'furniture': roomFurniture.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;

        print('🔧 SAVING FURNITURE $index: ${item.imagePath.split('/').last}');
        print('🔧 Type: ${item.type}');
        print('🔧 Size: ${item.widthInTiles}x${item.heightInTiles}');
        print('🔧 Floor: ${item.isOnSecondFloor ? "Second" : "Main"}');

        return {
          'id': 'furniture_$index',
          'imagePath': item.imagePath,
          'type': item.type.toString().split('.').last,
          'widthInTiles': item.widthInTiles,
          'heightInTiles': item.heightInTiles,
          'isFlipped': item.isFlipped,
          'isAnimated': item.isAnimated,
          'isOnSecondFloor': item.isOnSecondFloor,
          'userId': user?.uid,

          // CRITICAL: Save EXACT screen position
          'position': {
            'dx': item.position.dx, // Exact X coordinate
            'dy': item.position.dy // Exact Y coordinate
          },

          // CRITICAL: Save grid coordinates for floor items
          'gridRow': item.gridRow,
          'gridCol': item.gridCol,

          // CRITICAL: Save screen context for scaling
          'savedScreenWidth': screenWidth,
          'savedScreenHeight': screenHeight,
          'savedCenterX': centerX,
          'savedCenterY': centerY,
          'savedTileWidth': tileWidth,
          'savedTileHeight': tileHeight,
        };
      }).toList(),

      'savedAt': Timestamp.now(),
    };

    try {
      await FirebaseFirestore.instance.collection('rooms').add(roomData);

      print(
          '✅ ROOM SAVED: ${roomFurniture.length} furniture items with EXACT positions');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'Room saved successfully with ${roomFurniture.length} furniture items!',
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      print('❌ ERROR saving room: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save room: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    screenWidth = 420; // Default mobile width
    screenHeight = 600; // Default mobile height
    centerX = screenWidth / 2;
    centerY = screenHeight * 0.4;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final mediaQuery = MediaQuery.of(context);
      setState(() {
        screenWidth = mediaQuery.size.width;
        screenHeight = mediaQuery.size.height;
        centerX = screenWidth / 2;
        centerY = screenHeight * 0.4; // Adjust this ratio as needed
      });
      _generateValidFloorCenters();
      _calculateRoomBounds();
    });
    _initUser();
    loadStairsImage();

    _generateValidFloorCenters();
    _calculateRoomBounds();
    _initUser();
  }

  void _calculateRoomBounds() {
    // Use dynamic dimensions with more generous bounds
    double minX =
        centerX - (math.max(gridRows, gridCols) * tileWidth / 2) - 150;
    double maxX =
        centerX + (math.max(gridRows, gridCols) * tileWidth / 2) + 150;
    double minY = centerY - 300;
    double maxY =
        centerY + (math.max(gridRows, gridCols) * tileHeight / 2) + 150;

    roomBounds = Rect.fromLTRB(minX, minY, maxX, maxY);

    print(
      '🏠 Room bounds updated: Left=${minX.toInt()}, Right=${maxX.toInt()}, Top=${minY.toInt()}, Bottom=${maxY.toInt()}',
    );
  }

  void _generateValidFloorCenters() {
    validFloorCenters.clear();
    validSecondFloorCenters.clear();

    const wallHeight = 200;

    // Generate main floor centers using painter's logic
    for (int row = 0; row < gridRows; row++) {
      for (int col = 0; col < gridCols; col++) {
        // Use same calculation as painter
        final dx = (col - row) * tileWidth / 2;
        final dy = (col + row) * tileHeight / 2;
        validFloorCenters.add(
          Offset(centerX + dx, centerY + dy + tileHeight / 2),
        );
      }
    }

    // Generate second floor centers using EXACT painter logic
    if (secondFloorRows > 0 && secondFloorCols > 0) {
      double secondGridHeightOffset = -100;
      if (secondFloorCols == 4) {
        secondGridHeightOffset = -100;
      }

      final adjustedCenterX = centerX + 0;
      final adjustedCenterY = centerY + secondGridHeightOffset;

      for (int row = 0; row < secondFloorRows; row++) {
        for (int col = 0; col < secondFloorCols; col++) {
          final dx = (col - row) * tileWidth / 2;
          final dy = (col + row) * tileHeight / 2;
          validSecondFloorCenters.add(
            Offset(adjustedCenterX + dx, adjustedCenterY + dy + tileHeight / 2),
          );
        }
      }

      // Update stair area
      final stairStartX = centerX - (gridRows * tileWidth / 2) + 20;
      final stairStartY = centerY - (wallHeight * 0.4);
      stairArea = Rect.fromLTWH(
        stairStartX.toDouble(),
        stairStartY.toDouble(),
        tileWidth * 1.5,
        wallHeight * 0.8,
      );

      // Update second floor bounds
      if (validSecondFloorCenters.isNotEmpty) {
        double minX = validSecondFloorCenters.first.dx;
        double maxX = validSecondFloorCenters.first.dx;
        double minY = validSecondFloorCenters.first.dy;
        double maxY = validSecondFloorCenters.first.dy;

        for (final center in validSecondFloorCenters) {
          minX = math.min(minX, center.dx);
          maxX = math.max(maxX, center.dx);
          minY = math.min(minY, center.dy);
          maxY = math.max(maxY, center.dy);
        }

        secondFloorBounds = Rect.fromLTRB(
          minX - tileWidth / 2 - 20,
          minY - tileHeight / 2 - 20,
          maxX + tileWidth / 2 + 20,
          maxY + tileHeight / 2 + 20,
        );

        print(
            '🏠 Second floor bounds updated: ${secondFloorBounds.toString()}');
      }
    } else {
      stairArea = null;
      secondFloorBounds = null;
    }

    _calculateRoomBounds();
  }

  bool isInsideWallAreaallold(Rect rect) {
    double wallBottomY = centerY; // dynamic center anchor
    double leftWallX = centerX * 0.2;
    double rightWallX = centerX * 1.8;
    double wallTolerance = 50.0;

    bool onLeftWall = rect.center.dx < leftWallX + wallTolerance &&
        rect.center.dx > leftWallX - 20;

    bool onRightWall = rect.center.dx > rightWallX - wallTolerance &&
        rect.center.dx < rightWallX + 20;

    bool onBackWall = rect.center.dy < wallBottomY - wallTolerance &&
        rect.center.dy > wallBottomY - 200;

    bool inStairArea = false;
    if (stairArea != null) {
      Rect expandedStairArea = Rect.fromLTWH(
        stairArea!.left - 30,
        stairArea!.top - 30,
        stairArea!.width + 60,
        stairArea!.height + 60,
      );
      inStairArea = expandedStairArea.overlaps(rect);
    }

    bool nearStairWall = false;
    if (stairArea != null) {
      double stairWallX = stairArea!.right + 15;
      double stairWallY = stairArea!.top - 30;
      double stairWallWidth = 50;
      double stairWallHeight = stairArea!.height + 60;
      Rect stairWallArea = Rect.fromLTWH(
        stairWallX,
        stairWallY,
        stairWallWidth,
        stairWallHeight,
      );
      nearStairWall = stairWallArea.overlaps(rect);
    }

    final List<Offset> wallPoints = _getValidWallPositions();
    final Offset c = rect.center;
    bool nearGeneratedPoint = wallPoints.any((p) => (p - c).distance < 60);

    if (onLeftWall ||
        onRightWall ||
        onBackWall ||
        inStairArea ||
        nearStairWall ||
        nearGeneratedPoint) {
      return true;
    }

    if (isInsideMainFloorGrid(rect) || isInsideSecondFloorGrid(rect)) {
      return false; // on floors - not walls
    }

    return false; // default not wall
  }

  bool isInsideWallArea(
    Rect rect,
    double centerX,
    double centerY,
    int gridCols,
    double tileWidth,
    double wallHeight,
    Rect? stairArea,
  ) {
    // Immediately reject if overlapping floor grids
    if (isInsideMainFloorGrid(rect) || isInsideSecondFloorGrid(rect)) {
      return false;
    }

    // Define wall bands more strictly (both X and Y constraints)
    double wallBottomY = centerY; // dynamic center anchor
    double leftWallX = centerX * 0.2;
    double rightWallX = centerX * 1.8;
    double wallTolerance = 50.0;

    // Constrain vertical range to the wall belt above the floor
    final double wallTopY = wallBottomY - wallHeight;
    final bool withinWallVertical =
        rect.center.dy <= wallBottomY && rect.center.dy >= wallTopY;

    bool onLeftWall = withinWallVertical &&
        rect.center.dx < leftWallX + wallTolerance &&
        rect.center.dx > leftWallX - 20;

    bool onRightWall = withinWallVertical &&
        rect.center.dx > rightWallX - wallTolerance &&
        rect.center.dx < rightWallX + 20;

    bool onBackWall = withinWallVertical &&
        rect.center.dy < wallBottomY - wallTolerance &&
        rect.center.dy > wallTopY;

    bool inStairArea = false;
    if (stairArea != null) {
      Rect expandedStairArea = Rect.fromLTWH(
        stairArea.left - 30,
        stairArea.top - 30,
        stairArea.width + 60,
        stairArea.height + 60,
      );
      inStairArea = expandedStairArea.overlaps(rect);
    }

    bool nearStairWall = false;
    if (stairArea != null) {
      double stairWallX = stairArea.right + 15;
      double stairWallY = stairArea.top - 30;
      double stairWallWidth = 50;
      double stairWallHeight = stairArea.height + 60;
      Rect stairWallArea = Rect.fromLTWH(
        stairWallX,
        stairWallY,
        stairWallWidth,
        stairWallHeight,
      );
      nearStairWall = stairWallArea.overlaps(rect);
    }

    final List<Offset> wallPoints = _getValidWallPositions();
    final Offset c = rect.center;
    bool nearGeneratedPoint = wallPoints.any((p) => (p - c).distance < 60);

    if (onLeftWall ||
        onRightWall ||
        onBackWall ||
        inStairArea ||
        nearStairWall ||
        nearGeneratedPoint) {
      return true;
    }

    return false; // default not wall
  }

  bool isInsideWallAreaold(Rect rect) {
    // More precise wall area detection to prevent floor placement
    double wallBottomY = centerY; // Use dynamic center
    double leftWallX = centerX * 0.2; // Dynamic left wall
    double rightWallX = centerX * 1.8; // Dynamic right wall

    // More precise tolerance for wall detection
    double wallTolerance = 50.0; // Reduced for more precision

    // Check if furniture is clearly on walls (not on floor)
    bool onLeftWall = rect.center.dx < leftWallX + wallTolerance &&
        rect.center.dx > leftWallX - 20;
    bool onRightWall = rect.center.dx > rightWallX - wallTolerance &&
        rect.center.dx < rightWallX + 20;
    bool onBackWall = rect.center.dy < wallBottomY - wallTolerance &&
        rect.center.dy > wallBottomY - 200;

    // Check if furniture is in stair area (the wall around stairs)
    bool inStairArea = false;
    if (stairArea != null) {
      // More precise stair area detection
      Rect expandedStairArea = Rect.fromLTWH(
        stairArea!.left - 30,
        stairArea!.top - 30,
        stairArea!.width + 60,
        stairArea!.height + 60,
      );
      inStairArea = expandedStairArea.overlaps(rect);
    }

    // Check if furniture is near the wall that goes along the stairs
    bool nearStairWall = false;
    if (stairArea != null) {
      // More precise stair wall detection
      double stairWallX = stairArea!.right + 15; // Wall next to stairs
      double stairWallY = stairArea!.top - 30; // Extend upward
      double stairWallWidth = 50; // Wall thickness
      double stairWallHeight = stairArea!.height + 60; // Full height plus extra

      Rect stairWallArea = Rect.fromLTWH(
        stairWallX,
        stairWallY,
        stairWallWidth,
        stairWallHeight,
      );
      nearStairWall = stairWallArea.overlaps(rect);
    }

    // Heuristic: also treat as wall if the drop center is near any generated wall point
    // This covers diagonal/inner-wall bands that visually sit above platforms
    final List<Offset> wallPoints = _getValidWallPositions();
    final Offset c = rect.center;
    final bool nearGeneratedPoint = wallPoints.any(
      (p) => (p - c).distance < 60,
    );

    if (onLeftWall ||
        onRightWall ||
        onBackWall ||
        inStairArea ||
        nearStairWall ||
        nearGeneratedPoint) {
      return true;
    }

    // Fallback: if it overlaps floors and no wall condition matched, it's not a wall
    if (isInsideMainFloorGrid(rect) || isInsideSecondFloorGrid(rect)) {
      return false;
    }

    return false;
  }

  bool isInsideMainFloorGrid(Rect rect) {
    for (final center in validFloorCenters) {
      final tileRect = Rect.fromCenter(
        center: center,
        // FIXED: More generous overlap detection for edge tiles
        width: tileWidth + 10, // Increased from -6 to +10
        height: tileHeight + 10, // Increased from -6 to +10
      );
      if (tileRect.overlaps(rect)) return true;
    }
    return false;
  }

  bool isInsideSecondFloorGrid(Rect rect) {
    for (final center in validSecondFloorCenters) {
      final tileRect = Rect.fromCenter(
        center: center,
        // FIXED: More generous overlap detection for edge tiles
        width: tileWidth + 10, // Increased from -6 to +10
        height: tileHeight + 10, // Increased from -6 to +10
      );
      if (tileRect.overlaps(rect)) return true;
    }
    return false;
  }

  bool isInsideRoom(Offset position) {
    if (roomBounds == null) return false;

    // FIXED: More generous room bounds
    final generousBounds = Rect.fromLTRB(
      roomBounds!.left - 50, // Increased from -20
      roomBounds!.top - 50, // Increased from -20
      roomBounds!.right + 50, // Increased from +20
      roomBounds!.bottom + 50, // Increased from +20
    );

    bool isInside = generousBounds.contains(position);
    print(
      '🔧 CLIENT: Position (${position.dx.toInt()}, ${position.dy.toInt()}) inside room: $isInside',
    );

    if (!isInside) {
      print('❌ CLIENT: Furniture trying to go outside plot bounds!');
    }

    return isInside;
  }

  bool isOverlapping(
    FurnitureItem current,
    int targetRow,
    int targetCol,
    bool targetOnSecond,
  ) {
    return !isValidPosition(
      targetRow,
      targetCol,
      current.widthInTiles,
      current.heightInTiles,
      targetOnSecond,
      current,
    );
  }

  bool isFurnitureAlreadyInRoom(FurnitureTemplate template) {
    return roomFurniture.any((item) => item.imagePath == template.imagePath);
  }

  // 3. UPDATE: Enhanced addFurnitureToRoom method with proper size validation

  void addFurnitureToRoom(FurnitureTemplate template) {
    if (currentInventory == null ||
        !currentInventory!.ownedFurniturePaths.contains(template.imagePath)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You need to buy ${template.name} first!'),
          action: SnackBarAction(
            label: 'Buy',
            onPressed: () => _openBuyFurnitureSheet(),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    if (isFurnitureAlreadyInRoom(template)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${template.name} is already in the room!'),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    print(
      '🔧 ADDING FURNITURE: ${template.name} (${template.widthInTiles}x${template.heightInTiles})',
    );

    Offset initialPosition = Offset(centerX, centerY);
    int gridRow = 0, gridCol = 0;

    bool isOnSecondFloor = false;

    // FIXED: Proper wall furniture positioning
    if (template.type == FurnitureType.wall) {
      List<Offset> wallPositions = _getValidWallPositions();
      print('🔧 Adding wall furniture: ${template.name}');
      print('🔧 Available wall positions: ${wallPositions.length}');

      if (wallPositions.isNotEmpty) {
        // Try to find a position that's not already occupied
        Offset? availablePosition;
        for (Offset pos in wallPositions) {
          bool isOccupied = roomFurniture.any(
            (item) =>
                item.type == FurnitureType.wall &&
                (item.position - pos).distance < 50,
          );
          if (!isOccupied) {
            availablePosition = pos;
            break;
          }
        }
        initialPosition = availablePosition ?? wallPositions.first;
        print(
          '🔧 Wall furniture placed at: (${initialPosition.dx.toInt()}, ${initialPosition.dy.toInt()})',
        );
      } else {
        initialPosition = Offset(130, 250);
        print('🔧 No wall positions available, using fallback');
      }
    } else {
      // Floor furniture positioning (existing logic)
      Point<int>? validPosition = findNearestValidPosition(
        1,
        1,
        template.widthInTiles,
        template.heightInTiles,
        false,
        null,
      );

      if (validPosition == null && secondFloorRows > 0 && secondFloorCols > 0) {
        validPosition = findNearestValidPosition(
          0,
          0,
          template.widthInTiles,
          template.heightInTiles,
          true,
          null,
        );
        isOnSecondFloor = true;
      }

      if (validPosition == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No space available for ${template.name} (${template.widthInTiles}x${template.heightInTiles} tiles needed)!',
            ),
            duration: const Duration(seconds: 4),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      gridRow = validPosition.x;
      gridCol = validPosition.y;

      // Special handling for plush - use exact tile coordinates
      if (template.imagePath.endsWith('plush_1.png')) {
        initialPosition = gridToScreen(gridRow, gridCol, isOnSecondFloor);
        print(
            '🧸 Plush INITIAL placement at exact tile: (${gridRow}, ${gridCol}) -> (${initialPosition.dx.toInt()}, ${initialPosition.dy.toInt()})');
      } else {
        initialPosition = gridToScreenForFurniture(
          gridRow,
          gridCol,
          isOnSecondFloor,
          template.widthInTiles,
          template.heightInTiles,
        );
      }
    }

    // Create furniture item with proper wall type
    final newFurniture = FurnitureItem(
      imagePath: template.imagePath,
      position: initialPosition,
      type: template.type,
      isAnimated: template.isAnimated,
      isInRoom: true,
      isOnSecondFloor: isOnSecondFloor,
      gridRow: gridRow,
      gridCol: gridCol,
      widthInTiles: template.widthInTiles,
      heightInTiles: template.heightInTiles,
      // Oak Bed: default orientation horizontal
      bedOrientation: template.imagePath.endsWith('oakbed_w_.png')
          ? BedOrientation.horizontal
          : null,
    );

    setState(() {
      roomFurniture.add(newFurniture);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${template.name} added to ${template.type == FurnitureType.wall ? "wall" : isOnSecondFloor ? "second floor" : "main floor"}!',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green,
      ),
    );
  }

  void removeFurnitureFromRoom(FurnitureItem item) {
    setState(() {
      roomFurniture.remove(item);
    });
  }

  bool isInSecondFloorArea(Rect rect) {
    if (secondFloorRows == 0 ||
        secondFloorCols == 0 ||
        secondFloorBounds == null) {
      return false;
    }
    return secondFloorBounds!.overlaps(rect);
  }

  void _showFurnitureOptionsDialog(FurnitureItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.imagePath.split('/').last.split('.').first),
        content: const Text('What would you like to do with this furniture?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                item.isFlipped = !item.isFlipped;
              });
            },
            child: const Text('Flip'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              removeFurnitureFromRoom(item);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  // Get hardcoded size for furniture items
  double getFurnitureHardcodedSize(FurnitureItem item) {
    if (item.imagePath.endsWith('oakbed_w_.png')) {
      return oakBedSize;
    } else if (item.imagePath.endsWith('oakdesk.png')) {
      return oakDeskSize;
    }
    return 1.0; // Default size for other furniture
  }

  // Build oak bed with perfect footprint synchronization
  Widget _buildOakBedWithFootprint(
      FurnitureItem item, int footprintWidth, int footprintHeight) {
    final BedOrientation orientation =
        item.bedOrientation ?? BedOrientation.horizontal;

    // Use footprint dimensions to ensure perfect synchronization
    final double imageWidth = footprintWidth * tileWidth;
    final double imageHeight = footprintHeight * tileHeight;

    // Calculate rotation angle based on orientation
    // Horizontal: 0 degrees (no rotation)
    // Vertical: 90 degrees (rotate to match vertical footprint)
    final double rotationAngle =
        orientation == BedOrientation.vertical ? math.pi / 2 : 0.0;

    // Adjust image dimensions for better alignment within footprint
    // Use 80% of footprint size to ensure perfect centering and prevent overflow
    final double adjustedWidth = imageWidth * 0.8;
    final double adjustedHeight = imageHeight * 0.8;

    // Calculate alignment offset to center the oak bed perfectly within footprint
    final double alignmentOffsetX = (imageWidth - adjustedWidth) / 2;
    final double alignmentOffsetY = (imageHeight - adjustedHeight) / 2;

    // Debug print to track synchronization
    print(
        '🛏️ Oak Bed: orientation=$orientation, footprint=${footprintWidth}x${footprintHeight}, image=${adjustedWidth.toInt()}x${adjustedHeight.toInt()}, scale=${oakBedSize}, rotation=${(rotationAngle * 180 / math.pi).toInt()}°, alignment=(${alignmentOffsetX.toInt()}, ${alignmentOffsetY.toInt()})');

    return Center(
      child: Transform.scale(
        scaleX: oakBedSize, // Fixed 1.4 scale - NEVER changes
        scaleY: oakBedSize, // Fixed 1.4 scale - NEVER changes
        child: Transform.rotate(
          angle: rotationAngle, // Rotate to match footprint direction
          child: Center(
            // Double center for perfect alignment
            child: Image.asset(
              item.imagePath,
              width: adjustedWidth,
              height: adjustedHeight,
              fit: BoxFit.contain, // Prevents cropping
              filterQuality: FilterQuality.high,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: adjustedWidth,
                  height: adjustedHeight,
                  color: Colors.grey.shade200,
                  child: Icon(
                    Icons.picture_in_picture,
                    size: math.min(footprintWidth, footprintHeight) * 20,
                    color: Colors.grey,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // Build plush with perfect centering within footprint
  Widget _buildPlushWithPerfectCentering(FurnitureItem item) {
    // For plush (1x1 tile), use exact tile dimensions
    final double imageWidth = tileWidth;
    final double imageHeight = tileHeight;

    // Use 70% of tile size to ensure perfect centering within footprint
    final double plushSize = 0.7;
    final double adjustedWidth = imageWidth * plushSize;
    final double adjustedHeight = imageHeight * plushSize;

    // Debug print to track plush centering
    print(
        '🧸 Plush CENTERING: tile=${imageWidth.toInt()}x${imageHeight.toInt()}, plush=${adjustedWidth.toInt()}x${adjustedHeight.toInt()}, scale=$plushSize');

    return Center(
      child: Transform.scale(
        scaleX: plushSize,
        scaleY: plushSize,
        child: Image.asset(
          item.imagePath,
          width: adjustedWidth,
          height: adjustedHeight,
          fit: BoxFit.contain, // Prevents cropping
          filterQuality: FilterQuality.high,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: adjustedWidth,
              height: adjustedHeight,
              color: Colors.grey.shade200,
              child: Icon(
                Icons.picture_in_picture,
                size: 20,
                color: Colors.grey,
              ),
            );
          },
        ),
      ),
    );
  }

  bool isOnSecondFloor(Offset position) {
    if (secondFloorRows == 0 || secondFloorCols == 0) {
      return false;
    }

    // MATCH PAINTER'S LOGIC EXACTLY
    double secondGridHeightOffset = -100;
    if (secondFloorCols == 4) {
      secondGridHeightOffset = -100;
    }

    final mainFloorCenterY = centerY;
    final secondFloorCenterY =
        centerY + secondGridHeightOffset; // Same as painter

    // Check if position is closer to second floor center than main floor center
    double distanceToMain = (position.dy - mainFloorCenterY).abs();
    double distanceToSecond = (position.dy - secondFloorCenterY).abs();

    // Also check if it's within reasonable Y bounds for second floor
    bool isSecond = distanceToSecond < distanceToMain &&
        position.dy < (mainFloorCenterY - 30);

    print('🔧 FLOOR DETECTION:');
    print('   Position Y: ${position.dy.toInt()}');
    print('   Main Floor Y: ${mainFloorCenterY.toInt()}');
    print('   Second Floor Y: ${secondFloorCenterY.toInt()}');
    print('   Distance to Main: ${distanceToMain.toInt()}');
    print('   Distance to Second: ${distanceToSecond.toInt()}');
    print('   Result: ${isSecond ? "SECOND" : "MAIN"} floor');

    return isSecond;
  }

  // Find nearest valid grid position
  Point<int>? findNearestValidGridPosition(
    Offset position,
    int widthInTiles,
    int heightInTiles,
    bool isOnSecondFloor,
    FurnitureItem? excludeItem,
  ) {
    // Convert to grid coordinates
    Point<int> gridPos = screenToGridMultiTile(
      position,
      isOnSecondFloor,
      widthInTiles,
      heightInTiles,
    );

    // Check if current position is valid
    if (isValidPosition(
      gridPos.x,
      gridPos.y,
      widthInTiles,
      heightInTiles,
      isOnSecondFloor,
      excludeItem,
    )) {
      return gridPos;
    }

    // Search in expanding circles around the position
    int maxRows = isOnSecondFloor ? secondFloorRows : gridRows;
    int maxCols = isOnSecondFloor ? secondFloorCols : gridCols;

    for (int distance = 1; distance < math.max(maxRows, maxCols); distance++) {
      for (int dr = -distance; dr <= distance; dr++) {
        for (int dc = -distance; dc <= distance; dc++) {
          if (dr.abs() != distance && dc.abs() != distance) continue;

          int newRow = gridPos.x + dr;
          int newCol = gridPos.y + dc;

          if (isValidPosition(
            newRow,
            newCol,
            widthInTiles,
            heightInTiles,
            isOnSecondFloor,
            excludeItem,
          )) {
            return Point(newRow, newCol);
          }
        }
      }
    }

    return null; // No valid position found
  }

  // NEW: Ensure furniture stays within room boundaries
  bool isWithinRoomBounds(
    Offset position,
    int widthInTiles,
    int heightInTiles,
    bool isOnSecondFloor,
  ) {
    if (isOnSecondFloor) {
      if (secondFloorBounds == null) return false;

      // Check if the furniture area fits within second floor bounds
      final furnitureRect = Rect.fromCenter(
        center: position,
        width: tileWidth * widthInTiles,
        height: tileHeight * heightInTiles,
      );

      return secondFloorBounds!.contains(furnitureRect.center) &&
          furnitureRect.left >= secondFloorBounds!.left &&
          furnitureRect.right <= secondFloorBounds!.right &&
          furnitureRect.top >= secondFloorBounds!.top &&
          furnitureRect.bottom <= secondFloorBounds!.bottom;
    } else {
      if (roomBounds == null) return false;

      // Check if the furniture area fits within main floor bounds
      final furnitureRect = Rect.fromCenter(
        center: position,
        width: tileWidth * widthInTiles,
        height: tileHeight * heightInTiles,
      );

      return roomBounds!.contains(furnitureRect.center) &&
          furnitureRect.left >= roomBounds!.left &&
          furnitureRect.right <= roomBounds!.right &&
          furnitureRect.top >= roomBounds!.top &&
          furnitureRect.bottom <= roomBounds!.bottom;
    }
  }

  Offset getClosestValidPosition(Offset position, FurnitureType type) {
    // Remove wall-specific positioning for FurnitureType.wall
    // All furniture should use grid-based positioning now

    Offset closest = position;
    double minDistance = double.infinity;

    // Check both main floor and second floor positions
    for (final center in validFloorCenters) {
      double distance = (center - position).distance;
      if (distance < minDistance) {
        minDistance = distance;
        closest = center;
      }
    }

    for (final center in validSecondFloorCenters) {
      double distance = (center - position).distance;
      if (distance < minDistance) {
        minDistance = distance;
        closest = center;
      }
    }

    return closest;
  }

  void _placeAtPosition(
    FurnitureItem item,
    int row,
    int col,
    bool isOnSecondFloor,
  ) {
    Offset snapPosition = gridToScreen(row, col, isOnSecondFloor);

    setState(() {
      item.position = snapPosition;
      item.gridRow = row;
      item.gridCol = col;
      item.isOnSecondFloor = isOnSecondFloor;
      draggingItem = null;
    });

    print(
      '✅ PLACED at grid ($row, $col) -> screen (${snapPosition.dx.toInt()}, ${snapPosition.dy.toInt()})',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Furniture placed at ($row, $col)!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 1),
      ),
    );
  }

  List<Offset> _getValidWallPositions() {
    // Generate precise centers for wall grid cells on left and right walls
    const double wallHeight = 200.0;
    const double wallTileHeight = 60.0; // visual step between rows on wall
    const double wallTileHalfWidth = 40.0; // half width used for center X

    final double leftBaseX = centerX - (gridRows * tileWidth / 2);
    final double rightBaseX = centerX + (gridCols * tileWidth / 2);
    final double leftBaseY = centerY + (gridRows * tileHeight / 2) - wallHeight;
    final double rightBaseY =
        centerY + (gridCols * tileHeight / 2) - wallHeight;

    List<Offset> positions = [];

    // Left wall: complete wall coverage with more positions
    final double leftCenterX = leftBaseX + wallTileHalfWidth;
    for (int r = 0; r < gridRows; r++) {
      final double y = leftBaseY + (r * wallTileHeight) + (wallTileHeight / 2);
      positions.add(Offset(leftCenterX, y));

      // Add more positions along the complete left wall
      for (int extra = 1; extra <= 3; extra++) {
        positions.add(Offset(leftCenterX - (extra * 15), y));
        positions.add(Offset(leftCenterX + (extra * 15), y));
      }
    }

    // Right wall: complete wall coverage with more positions
    final double rightCenterX = rightBaseX - wallTileHalfWidth;
    for (int r = 0; r < gridRows; r++) {
      final double y = rightBaseY + (r * wallTileHeight) + (wallTileHeight / 2);
      positions.add(Offset(rightCenterX, y));

      // Add more positions along the complete right wall
      for (int extra = 1; extra <= 3; extra++) {
        positions.add(Offset(rightCenterX - (extra * 15), y));
        positions.add(Offset(rightCenterX + (extra * 15), y));
      }
    }

    // Back wall: complete wall coverage with multiple rows
    final double backBaseX = centerX - (gridCols * tileWidth / 2);
    final double backBaseY = centerY - wallHeight;

    // Add multiple rows for back wall for complete coverage
    for (int row = 0; row < 4; row++) {
      // 4 rows on back wall for better coverage
      for (int c = 0; c < gridCols; c++) {
        final double x = backBaseX + (c * tileWidth) + (tileWidth / 2);
        final double y =
            backBaseY + (row * wallTileHeight) + (wallTileHeight / 2);
        positions.add(Offset(x, y));

        // Add intermediate positions for complete back wall coverage
        for (int extra = 1; extra <= 2; extra++) {
          positions.add(Offset(x - (extra * 15), y));
          positions.add(Offset(x + (extra * 15), y));
        }
      }
    }

    // Add some intermediate positions for smoother placement
    for (int r = 0; r < gridRows; r++) {
      // Left wall intermediate positions
      positions.add(
        Offset(
          leftCenterX - 20,
          leftBaseY + (r * wallTileHeight) + (wallTileHeight / 2),
        ),
      );
      positions.add(
        Offset(
          leftCenterX + 20,
          leftBaseY + (r * wallTileHeight) + (wallTileHeight / 2),
        ),
      );

      // Right wall intermediate positions
      positions.add(
        Offset(
          rightCenterX - 20,
          rightBaseY + (r * wallTileHeight) + (wallTileHeight / 2),
        ),
      );
      positions.add(
        Offset(
          rightCenterX + 20,
          rightBaseY + (r * wallTileHeight) + (wallTileHeight / 2),
        ),
      );
    }

    // Add wall positions around stair area (the wall highlighted by red line)
    if (stairArea != null) {
      // Wall positions along the stair wall (right side of stairs)
      double stairWallX = stairArea!.right + 30; // Wall next to stairs
      double stairWallStartY = stairArea!.top - 60; // Start higher than stairs
      double stairWallEndY = stairArea!.bottom + 40; // End lower than stairs

      // Add multiple positions along the stair wall
      for (int i = 0; i < 8; i++) {
        // 8 positions along stair wall
        double y = stairWallStartY + (i * 40); // 40 pixel spacing
        if (y <= stairWallEndY) {
          positions.add(Offset(stairWallX, y));
          // Add slight variations for better placement
          positions.add(Offset(stairWallX - 15, y));
          positions.add(Offset(stairWallX + 15, y));
        }
      }

      // Add positions on the wall behind stairs (back wall near stairs)
      double stairBackWallX = stairArea!.left - 30; // Wall behind stairs
      for (int i = 0; i < 6; i++) {
        // 6 positions on back wall near stairs
        double y = stairWallStartY + (i * 40);
        if (y <= stairWallEndY) {
          positions.add(Offset(stairBackWallX, y));
          positions.add(Offset(stairBackWallX - 15, y));
          positions.add(Offset(stairBackWallX + 15, y));
        }
      }
    }

    return positions;
  }

  // 5. HELPER: Find nearest valid spot

  Offset _findSafePosition(bool isOnSecondFloor) {
    if (isOnSecondFloor && secondFloorRows > 0 && secondFloorCols > 0) {
      // Use painter's coordinate system for second floor
      double secondGridHeightOffset = -100;
      if (secondFloorCols == 4) {
        secondGridHeightOffset = -100;
      }

      final adjustedCenterX = centerX + 0;
      final adjustedCenterY = centerY + secondGridHeightOffset;
      return Offset(adjustedCenterX, adjustedCenterY);
    } else {
      // Main floor center
      return Offset(centerX, centerY);
    }
  }

  bool isValidFloorPosition(
    int targetRow,
    int targetCol,
    int widthInTiles,
    int heightInTiles,
    bool isOnSecondFloor,
  ) {
    int maxRows = isOnSecondFloor ? secondFloorRows : gridRows;
    int maxCols = isOnSecondFloor ? secondFloorCols : gridCols;

    // Explicitly allow main floor M(0,2) (and nearby cells previously requested)
    if (!isOnSecondFloor &&
        ((targetRow == 0 && targetCol == 2) ||
            (targetRow == 0 && targetCol == 3) ||
            (targetRow == 1 && targetCol == 2) ||
            (targetRow == 1 && targetCol == 3))) {
      return true;
    }

    // Simple bounds check
    bool valid = (targetRow >= 0 &&
        targetCol >= 0 &&
        // Ensure the entire furniture footprint fits within the grid
        targetRow + heightInTiles <= maxRows &&
        targetCol + widthInTiles <= maxCols);

    print(
        '🔧 Position ($targetRow, $targetCol) in ${maxRows}x${maxCols} grid: ${valid ? "✅" : "❌"}');

    return valid;
  }

  bool isWithinFloorDragBounds(
    Offset position,
    int widthInTiles,
    int heightInTiles,
  ) {
    for (final center in validFloorCenters) {
      final tileRect = Rect.fromCenter(
        center: center,
        width: tileWidth - 6,
        height: tileHeight - 6,
      );
      if (tileRect.contains(position)) return true;
    }
    return false;
  }

  static const double TILE_WIDTH = 70.0; // or 60.0 matching your tile size
  static const double TILE_HEIGHT = 35.0;
  static const double WALL_HEIGHT = 200.0;
  void _snapFurnitureToGrid(FurnitureItem item) {
    double centerX = this.centerX; // centerX saved in your state/widget
    double centerY = this.centerY;
    int gridCols = this.gridCols; // number of columns in grid
    double tileWidth = TILE_WIDTH; // use your constant or variable
    double wallHeight = WALL_HEIGHT; // define WALL_HEIGHT constant somewhere
    Rect? stairArea = this.stairArea; // stairArea stored in your state/widget

    if (item.type == FurnitureType.wall) {
      final Rect dropRect = Rect.fromLTWH(
        item.position.dx - (tileWidth * 0.35),
        item.position.dy - (tileWidth * 0.9),
        tileWidth * 0.7,
        tileWidth * 1.2,
      );

      bool isInWallArea = isInsideWallArea(
        dropRect,
        centerX,
        centerY,
        gridCols,
        tileWidth,
        wallHeight,
        stairArea,
      );

      // HARD GUARD: if this rectangle overlaps any floor grid, do NOT allow
      final bool overlapsAnyFloor =
          isInsideMainFloorGrid(dropRect) || isInsideSecondFloorGrid(dropRect);

      if (isInWallArea && !overlapsAnyFloor) {
        setState(() {
          item.isOnSecondFloor = false;
          draggingItem = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Placed on wall.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
          ),
        );
        return;
      }

      // Not in wall area - snap forcibly
      List<Offset> wallPositions = _getValidWallPositions();
      // Filter out any wall positions that would overlap a floor tile
      List<Offset> filtered = wallPositions.where((pos) {
        final Rect r = Rect.fromLTWH(
          pos.dx - (tileWidth * 0.35),
          pos.dy - (tileWidth * 0.9),
          tileWidth * 0.7,
          tileWidth * 1.2,
        );
        return !isInsideMainFloorGrid(r) && !isInsideSecondFloorGrid(r);
      }).toList();

      if (filtered.isNotEmpty) {
        wallPositions = filtered;
      }
      if (wallPositions.isEmpty) {
        // No wall positions, reset to center
        setState(() {
          item.position = Offset(centerX, centerY);
          item.isOnSecondFloor = false;
          draggingItem = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No valid wall positions available.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      Offset nearestPos = wallPositions.reduce((a, b) =>
          (a - item.position).distance < (b - item.position).distance ? a : b);

      const double strictSnapThreshold = 60;

      final double dist = (nearestPos - item.position).distance;
      if (dist <= strictSnapThreshold) {
        // Snap to nearest wall point within threshold
        setState(() {
          item.position = nearestPos;
          item.isOnSecondFloor = false;
          draggingItem = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Snapped to nearest wall position.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 1),
          ),
        );
        return;
      }

      // Too far away, reset forcibly to first valid wall position
      setState(() {
        item.position = wallPositions.first;
        item.isOnSecondFloor = false;
        draggingItem = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Wall furniture must be placed on walls only. Resetting.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // if (item.type == FurnitureType.wall) {
    //   final Rect dropRect = Rect.fromLTWH(
    //     item.position.dx - (tileWidth * 0.35),
    //     item.position.dy - (tileHeight * 0.9),
    //     tileWidth * 0.7,
    //     tileHeight * 1.2,
    //   );
    //
    //   bool isInWallArea = isInsideWallArea(dropRect);
    //
    //   if (isInWallArea) {
    //     // User dropped within wall area; keep exact position
    //     setState(() {
    //       item.isOnSecondFloor = false;
    //       draggingItem = null;
    //     });
    //     ScaffoldMessenger.of(context).showSnackBar(
    //       const SnackBar(
    //         content: Text('Placed on wall.'),
    //         backgroundColor: Colors.green,
    //         duration: Duration(seconds: 1),
    //       ),
    //     );
    //     return;
    //   }
    //
    //   // Else snap to nearest valid wall position forcibly
    //   List<Offset> wallPositions = _getValidWallPositions();
    //
    //   if (wallPositions.isEmpty) {
    //     ScaffoldMessenger.of(context).showSnackBar(
    //       const SnackBar(
    //         content: Text('No valid wall positions available.'),
    //         backgroundColor: Colors.red,
    //         duration: Duration(seconds: 2),
    //       ),
    //     );
    //     setState(() {
    //       item.position = Offset(centerX, centerY);
    //       draggingItem = null;
    //       item.isOnSecondFloor = false;
    //     });
    //     return;
    //   }
    //
    //   Offset nearestPos = wallPositions.first;
    //   double minDistance = double.infinity;
    //   for (final pos in wallPositions) {
    //     double dist = (pos - item.position).distance;
    //     if (dist < minDistance) {
    //       minDistance = dist;
    //       nearestPos = pos;
    //     }
    //   }
    //
    //   const double strictSnapThreshold = 60;
    //
    //   if (minDistance <= strictSnapThreshold) {
    //     setState(() {
    //       item.position = nearestPos;
    //       item.isOnSecondFloor = false;
    //       draggingItem = null;
    //     });
    //     ScaffoldMessenger.of(context).showSnackBar(
    //       const SnackBar(
    //         content: Text('Snapped to nearest wall position.'),
    //         backgroundColor: Colors.orange,
    //         duration: Duration(seconds: 1),
    //       ),
    //     );
    //     return;
    //   }
    //
    //   // If too far, reset forcibly to first valid wall position (never on floor)
    //   setState(() {
    //     item.position = wallPositions.first;
    //     item.isOnSecondFloor = false;
    //     draggingItem = null;
    //   });
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(
    //       content:
    //           Text('Wall furniture must be placed on walls only. Resetting.'),
    //       backgroundColor: Colors.red,
    //       duration: Duration(seconds: 2),
    //     ),
    //   );
    //   return;
    // }
    // Special handling for plush furniture - perfect tile snapping
    if (item.imagePath.endsWith('plush_1.png')) {
      bool attemptedSecond = isOnSecondFloor(item.position);
      Point<int> gridPos = screenToGrid(item.position, attemptedSecond);

      // For plush, always snap to exact tile coordinates
      Offset perfectSnapPosition =
          gridToScreen(gridPos.x, gridPos.y, attemptedSecond);

      setState(() {
        item.position = perfectSnapPosition;
        item.gridRow = gridPos.x;
        item.gridCol = gridPos.y;
        item.isOnSecondFloor = attemptedSecond;
        draggingItem = null;
      });

      print(
          '🧸 Plush SNAPPED to exact tile coordinates: (${gridPos.x}, ${gridPos.y}) -> (${perfectSnapPosition.dx.toInt()}, ${perfectSnapPosition.dy.toInt()})');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Plush snapped to tile (${gridPos.x}, ${gridPos.y})${attemptedSecond ? " (2nd floor)" : ""}!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    bool attemptedSecond = isOnSecondFloor(item.position);
    Point<int> gridPos = screenToGrid(item.position, attemptedSecond);

    bool allowedOnSecond =
        (item.type == FurnitureType.floor || item.type == FurnitureType.carpet);

    if (attemptedSecond && !allowedOnSecond) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${item.imagePath.split("/").last} cannot be placed on the second floor.'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );

      Point<int>? fallback = findNearestValidPosition(
        gridPos.x,
        gridPos.y,
        item.widthInTiles,
        item.heightInTiles,
        false,
        item,
      );

      if (fallback != null) {
        Offset snappedPos = gridToScreen(fallback.x, fallback.y, false);
        setState(() {
          item.position = snappedPos;
          item.gridRow = fallback.x;
          item.gridCol = fallback.y;
          item.isOnSecondFloor = false;
          draggingItem = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Moved to main floor at (${fallback.x}, ${fallback.y}).'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      } else {
        final safe = _findSafePosition(false);
        setState(() {
          item.position = safe;
          item.isOnSecondFloor = false;
          draggingItem = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No space on main floor — moved to safe area.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
    }

    if (isValidPosition(gridPos.x, gridPos.y, item.widthInTiles,
        item.heightInTiles, attemptedSecond, item)) {
      Offset snappedPos = gridToScreen(gridPos.x, gridPos.y, attemptedSecond);
      setState(() {
        item.position = snappedPos;
        item.gridRow = gridPos.x;
        item.gridCol = gridPos.y;
        item.isOnSecondFloor = attemptedSecond;
        draggingItem = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Furniture placed at grid (${gridPos.x}, ${gridPos.y})${attemptedSecond ? " (2nd)" : ""}!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    Point<int>? nearestSameFloor = findNearestValidPosition(
        gridPos.x,
        gridPos.y,
        item.widthInTiles,
        item.heightInTiles,
        attemptedSecond,
        item);
    if (nearestSameFloor != null) {
      Offset snappedPos =
          gridToScreen(nearestSameFloor.x, nearestSameFloor.y, attemptedSecond);
      setState(() {
        item.position = snappedPos;
        item.gridRow = nearestSameFloor.x;
        item.gridCol = nearestSameFloor.y;
        item.isOnSecondFloor = attemptedSecond;
        draggingItem = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Furniture moved to nearest valid spot (${nearestSameFloor.x}, ${nearestSameFloor.y})${attemptedSecond ? " (2nd)" : ""}!'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    bool otherFloor = !attemptedSecond;
    if (otherFloor &&
        (item.type == FurnitureType.floor ||
            item.type == FurnitureType.carpet)) {
      Point<int>? nearestOther = findNearestValidPosition(gridPos.x, gridPos.y,
          item.widthInTiles, item.heightInTiles, otherFloor, item);
      if (nearestOther != null) {
        Offset snappedPos =
            gridToScreen(nearestOther.x, nearestOther.y, otherFloor);
        setState(() {
          item.position = snappedPos;
          item.gridRow = nearestOther.x;
          item.gridCol = nearestOther.y;
          item.isOnSecondFloor = otherFloor;
          draggingItem = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'No spot on attempted floor — moved to other floor at (${nearestOther.x}, ${nearestOther.y}).'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }
    }

    final safePosition = _findSafePosition(attemptedSecond);
    setState(() {
      item.position = safePosition;
      item.isOnSecondFloor = attemptedSecond;
      draggingItem = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No valid position found — moved to safe area.'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 2),
      ),
    );
  }

  // void _snapFurnitureToGridnew(FurnitureItem item) {
  //   if (item.type == FurnitureType.wall) {
  //     // Create a rectangle roughly covering the visual area of the wall furniture
  //     final Rect dropRect = Rect.fromLTWH(
  //       item.position.dx - (tileWidth * 0.35),
  //       item.position.dy - (tileHeight * 0.9),
  //       tileWidth * 0.7,
  //       tileHeight * 1.2,
  //     );
  //
  //     // Check if the furniture is inside the defined wall area
  //     // bool isInWallArea = isInsideWallArea(dropRect);
  //
  //     if (isInWallArea) {
  //       // Keep position exactly where user dropped (inside wall)
  //       setState(() {
  //         item.isOnSecondFloor = false;
  //         draggingItem = null;
  //       });
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text('Placed on wall.'),
  //           backgroundColor: Colors.green,
  //           duration: Duration(seconds: 1),
  //         ),
  //       );
  //       return;
  //     } else {
  //       // Get list of valid wall positions
  //       List<Offset> wallPositions = _getValidWallPositions();
  //
  //       if (wallPositions.isNotEmpty) {
  //         Offset nearestPos = wallPositions.first;
  //         double minDistance = double.infinity;
  //
  //         // Find nearest wall position to snap to
  //         for (Offset wallPos in wallPositions) {
  //           double distance = (wallPos - item.position).distance;
  //           if (distance < minDistance) {
  //             minDistance = distance;
  //             nearestPos = wallPos;
  //           }
  //         }
  //
  //         // Reduced snapping distance threshold for safer snapping on wall only
  //         const maxSnapDistance = 60; // previously 90, lowered for strictness
  //
  //         if (minDistance < maxSnapDistance) {
  //           // Snap furniture to nearest valid wall position
  //           setState(() {
  //             item.position = nearestPos;
  //             item.isOnSecondFloor = false;
  //             draggingItem = null;
  //           });
  //           ScaffoldMessenger.of(context).showSnackBar(
  //             const SnackBar(
  //               content: Text('Wall furniture moved to nearest wall position!'),
  //               backgroundColor: Colors.orange,
  //               duration: Duration(seconds: 1),
  //             ),
  //           );
  //           return;
  //         }
  //       }
  //
  //       // If no valid nearby wall position found, reject placement on floor
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text('Please drop wall items on the wall only.'),
  //           backgroundColor: Colors.red,
  //           duration: Duration(seconds: 2),
  //         ),
  //       );
  //       return;
  //     }
  //   }
  //
  //   // Floor furniture handling (existing code remains unchanged)
  //   bool attemptedSecond = isOnSecondFloor(item.position);
  //   Point<int> gridPos = screenToGrid(item.position, attemptedSecond);
  //
  //   bool allowedOnSecond =
  //       (item.type == FurnitureType.floor || item.type == FurnitureType.carpet);
  //   if (attemptedSecond && !allowedOnSecond) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text(
  //           '${item.imagePath.split("/").last} cannot be placed on the second floor.',
  //         ),
  //         backgroundColor: Colors.red,
  //         duration: const Duration(seconds: 2),
  //       ),
  //     );
  //
  //     Point<int>? fallback = findNearestValidPosition(
  //       gridPos.x,
  //       gridPos.y,
  //       item.widthInTiles,
  //       item.heightInTiles,
  //       false,
  //       item,
  //     );
  //
  //     if (fallback != null) {
  //       Offset snappedPos = gridToScreen(fallback.x, fallback.y, false);
  //       setState(() {
  //         item.position = snappedPos;
  //         item.gridRow = fallback.x;
  //         item.gridCol = fallback.y;
  //         item.isOnSecondFloor = false;
  //         draggingItem = null;
  //       });
  //
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text(
  //             'Moved to main floor at (${fallback.x}, ${fallback.y}).',
  //           ),
  //           backgroundColor: Colors.orange,
  //           duration: const Duration(seconds: 2),
  //         ),
  //       );
  //       return;
  //     } else {
  //       final safe = _findSafePosition(false);
  //       setState(() {
  //         item.position = safe;
  //         item.isOnSecondFloor = false;
  //         draggingItem = null;
  //       });
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text('No space on main floor — moved to safe area.'),
  //           backgroundColor: Colors.red,
  //           duration: Duration(seconds: 2),
  //         ),
  //       );
  //       return;
  //     }
  //   }
  //   if (isValidPosition(
  //     gridPos.x,
  //     gridPos.y,
  //     item.widthInTiles,
  //     item.heightInTiles,
  //     attemptedSecond,
  //     item,
  //   )) {
  //     Offset snappedPos = gridToScreen(gridPos.x, gridPos.y, attemptedSecond);
  //     setState(() {
  //       item.position = snappedPos;
  //       item.gridRow = gridPos.x;
  //       item.gridCol = gridPos.y;
  //       item.isOnSecondFloor = attemptedSecond;
  //       draggingItem = null;
  //     });
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text(
  //             'Furniture placed at grid (${gridPos.x}, ${gridPos.y})${attemptedSecond ? " (2nd)" : ""}!'),
  //         backgroundColor: Colors.green,
  //         duration: const Duration(seconds: 1),
  //       ),
  //     );
  //     return;
  //   }
  //
  //   // Not valid where dropped - try nearest spot
  //   Point<int>? nearestSameFloor = findNearestValidPosition(
  //     gridPos.x,
  //     gridPos.y,
  //     item.widthInTiles,
  //     item.heightInTiles,
  //     attemptedSecond,
  //     item,
  //   );
  //
  //   if (nearestSameFloor != null) {
  //     Offset snappedPos = gridToScreen(
  //       nearestSameFloor.x,
  //       nearestSameFloor.y,
  //       attemptedSecond,
  //     );
  //     setState(() {
  //       item.position = snappedPos;
  //       item.gridRow = nearestSameFloor.x;
  //       item.gridCol = nearestSameFloor.y;
  //       item.isOnSecondFloor = attemptedSecond;
  //       draggingItem = null;
  //     });
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text(
  //           'Furniture moved to nearest valid spot (${nearestSameFloor.x}, ${nearestSameFloor.y})${attemptedSecond ? " (2nd)" : ""}!',
  //         ),
  //         backgroundColor: Colors.orange,
  //         duration: const Duration(seconds: 1),
  //       ),
  //     );
  //     return;
  //   }
  //
  //   // Other floor fallback for floor/carpet items only
  //   bool otherFloor = !attemptedSecond;
  //   if (otherFloor &&
  //       (item.type == FurnitureType.floor ||
  //           item.type == FurnitureType.carpet)) {
  //     Point<int>? nearestOther = findNearestValidPosition(
  //       gridPos.x,
  //       gridPos.y,
  //       item.widthInTiles,
  //       item.heightInTiles,
  //       otherFloor,
  //       item,
  //     );
  //     if (nearestOther != null) {
  //       Offset snappedPos = gridToScreen(
  //         nearestOther.x,
  //         nearestOther.y,
  //         otherFloor,
  //       );
  //       setState(() {
  //         item.position = snappedPos;
  //         item.gridRow = nearestOther.x;
  //         item.gridCol = nearestOther.y;
  //         item.isOnSecondFloor = otherFloor;
  //         draggingItem = null;
  //       });
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text(
  //             'No spot on attempted floor — moved to other floor at (${nearestOther.x}, ${nearestOther.y}).',
  //           ),
  //           backgroundColor: Colors.orange,
  //           duration: const Duration(seconds: 2),
  //         ),
  //       );
  //       return;
  //     }
  //   }
  //
  //   // Ultimate fallback safe area in center of floor
  //   final safePosition = _findSafePosition(attemptedSecond);
  //   setState(() {
  //     item.position = safePosition;
  //     item.isOnSecondFloor = attemptedSecond;
  //     draggingItem = null;
  //   });
  //   ScaffoldMessenger.of(context).showSnackBar(
  //     const SnackBar(
  //       content: Text('No valid position found — moved to safe area.'),
  //       backgroundColor: Colors.red,
  //       duration: Duration(seconds: 2),
  //     ),
  //   );
  // }

  Widget _buildRoomFurniture() {
    return Stack(
      children: roomFurniture.asMap().entries.map((entry) {
        final item = entry.value;

        // CRITICAL FIX: Wall items MUST use item.position for both display and dragging
        Offset displayPosition;

        if (item.type == FurnitureType.wall) {
          // Wall items always use their current position (for dragging and display)
          displayPosition = item.position;
          print(
              '🔧 Wall item display at: (${displayPosition.dx.toInt()}, ${displayPosition.dy.toInt()})');
        } else {
          // Floor items use grid positioning only when not dragging
          if (draggingItem == item) {
            displayPosition = item.position; // Use live position during drag
          } else {
            displayPosition = gridToScreen(
              item.gridRow,
              item.gridCol,
              item.isOnSecondFloor,
            );
          }
        }

        // Compute footprint base row/col for painting: use live screen position
        // during drag so the red outline matches the item's visual location.
        int footprintRow = item.gridRow;
        int footprintCol = item.gridCol;
        // Use shared orientation for Oak Bed to derive effective footprint
        int footprintWidth = item.widthInTiles;
        int footprintHeight = item.heightInTiles;
        if (item.imagePath.endsWith('oakbed_w_.png')) {
          final BedOrientation o =
              item.bedOrientation ?? BedOrientation.horizontal;
          footprintWidth =
              o == BedOrientation.horizontal ? 3 : 2; // tiles (oak bed design)
          footprintHeight = o == BedOrientation.horizontal ? 2 : 3;
        } else {
          // Treat flip as orientation change for footprint when non-square
          if (item.isFlipped && item.widthInTiles != item.heightInTiles) {
            footprintWidth = item.heightInTiles;
            footprintHeight = item.widthInTiles;
          }
        }
        // Treat flip as orientation change for footprint when non-square
        if (item.isFlipped && item.widthInTiles != item.heightInTiles) {
          footprintWidth = item.heightInTiles;
          footprintHeight = item.widthInTiles;
        }
        if (draggingItem == item && item.type == FurnitureType.floor) {
          final Point<int> temp = screenToGridMultiTile(
            displayPosition,
            item.isOnSecondFloor,
            footprintWidth,
            footprintHeight,
          );
          footprintRow = temp.x;
          footprintCol = temp.y;
        }

        return Positioned(
          left: displayPosition.dx -
              (((item.imagePath.endsWith('oakbed_w_.png')
                          ? footprintWidth
                          : item.widthInTiles) *
                      tileWidth) /
                  2),
          top: displayPosition.dy -
              (((item.imagePath.endsWith('oakbed_w_.png')
                          ? footprintHeight
                          : item.heightInTiles) *
                      tileHeight) /
                  2),
          child: GestureDetector(
            onTap: () {
              setState(() {
                if (item.imagePath.endsWith('oakbed_w_.png')) {
                  // Toggle shared orientation for Oak Bed with boundary validation
                  final currentOrientation =
                      item.bedOrientation ?? BedOrientation.horizontal;
                  final newOrientation =
                      currentOrientation == BedOrientation.horizontal
                          ? BedOrientation.vertical
                          : BedOrientation.horizontal;

                  print(
                      '🛏️ Oak Bed FLIP ATTEMPT: $currentOrientation → $newOrientation');

                  // Calculate new footprint dimensions
                  final newFootprintWidth =
                      newOrientation == BedOrientation.horizontal ? 3 : 2;
                  final newFootprintHeight =
                      newOrientation == BedOrientation.horizontal ? 2 : 3;

                  // Check if the new orientation would fit within room bounds
                  final maxRow =
                      item.isOnSecondFloor ? secondFloorRows : gridRows;
                  final maxCol =
                      item.isOnSecondFloor ? secondFloorCols : gridCols;

                  if (item.gridRow + newFootprintWidth <= maxRow &&
                      item.gridCol + newFootprintHeight <= maxCol) {
                    // Safe to change orientation - oak bed stays within boundaries
                    item.bedOrientation = newOrientation;
                    print(
                        '✅ Oak Bed FLIP ACTION: $currentOrientation → $newOrientation');
                    print(
                        '🔄 New footprint: ${newFootprintWidth}x${newFootprintHeight} tiles');
                    print(
                        '🔄 New rotation: ${newOrientation == BedOrientation.vertical ? "90°" : "0°"}');
                  } else {
                    // Show error message if orientation change would go out of bounds
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Cannot flip oak bed - would go outside room bounds!'),
                        backgroundColor: Colors.red,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                } else {
                  item.isFlipped = !item.isFlipped;
                }
              });
            },
            onLongPress: () {
              _showFurnitureOptionsDialog(item);
            },
            onPanStart: (details) {
              setState(() {
                draggingItem = item;
              });
              HapticFeedback.mediumImpact();
              print(
                '🔧 DRAGGING: ${item.imagePath.split('/').last} (${item.widthInTiles}x${item.heightInTiles})',
              );
            },
            onPanUpdate: (details) {
              final Offset tentative = item.position + details.delta;
              setState(() {
                item.position = tentative;
              });
            },
            onPanEnd: (details) {
              print('🔧 DRAG ENDED: ${item.imagePath.split('/').last}');
              HapticFeedback.lightImpact();

              Future.delayed(Duration(milliseconds: 200), () {
                if (mounted && draggingItem == item) {
                  if (!isInsideRoom(item.position)) {
                    final safePosition = _findSafePosition(
                      item.isOnSecondFloor,
                    );

                    setState(() {
                      item.position = safePosition;
                      draggingItem = null;
                    });

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Furniture moved back to safe area'),
                        backgroundColor: Colors.orange,
                        duration: Duration(seconds: 1),
                      ),
                    );
                    return;
                  }
                  if (item.type == FurnitureType.wall) {
                    _snapFurnitureToGrid(item);
                    return;
                  }
                  _snapFurnitureToGridMobile(item);
                }
              });
            },
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationY(item.isFlipped ? math.pi : 0),
              child: Container(
                width: (item.imagePath.endsWith('oakbed_w_.png')
                        ? footprintWidth
                        : item.widthInTiles) *
                    tileWidth,
                height: (item.imagePath.endsWith('oakbed_w_.png')
                        ? footprintHeight
                        : item.heightInTiles) *
                    tileHeight,
                decoration: BoxDecoration(
                  border: draggingItem == item
                      ? Border.all(color: Colors.red, width: 2)
                      : null,
                  borderRadius: BorderRadius.circular(4),
                  color: draggingItem == item
                      ? Colors.red.withOpacity(0.1)
                      : Colors.transparent,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (item.type == FurnitureType.floor)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _FootprintPainter(
                            baseRow: footprintRow,
                            baseCol: footprintCol,
                            widthInTiles: footprintWidth,
                            heightInTiles: footprintHeight,
                            isOnSecondFloor: item.isOnSecondFloor,
                            tileWidth: tileWidth,
                            tileHeight: tileHeight,
                            displayCenter: displayPosition,
                            gridToScreen: (int r, int c, bool s) =>
                                gridToScreen(r, c, s),
                          ),
                        ),
                      ),
                    Center(
                      child: item.type == FurnitureType.wall
                          ? Image.asset(
                              item.imagePath,
                              width: item.widthInTiles * tileWidth * 0.9,
                              height: item.heightInTiles * tileHeight * 0.9,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: item.widthInTiles * tileWidth * 0.9,
                                  height: item.heightInTiles * tileHeight * 0.9,
                                  color: Colors.grey.shade200,
                                  child: Icon(
                                    Icons.picture_in_picture,
                                    size: math.min(
                                          item.widthInTiles,
                                          item.heightInTiles,
                                        ) *
                                        20,
                                    color: Colors.grey,
                                  ),
                                );
                              },
                            )
                          : item.isAnimated
                              ? SizedBox(
                                  width: item.widthInTiles * tileWidth,
                                  height: item.heightInTiles * tileHeight,
                                  child: Lottie.asset(
                                    item.imagePath,
                                    repeat: true,
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : item.imagePath.endsWith('oakdesk.png')
                                  ? Transform.scale(
                                      scaleX: oakDeskSize,
                                      scaleY: oakDeskSize,
                                      child: Image.asset(
                                        item.imagePath,
                                        width: item.widthInTiles * tileWidth,
                                        height: item.heightInTiles * tileHeight,
                                        fit: BoxFit
                                            .contain, // Changed to prevent cropping
                                        filterQuality: FilterQuality.high,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Container(
                                            width:
                                                item.widthInTiles * tileWidth,
                                            height:
                                                item.heightInTiles * tileHeight,
                                            color: Colors.grey.shade200,
                                            child: Icon(
                                              Icons.picture_in_picture,
                                              size: math.min(
                                                    item.widthInTiles,
                                                    item.heightInTiles,
                                                  ) *
                                                  20,
                                              color: Colors.grey,
                                            ),
                                          );
                                        },
                                      ),
                                    )
                                  : item.imagePath.endsWith('oakbed_w_.png')
                                      ? _buildOakBedWithFootprint(
                                          item, footprintWidth, footprintHeight)
                                      : item.imagePath.endsWith('plush_1.png')
                                          ? _buildPlushWithPerfectCentering(
                                              item)
                                          : Image.asset(
                                              item.imagePath,
                                              width:
                                                  item.widthInTiles * tileWidth,
                                              height: item.heightInTiles *
                                                  tileHeight,
                                              fit: BoxFit.cover,
                                              filterQuality: FilterQuality.high,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Container(
                                                  width: item.widthInTiles *
                                                      tileWidth,
                                                  height: item.heightInTiles *
                                                      tileHeight,
                                                  color: Colors.grey.shade200,
                                                  child: Icon(
                                                    Icons.picture_in_picture,
                                                    size: math.min(
                                                          item.widthInTiles,
                                                          item.heightInTiles,
                                                        ) *
                                                        20,
                                                    color: Colors.grey,
                                                  ),
                                                );
                                              },
                                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

// class _FootprintPainter extends CustomPainter {
//   final int baseRow;
//   final int baseCol;
//   final int widthInTiles;
//   final int heightInTiles;
//   final bool isOnSecondFloor;
//   final double tileWidth;
//   final double tileHeight;
//   final Offset displayCenter;
//   final Offset Function(int, int, bool) gridToScreen;

//   _FootprintPainter({
//     required this.baseRow,
//     required this.baseCol,
//     required this.widthInTiles,
//     required this.heightInTiles,
//     required this.isOnSecondFloor,
//     required this.tileWidth,
//     required this.tileHeight,
//     required this.displayCenter,
//     required this.gridToScreen,
//   });

//   @override
//   void paint(Canvas canvas, Size size) {
//     // Red outline only (no fill) to clearly show occupied tiles
//     final Paint stroke = Paint()
//       ..color = const Color(0xFFFF3B30)
//       ..style = PaintingStyle.stroke
//       ..strokeWidth = 1.5;

//     // Origin (top-left) of this widget in screen space
//     final Offset widgetTopLeft = displayCenter - Offset(size.width / 2, size.height / 2);

//     for (int dr = 0; dr < heightInTiles; dr++) {
//       for (int dc = 0; dc < widthInTiles; dc++) {
//         final int r = baseRow + dr;
//         final int c = baseCol + dc;
//         final Offset center = gridToScreen(r, c, isOnSecondFloor);
//         final Offset localCenter = center - widgetTopLeft;

//         final Path diamond = Path()
//           ..moveTo(localCenter.dx, localCenter.dy - tileHeight / 2 + 1)
//           ..lineTo(localCenter.dx + tileWidth / 2 - 1, localCenter.dy)
//           ..lineTo(localCenter.dx, localCenter.dy + tileHeight / 2 - 1)
//           ..lineTo(localCenter.dx - tileWidth / 2 + 1, localCenter.dy)
//           ..close();
//         canvas.drawPath(diamond, stroke);
//       }
//     }
//   }

//   @override
//   bool shouldRepaint(covariant _FootprintPainter oldDelegate) {
//     return baseRow != oldDelegate.baseRow ||
//         baseCol != oldDelegate.baseCol ||
//         widthInTiles != oldDelegate.widthInTiles ||
//         heightInTiles != oldDelegate.heightInTiles ||
//         isOnSecondFloor != oldDelegate.isOnSecondFloor ||
//         displayCenter != oldDelegate.displayCenter;
//   }
// }

  void _snapFurnitureToGridMobile(FurnitureItem item) {
    print('🔧 SNAPPING: ${item.imagePath.split('/').last}');

    // Route wall furniture through the wall-only placement logic
    if (item.type == FurnitureType.wall) {
      _snapFurnitureToGrid(item);
      return;
    }

    // Determine which floor
    bool targetOnSecond = false;
    if (secondFloorRows > 0 && secondFloorCols > 0) {
      // Prefer geometric containment over raw distance to avoid misclassification
      final Rect probe = Rect.fromCenter(
        center: item.position,
        width: tileWidth * item.widthInTiles,
        height: tileHeight * item.heightInTiles,
      );

      final bool insideSecond = isInsideSecondFloorGrid(probe);
      final bool insideMain = isInsideMainFloorGrid(probe);

      if (insideSecond && !insideMain) {
        targetOnSecond = true;
      } else if (!insideSecond && insideMain) {
        targetOnSecond = false;
      } else {
        // Fallback to distance check if ambiguous (edge cases)
        double secondGridHeightOffset = -100;
        final secondFloorCenterY = centerY + secondGridHeightOffset;
        double distanceToSecond = (item.position.dy - secondFloorCenterY).abs();
        double distanceToMain = (item.position.dy - centerY).abs();
        targetOnSecond = distanceToSecond < distanceToMain;

        // Bias toward second floor plateau when cols==4 and pointer is above main
        if (secondFloorCols == 4 && (item.position.dy < centerY - 10)) {
          targetOnSecond = true;
        }
      }

      // If second floor bounds exist and contain the pointer, force second floor
      if (secondFloorBounds != null &&
          secondFloorBounds!.inflate(8).contains(item.position)) {
        targetOnSecond = true;
      }
    }

    // Override misclassification: ensure M(0,2) is treated as MAIN floor
    if (secondFloorRows > 0 && secondFloorCols > 0) {
      final Point<int> mainCandidate = screenToGridMultiTile(
        item.position,
        false,
        item.widthInTiles,
        item.heightInTiles,
      );
      if (mainCandidate.x == 0 && mainCandidate.y == 2) {
        targetOnSecond = false;
      }
    }

    // Get target grid position
    Point<int> targetGrid = screenToGridMultiTile(
      item.position,
      targetOnSecond,
      item.widthInTiles,
      item.heightInTiles,
    );
    // Keep a copy of the original target before any adjustments
    final Point<int> originalTarget = Point(targetGrid.x, targetGrid.y);

    // Hard edge-fit for second floor cols == 4 so multi-tile items can cover
    if (targetOnSecond && secondFloorCols == 4) {
      final int maxRows = secondFloorRows;
      final int maxCols = secondFloorCols;
      int adjRow = targetGrid.x;
      int adjCol = targetGrid.y;

      // Shift left/up if top-left would exceed grid due to item footprint
      if (adjCol > maxCols - item.widthInTiles) {
        adjCol = math.max(0, maxCols - item.widthInTiles);
      }
      if (adjRow > maxRows - item.heightInTiles) {
        adjRow = math.max(0, maxRows - item.heightInTiles);
      }

      // Additionally, if user points at last column (e.g., y==3) ensure we snap to col that fits
      if (targetGrid.y == maxCols - 1 && item.widthInTiles > 1) {
        adjCol = math.max(0, maxCols - item.widthInTiles);
      }

      targetGrid = Point(adjRow, adjCol);

      // If we adjusted from last column, try placing immediately at the fitting column
      if (item.widthInTiles > 1 &&
          targetGrid.y == maxCols - item.widthInTiles) {
        if (isValidPosition(targetGrid.x, targetGrid.y, item.widthInTiles,
            item.heightInTiles, true, item)) {
          _placeAtPositionMobile(item, targetGrid.x, targetGrid.y, true);
          return;
        }
      }
    }

    // Additional catch: if user explicitly targeted last column (3) with multi-tile
    // attempt a backed placement at (row, 4 - width) even if later logic misses it
    if (targetOnSecond &&
        secondFloorCols == 4 &&
        originalTarget.y == 3 &&
        item.widthInTiles > 1) {
      final int backedCol =
          (secondFloorCols - item.widthInTiles).clamp(0, secondFloorCols);
      if (isValidPosition(originalTarget.x, backedCol, item.widthInTiles,
          item.heightInTiles, true, item)) {
        _placeAtPositionMobile(item, originalTarget.x, backedCol, true);
        return;
      }
    }

    print('🔧 Target grid: (${targetGrid.x}, ${targetGrid.y})');

    // Try exact position first
    if (isValidPosition(targetGrid.x, targetGrid.y, item.widthInTiles,
        item.heightInTiles, targetOnSecond, item)) {
      _placeAtPositionMobile(item, targetGrid.x, targetGrid.y, targetOnSecond);
      return;
    }

    // Get grid dimensions
    int maxRows = targetOnSecond ? secondFloorRows : gridRows;
    int maxCols = targetOnSecond ? secondFloorCols : gridCols;

    // Generate ALL possible positions and sort by distance
    List<Point<int>> allPositions = [];

    for (int row = 0; row < maxRows; row++) {
      for (int col = 0; col < maxCols; col++) {
        allPositions.add(Point(row, col));
      }
    }

    // Sort by distance from target
    allPositions.sort((a, b) {
      double distA = ((a.x - targetGrid.x) * (a.x - targetGrid.x) +
              (a.y - targetGrid.y) * (a.y - targetGrid.y))
          .toDouble();
      double distB = ((b.x - targetGrid.x) * (b.x - targetGrid.x) +
              (b.y - targetGrid.y) * (b.y - targetGrid.y))
          .toDouble();
      return distA.compareTo(distB);
    });

    print('🔍 Trying ${allPositions.length} positions...');

    // Try each position
    for (Point<int> pos in allPositions) {
      if (isValidPosition(pos.x, pos.y, item.widthInTiles, item.heightInTiles,
          targetOnSecond, item)) {
        print('✅ Found valid position: (${pos.x}, ${pos.y})');
        _placeAtPositionMobile(item, pos.x, pos.y, targetOnSecond);
        return;
      }
    }

    // Fallback
    if (targetOnSecond && secondFloorCols == 4) {
      final Point<int> tg = screenToGridMultiTile(
        item.position,
        true,
        item.widthInTiles,
        item.heightInTiles,
      );
      int maxRows = secondFloorRows;
      int maxCols = secondFloorCols;
      for (int radius = 1; radius <= 3; radius++) {
        for (int dr = -radius; dr <= radius; dr++) {
          for (int dc = -radius; dc <= radius; dc++) {
            if (dr.abs() != radius && dc.abs() != radius) continue;
            final int r = (tg.x + dr).clamp(0, maxRows - item.heightInTiles);
            final int c = (tg.y + dc).clamp(0, maxCols - item.widthInTiles);
            if (isValidPosition(
                r, c, item.widthInTiles, item.heightInTiles, true, item)) {
              _placeAtPositionMobile(item, r, c, true);
              return;
            }
          }
        }
      }
    }
    final safePosition = _findSafePosition(targetOnSecond);
    setState(() {
      item.position = safePosition;
      draggingItem = null;
    });

    print('❌ No valid position found');
  }

  void _placeAtPositionMobile(
      FurnitureItem item, int row, int col, bool onSecondFloor) {
    // Use gridToScreen for consistent positioning
    Offset snappedPosition = gridToScreen(row, col, onSecondFloor);

    setState(() {
      item.position = snappedPosition;
      item.gridRow = row;
      item.gridCol = col;
      item.isOnSecondFloor = onSecondFloor;
      draggingItem = null;
    });

    print(
        '✅ PLACED: Furniture at grid ($row, $col) -> screen (${snappedPosition.dx.toInt()}, ${snappedPosition.dy.toInt()})');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Furniture placed at grid ($row, $col)${onSecondFloor ? " (2nd floor)" : ""}!',
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  bool isExactWallPositionAvailable(
    int row,
    int col,
    int widthInTiles,
    int heightInTiles,
    String wallType,
    FurnitureItem? excludeItem,
  ) {
    // Check bounds based on wall type
    int maxRows = (wallType == 'back') ? 2 : gridRows;
    int maxCols = (wallType == 'back') ? gridCols : 2;

    // Check if furniture fits within wall bounds
    if (row < 0 ||
        col < 0 ||
        row + heightInTiles > maxRows ||
        col + widthInTiles > maxCols) {
      print(
        '❌ Out of bounds: ($row, $col) with size ${widthInTiles}x${heightInTiles} on $wallType wall',
      );
      print('   Max bounds: ${maxRows}x${maxCols}');
      return false;
    }

    // Check for overlaps with existing wall furniture on same wall
    for (final f in roomFurniture) {
      if (f == excludeItem) continue;
      if (f.type != FurnitureType.wall || f.wallType != wallType) continue;

      // Check if there's any overlap
      bool rowOverlap = (row < f.gridRow + f.heightInTiles) &&
          (row + heightInTiles > f.gridRow);
      bool colOverlap = (col < f.gridCol + f.widthInTiles) &&
          (col + widthInTiles > f.gridCol);

      if (rowOverlap && colOverlap) {
        print(
          '❌ Overlap with furniture at (${f.gridRow}, ${f.gridCol}) size ${f.widthInTiles}x${f.heightInTiles}',
        );
        return false;
      }
    }

    print(
      '✅ Position available: ($row, $col) size ${widthInTiles}x${heightInTiles} on $wallType wall',
    );
    return true;
  }

  // 6. UPDATE: Enhanced grid to screen conversion for multi-tile furniture
  Offset gridToScreenForFurniture(
    int row,
    int col,
    bool isSecondFloor,
    int widthInTiles,
    int heightInTiles,
  ) {
    double adjustedCenterX = centerX;
    double adjustedCenterY = centerY;

    if (isSecondFloor) {
      // EXACTLY same logic as gridToScreen function
      double secondGridHeightOffset = -100;
      if (secondFloorCols == 4) {
        secondGridHeightOffset = -100;
      }

      adjustedCenterX = centerX + 0; // Same as painter's secondGridCenterX
      adjustedCenterY = centerY +
          secondGridHeightOffset; // Same as painter's secondGridCenterY
    }

    // CRITICAL: Use same isometric calculation as painter and gridToScreen
    final dx = (row - col) * (tileWidth / 2);
    final dy = (row + col) * (tileHeight / 2);

    return Offset(adjustedCenterX + dx, adjustedCenterY + dy);
  }

  Widget _buildFurnitureMenu() {
    final ownedFurniture = currentInventory != null
        ? getOwnedFurnitureTemplates(currentInventory!)
        : <FurnitureTemplate>[];

    return Container(
      height: 170,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Your Furniture - Tap to add to room',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.brown,
                ),
              ),
              if (currentInventory != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade200,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.monetization_on,
                        size: 16,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${currentInventory!.currency}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Expanded(
            child: ownedFurniture.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.home_outlined,
                          size: 40,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No furniture owned yet',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: _openBuyFurnitureSheet,
                          child: Text(
                            'Tap here to buy furniture',
                            style: TextStyle(
                              color: const Color.fromARGB(255, 32, 21, 17),
                              decoration: TextDecoration.underline,
                              fontSize: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: ownedFurniture.length,
                    itemBuilder: (context, index) {
                      final template = ownedFurniture[index];
                      final isAlreadyInRoom = isFurnitureAlreadyInRoom(
                        template,
                      );

                      return GestureDetector(
                        onTap: () => addFurnitureToRoom(template),
                        child: Container(
                          width: 80,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: isAlreadyInRoom
                                ? Colors.grey.shade300
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isAlreadyInRoom
                                  ? Colors.red
                                  : Colors.grey.shade300,
                              width: isAlreadyInRoom ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Opacity(
                                opacity: isAlreadyInRoom ? 0.5 : 1.0,
                                child: template.isAnimated
                                    ? SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: Lottie.asset(
                                          template.imagePath,
                                          repeat: true,
                                          fit: BoxFit.contain,
                                        ),
                                      )
                                    : Image.asset(
                                        template.imagePath,
                                        width: 40,
                                        height: 40,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Container(
                                            width: 40,
                                            height: 40,
                                            color: Colors.grey.shade200,
                                            child: const Icon(
                                              Icons.chair,
                                              size: 20,
                                              color: Colors.grey,
                                            ),
                                          );
                                        },
                                      ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isAlreadyInRoom
                                    ? '${template.name}\n(Added)'
                                    : template.name,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isAlreadyInRoom
                                      ? Colors.red
                                      : Colors.black,
                                  fontWeight: isAlreadyInRoom
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridOverlay() {
    if (!showGrid) return Container(); // Only show when showGrid is true

    List<Widget> gridWidgets = [];

    // Main floor grid (blue)
    for (int row = 0; row < gridRows; row++) {
      for (int col = 0; col < gridCols; col++) {
        final center = gridToScreen(row, col, false);

        gridWidgets.add(
          Positioned(
            left: center.dx - (tileWidth / 2),
            top: center.dy - (tileHeight / 2),
            child: Container(
              width: tileWidth,
              height: tileHeight,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.blue.withOpacity(0.3),
                  width: 1,
                ),
                color: Colors.blue.withOpacity(0.05),
              ),
              child: Center(
                child: Text(
                  'M($row,$col)',
                  style: TextStyle(
                    fontSize: 6,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    // Second floor grid - EXACTLY matching painter's positioning logic
    if (secondFloorRows > 0 && secondFloorCols > 0) {
      // Use EXACT same logic as painter
      double secondGridHeightOffset =
          -100; // Negative → upar, Positive → neeche

      // Special case for 4 columns (matching painter's if condition)
      if (secondFloorCols == 4) {
        secondGridHeightOffset = -100; // Keep same offset for 4 cols
      }

      final secondGridCenterX =
          centerX + 0; // x-axis shift (same as paintCenterX)
      final secondGridCenterY = centerY +
          secondGridHeightOffset; // y-axis shift (same as paintCenterY)

      // Loop: pehle rows, phir columns (exactly like painter)
      for (int row = 0; row < secondFloorRows; row++) {
        for (int col = 0; col < secondFloorCols; col++) {
          // Use the SAME isometric calculation as painter's _drawTileWithTexture
          // This matches how painter calculates tile positions
          final dx = (row - col) * tileWidth / 2;
          final dy = (row + col) * tileHeight / 2;

          final center = Offset(secondGridCenterX + dx, secondGridCenterY + dy);
          gridWidgets.add(
            Positioned(
              left: center.dx - (tileWidth / 2),
              top: center.dy - (tileHeight / 2),
              child: Container(
                width: tileWidth,
                height: tileHeight,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.yellow.withOpacity(0.9),
                    width: 2,
                  ),
                  color: Colors.yellow.withOpacity(0.3),
                ),
                child: Center(
                  child: Text(
                    '2F($row,$col)',
                    style: const TextStyle(
                      fontSize: 8,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
      }
    }

    return Stack(children: gridWidgets);
  }

  void upgradeRoom(String option) {
    setState(() {
      switch (option) {
        case '5x5':
          gridRows = 5;
          gridCols = 5;
          secondFloorRows = 0;
          secondFloorCols = 0;
          break;
        case '6x5':
          gridRows = 6;
          gridCols = 5;
          secondFloorRows = 0;
          secondFloorCols = 0;
          break;
        case '6x5+6x2':
          gridRows = 6;
          gridCols = 6;
          secondFloorRows = 6;
          secondFloorCols = 2;
          break;
        case '6x5+6x4':
          gridRows = 6;
          gridCols = 6;
          secondFloorRows = 6;
          secondFloorCols = 4;
          break;
      }
      _generateValidFloorCenters();
      _resetFurniturePositions();
    });
  }

  void _resetFurniturePositions() {
    final centerX = this.centerX;
    final centerY = this.centerY;

    for (int i = 0; i < roomFurniture.length; i++) {
      final item = roomFurniture[i];

      if (item.type == FurnitureType.wall) {
        final currentRect = Rect.fromLTWH(
          item.position.dx - 40,
          item.position.dy - 40,
          80,
          80,
        );
        // if (!isInsideWallArea(currentRect)) {
        //   item.position = Offset(130, 250);
        // }
      } else if (item.type == FurnitureType.floor ||
          item.type == FurnitureType.carpet) {
        final currentRect = Rect.fromLTWH(
          item.position.dx - 40,
          item.position.dy - 40,
          80,
          80,
        );

        bool wasOnSecondFloor = item.isOnSecondFloor;

        if (wasOnSecondFloor &&
            (secondFloorRows == 0 || secondFloorCols == 0)) {
          item.position = Offset(centerX, centerY);
          item.isOnSecondFloor = false;
        } else if (!isInsideMainFloorGrid(currentRect) &&
            !isInsideSecondFloorGrid(currentRect)) {
          if (item.isOnSecondFloor && validSecondFloorCenters.isNotEmpty) {
            item.position =
                validSecondFloorCenters[validSecondFloorCenters.length ~/ 2];
          } else {
            item.position = Offset(centerX, centerY);
            item.isOnSecondFloor = false;
          }
        }
      }
    }
  }

  //................................................................................
  ui.Image? stairsImage;

  // Add this method to load the stairs image
  Future<void> loadStairsImage() async {
    try {
      // Load default stairs image
      final ByteData data = await rootBundle.load('lib/assets/my_stairs.png');
      final Uint8List bytes = data.buffer.asUint8List();
      final Completer<ui.Image> completer = Completer();
      ui.decodeImageFromList(bytes, (ui.Image img) {
        completer.complete(img);
      });
      stairsImage = await completer.future;

      // Also preload second floor templates
      for (final template in secondFloorTemplates) {
        try {
          final ByteData templateData = await rootBundle.load(
            template.imagePath,
          );
          final Uint8List templateBytes = templateData.buffer.asUint8List();
          final ui.Codec codec = await ui.instantiateImageCodec(templateBytes);
          final ui.FrameInfo frameInfo = await codec.getNextFrame();
          floorImageCache[template.imagePath] = frameInfo.image;
        } catch (e) {
          debugPrint(
            'Failed to load second floor template ${template.imagePath}: $e',
          );
        }
      }

      setState(() {});
    } catch (e) {
      print('Error loading stairs image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableRoomHeight = MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom -
        170 // height of your furniture menu
        -
        120; // height of your upgrade buttons etc.

    // Update centerX and centerY for this frame
    screenWidth = MediaQuery.of(context).size.width;
    centerX = screenWidth / 2;
    centerY = availableRoomHeight / 2.2;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Room Decoration"),
        backgroundColor: Colors.blue.shade50,
        elevation: 2,
        actions: [
          if (currentInventory != null)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.shade200,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.monetization_on,
                    color: Colors.orange,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${currentInventory!.currency}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          IconButton(
            icon: Icon(showGrid ? Icons.grid_off : Icons.grid_on),
            tooltip: 'Toggle Grid',
            onPressed: () {
              setState(() {
                showGrid = !showGrid;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Save Room',
            onPressed: saveRoomState,
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            tooltip: 'Clear All Furniture',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Clear All Furniture'),
                  content: const Text(
                    'Are you sure you want to remove all furniture from the room?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        setState(() {
                          roomFurniture.clear();
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            tooltip: 'Buy Furniture',
            onPressed: _openBuyFurnitureSheet,
          ),
          IconButton(
            icon: const Icon(Icons.palette),
            tooltip: 'Floor Textures',
            onPressed: _openFloorTextureSheet,
          ),
          IconButton(
            icon: Icon(Icons.bug_report),
            onPressed: () {
              // Test all grid positions
              for (int row = 0; row < gridRows; row++) {
                for (int col = 0; col < gridCols; col++) {
                  bool valid = isValidPosition(row, col, 1, 1, false, null);
                  print('Position ($row,$col): ${valid ? "✅" : "❌"}');
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Room upgrade buttons
          Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Room Upgrades:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: [
                    ElevatedButton(
                      onPressed: () => upgradeRoom('5x5'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (gridRows == 5 &&
                                gridCols == 5 &&
                                secondFloorRows == 0)
                            ? const Color.fromARGB(255, 195, 144, 126)
                            : null,
                      ),
                      child: const Text("5x5"),
                    ),
                    ElevatedButton(
                      onPressed: () => upgradeRoom('6x5'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (gridRows == 6 &&
                                gridCols == 5 &&
                                secondFloorRows == 0)
                            ? const Color.fromARGB(255, 195, 144, 126)
                            : null,
                      ),
                      child: const Text("6x5"),
                    ),
                    ElevatedButton(
                      onPressed: () => upgradeRoom('6x5+6x2'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (gridRows == 6 &&
                                gridCols == 5 &&
                                secondFloorRows == 6 &&
                                secondFloorCols == 2)
                            ? const Color.fromARGB(255, 195, 144, 126)
                            : null,
                      ),
                      child: const Text("6x5 + 6x2"),
                    ),
                    ElevatedButton(
                      onPressed: () => upgradeRoom('6x5+6x4'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (gridRows == 6 &&
                                gridCols == 5 &&
                                secondFloorRows == 6 &&
                                secondFloorCols == 4)
                            ? const Color.fromARGB(255, 195, 144, 126)
                            : null,
                      ),
                      child: const Text("6x5 + 6x4"),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Room area
          Expanded(
            child: InteractiveViewer(
              boundaryMargin: const EdgeInsets.all(100),
              minScale: 0.5,
              maxScale: 2.5,
              child: Container(
                width: screenWidth,
                height: availableRoomHeight,
                child: Stack(
                  children: [
                    CustomPaint(
                      painter: IsometricRoomPainter(
                        rows: gridRows,
                        cols: gridCols,
                        secondFloorCols: secondFloorCols,
                        secondFloorRows: secondFloorRows,
                        mainFloorTexture: currentMainFloorTexture,
                        secondFloorTexture: currentSecondFloorTexture,
                        floorImageCache: floorImageCache,
                        stairsImage: stairsImage, // Pass the stairs image
                        currentSecondFloorImagePath:
                            currentSecondFloorImagePath,
                        centerX: centerX,
                        centerY: centerY,
                        showGridLines: true, // Show grid lines
                        tileWidth: tileWidth,
                        tileHeight: tileHeight,
                      ),
                      size: Size(screenWidth, availableRoomHeight),
                    ),

                    _buildRoomFurniture(),

                    // Add grid overlay to show grid boxes
                    _buildGridOverlay(),
                  ],
                ),
              ),
            ),
          ),
          // Furniture menu at bottom
          _buildFurnitureMenu(),
        ],
      ),
    );
  }
}

//.....................

class IsometricRoomPainter extends CustomPainter {
  final int rows;
  final int cols;
  final int secondFloorRows;
  final int secondFloorCols;
  final String mainFloorTexture;
  final String secondFloorTexture;
  final Map<String, ui.Image> floorImageCache;
  final ui.Image? stairsImage;
  final String? currentSecondFloorImagePath;
  final double centerX;
  final double centerY;
  final bool showGridLines;
  final double tileWidth;
  final double tileHeight;

  IsometricRoomPainter({
    required this.rows,
    required this.cols,
    this.secondFloorRows = 0,
    this.secondFloorCols = 0,
    required this.mainFloorTexture,
    required this.secondFloorTexture,
    required this.floorImageCache,
    this.stairsImage,
    this.showGridLines = false,
    this.currentSecondFloorImagePath,
    required this.centerX,
    required this.centerY,
    required this.tileWidth,
    required this.tileHeight,
  });

  double wallHeight = 200;

  @override
  //..........
  void paint(Canvas canvas, Size size) {
    // Main floor ka center
    final paintCenterX = this.centerX;
    final paintCenterY = this.centerY;

    // ===== Main Floor Grid =====
    // for (int row = 0; row < rows; row++) {
    //   for (int col = 0; col < cols; col++) {
    //     _drawTileWithTexture(
    //       canvas,
    //       paintCenterX,
    //       paintCenterY,
    //       row,
    //       col,
    //       Colors.brown,
    //       mainFloorTexture,
    //       size,
    //     );
    //   }
    // }
    final mainFloorColor = const Color(0xFFC1A283); // main floor color

    // ===== Main Floor =====
    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        _drawTileWithTexture(
          canvas,
          paintCenterX,
          paintCenterY,
          row,
          col,
          mainFloorColor,
          mainFloorTexture, // main floor texture
          size,
        );
      }
    }

    _drawMainFloorBorder(canvas, paintCenterX, paintCenterY);
    _drawWalls(canvas, paintCenterX, paintCenterY, rows, cols);

    // ===== Second Grid (Independent) =====
    if (secondFloorRows > 0 && secondFloorCols > 0) {
      double secondGridHeightOffset = -100;
      final secondGridCenterX = paintCenterX;
      final secondGridCenterY = paintCenterY + secondGridHeightOffset;

      for (int row = 0; row < secondFloorRows; row++) {
        for (int col = 0; col < secondFloorCols; col++) {
          _drawTileWithTexture(
            canvas,
            secondGridCenterX,
            secondGridCenterY,
            col,
            row,
            mainFloorColor, // same color
            mainFloorTexture, // same texture as main floor
            size,
          );
        }
      }

      // ===== Wall parameters (decide once based on condition) =====
      // Default wall params (used when secondFloorCols != 4)
      double mainWall_posX = paintCenterX - 145; // X-axis move
      double mainWall_posY = paintCenterY + 170; // Y-axis move
      double mainWall_offsetTiles = -2.8;
      double mainWall_widthTiles = 6;
      double mainWall_heightPx = 98;
      double mainWall_forwardBack = 5;
      double mainWall_tileWidthPx = 40.5;
      double mainWall_tileHeightPx = 33;

      double leftWall_posX = paintCenterX + 50; // left–right move
      double leftWall_posY = paintCenterY + 185; // up–down screen move
      double leftWall_offsetTiles = 2.6;
      double leftWall_widthTiles = 2;
      double leftWall_heightPx = 100;

      // If specific cols==4 case, overwrite wall params (no extra draw calls)
      if (secondFloorCols == 4) {
        // override main wall
        mainWall_posX = paintCenterX - 145;
        mainWall_posY = paintCenterY + 170;
        mainWall_offsetTiles = -2.8;
        mainWall_widthTiles = 6;
        mainWall_heightPx = 100; // slightly different height in cols==4
        mainWall_forwardBack = 3;
        mainWall_tileWidthPx = 40.5;
        mainWall_tileHeightPx = 33;

        // override left wall
        leftWall_posX = paintCenterX + 50;
        leftWall_posY = paintCenterY + 185;
        leftWall_offsetTiles = 0.7;
        leftWall_widthTiles = 3.8;
        leftWall_heightPx = 100;
      }

      // ===== Draw walls exactly once using chosen params =====
      _drawGridWall(
        canvas,
        posX: mainWall_posX,
        posY: mainWall_posY,
        offsetTiles: mainWall_offsetTiles,
        widthTiles: mainWall_widthTiles,
        heightPx: mainWall_heightPx,
        forwardBack: mainWall_forwardBack,
        tileWidthPx: mainWall_tileWidthPx,
        tileHeightPx: mainWall_tileHeightPx,
      );

      _drawLeftGridWall(
        canvas,
        posX: leftWall_posX,
        posY: leftWall_posY,
        offsetTiles: leftWall_offsetTiles,
        widthTiles: leftWall_widthTiles,
        heightPx: leftWall_heightPx,
      );
      // ===== Stairs =====
      //     final screenWidth = size.width;
      //     final screenHeight = size.height;

      //     double stairsX, stairsY, stairsWidth, stairsHeight;

      //     if (secondFloorCols == 4) {
      //       stairsX = screenWidth * 0.45; // 32% from left
      //       stairsY = screenHeight * 0.78; // 57% from top
      //       stairsWidth = screenWidth * 0.30; // 59% of screen width
      //       stairsHeight = screenHeight * 0.28; // 32% of screen height
      //     } else {
      //       stairsX = screenWidth * 0.56;
      //       stairsY = screenHeight * 0.69;
      //       stairsWidth = screenWidth * 0.41;
      //       stairsHeight = screenHeight * 0.31;
      //     }

      //     final srcRect = Rect.fromLTWH(
      //       0,
      //       0,
      //       stairsImage!.width.toDouble(),
      //       stairsImage!.height.toDouble(),
      //     );

      //     final dstRect = Rect.fromLTWH(
      //       stairsX,
      //       stairsY,
      //       stairsWidth,
      //       stairsHeight,
      //     );

      //     canvas.drawImageRect(stairsImage!, srcRect, dstRect, Paint());
      //   }
      // }
      Map<String, double> setStairsPosition(
        int secondFloorCols,
        int secondFloorRows,
        double cellWidth,
        double cellHeight,
      ) {
        if (secondFloorCols == 4) {
          // Room 1 ke liye (4 cols)
          return {
            "x": 1.40 * cellWidth, // column 1
            "y": 3.700 * cellHeight, // row 6
            "w": 2 * cellWidth, // width 2 cols
            "h": 2.5 * cellHeight, // height 3 rows
          };
        } else {
          // Room 2 ke liye (else case)
          return {
            "x": 1.01 * cellWidth, // column 2
            "y": 3.1 * cellHeight, // row 5
            "w": 1 * cellWidth, // width 2 cols
            "h": 2.8 * cellHeight, // height 3 rows
          };
        }
      }

      // ✅ function call karke values le lo
      final cellWidth = size.width / secondFloorCols;
      final cellHeight = size.height / secondFloorRows;

      final pos = setStairsPosition(
        secondFloorCols,
        secondFloorRows,
        cellWidth,
        cellHeight,
      );

      // ✅ image ka source rect
      final srcRect = Rect.fromLTWH(
        0,
        0,
        stairsImage!.width.toDouble(),
        stairsImage!.height.toDouble(),
      );

      // ✅ destination rect (stairs ki position aur size)
      final dstRect = Rect.fromLTWH(pos["x"]!, pos["y"]!, pos["w"]!, pos["h"]!);

      // ✅ stairs draw karo
      canvas.drawImageRect(stairsImage!, srcRect, dstRect, Paint());
    }
  }

  void _drawLeftGridWall(
    Canvas canvas, {
    required double posX, // X-axis position
    required double posY, // Y-axis position
    required double offsetTiles,
    required double widthTiles,
    required double heightPx,
    double tileSizePx = 30, // not used anymore for grid
    Color fillColor = const Color(0xFFFFF7EA),
    Color borderColor = const Color(0xFFa5896d),
  }) {
    final Offset step = Offset(tileWidth / 2, -tileHeight / 2); // mirror slope

    // Base bottom points
    final Offset base = Offset(posX, posY) +
        Offset(step.dx * offsetTiles, step.dy * offsetTiles);
    final Offset baseEnd =
        base + Offset(step.dx * widthTiles, step.dy * widthTiles);

    // Top edge points
    final Offset topA = base.translate(0, -heightPx);
    final Offset topB = baseEnd.translate(0, -heightPx);

    // Wall shape
    final Path wall = Path()
      ..moveTo(base.dx, base.dy)
      ..lineTo(baseEnd.dx, baseEnd.dy)
      ..lineTo(topB.dx, topB.dy)
      ..lineTo(topA.dx, topA.dy)
      ..close();

    // Fill base color
    canvas.drawPath(
      wall,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );

    // Border
    canvas.drawPath(
      wall,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _drawGridWall(
    Canvas canvas, {
    required double posX, // X-axis position
    required double posY, // Y-axis position
    required double offsetTiles,
    required double widthTiles,
    required double heightPx,
    double forwardBack = 0, // Forward (+) / Backward (-) movement

    double tileWidthPx = 40.5, // ✅ Horizontal grid spacing
    double tileHeightPx = 33, // ✅ Vertical grid spacing

    Color fillColor = const Color(0xFFFFF7EA),
    Color borderColor = const Color(0xFFa5896d),
    Color gridColor = const Color(0xFFd6c2aa),
  }) {
    final Offset step = Offset(tileWidth / 2, tileHeight / 2);

    // Forward/backward shift in isometric space
    posX += forwardBack * step.dx;
    posY -= forwardBack * step.dy;

    // Base bottom points
    final Offset base = Offset(posX, posY) +
        Offset(step.dx * offsetTiles, step.dy * offsetTiles);
    final Offset baseEnd =
        base + Offset(step.dx * widthTiles, step.dy * widthTiles);

    // Top edge points
    final Offset topA = base.translate(0, -heightPx);
    final Offset topB = baseEnd.translate(0, -heightPx);

    // Wall shape
    final Path wall = Path()
      ..moveTo(base.dx, base.dy)
      ..lineTo(baseEnd.dx, baseEnd.dy)
      ..lineTo(topB.dx, topB.dy)
      ..lineTo(topA.dx, topA.dy)
      ..close();

    // Fill base color
    canvas.drawPath(
      wall,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );

    // Draw vertical grid lines (based on tileWidthPx)
    final double wallLength = (baseEnd - base).distance;
    final int verticalCount = (wallLength / tileWidthPx).ceil();
    for (int i = 1; i < verticalCount; i++) {
      final double t = i / verticalCount;
      final Offset bottomPoint = Offset.lerp(base, baseEnd, t)!;
      final Offset topPoint = Offset.lerp(topA, topB, t)!;
      canvas.drawLine(
        bottomPoint,
        topPoint,
        Paint()
          ..color = gridColor
          ..strokeWidth = 1,
      );
    }

    // Draw horizontal grid lines (based on tileHeightPx)
    final int horizontalCount = (heightPx / tileHeightPx).ceil();
    for (int j = 1; j < horizontalCount; j++) {
      final double yOff = -j * tileHeightPx;
      final Offset left = base.translate(0, yOff);
      final Offset right = baseEnd.translate(0, yOff);
      canvas.drawLine(
        left,
        right,
        Paint()
          ..color = gridColor
          ..strokeWidth = 1,
      );
    }

    // Border last
    canvas.drawPath(
      wall,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _drawMainFloorBorder(Canvas canvas, double centerX, double centerY) {
    final borderPaint = Paint()
      ..color = const Color(0xFFa5896d)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    // Four corners in correct order (top, right, bottom, left)
    final top = Offset(centerX, centerY - tileHeight / 2);
    final right = Offset(
      centerX + (cols * tileWidth / 2),
      centerY + (cols * tileHeight / 2),
    );
    final bottom = Offset(
      centerX + ((cols - rows) * tileWidth / 2),
      centerY + ((cols + rows) * tileHeight / 2),
    );
    final left = Offset(
      centerX - (rows * tileWidth / 2),
      centerY + (rows * tileHeight / 2),
    );

    final path = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();

    canvas.drawPath(path, borderPaint);
  }

  void _drawTileWithTexture(
    Canvas canvas,
    double centerX,
    double centerY,
    int row,
    int col,
    Color baseColor, // <-- Main floor color pass karo
    String texturePath,
    Size canvasSize,
  ) {
    final dx = (col - row) * this.tileWidth / 2;
    final dy = (col + row) * this.tileHeight / 2;

    final path = Path()
      ..moveTo(centerX + dx, centerY + dy)
      ..lineTo(centerX + dx + tileWidth / 2, centerY + dy + tileHeight / 2)
      ..lineTo(centerX + dx, centerY + dy + tileHeight)
      ..lineTo(centerX + dx - tileWidth / 2, centerY + dy + tileHeight / 2)
      ..close();

    canvas.save();
    canvas.clipPath(path);

    final image = floorImageCache[texturePath];
    final texturePaint = Paint();

    if (image != null) {
      final srcRect = Rect.fromLTWH(
        0,
        0,
        image.width.toDouble(),
        image.height.toDouble(),
      );
      final dstRect = Rect.fromCenter(
        center: Offset(centerX + dx, centerY + dy + tileHeight / 2),
        width: tileWidth,
        height: tileHeight,
      );
      canvas.drawImageRect(image, srcRect, dstRect, Paint());
    } else {
      // Dynamic color based on main floor
      if (texturePath.contains('wood')) {
        texturePaint.color = baseColor; // dynamic color
        canvas.drawPath(path, texturePaint);

        final grainPaint = Paint()
          ..color =
              const Color(0xFFB8860B).withOpacity(0.3) // grain always darker
          ..strokeWidth = 1;

        for (int i = 0; i < 3; i++) {
          canvas.drawLine(
            Offset(
              centerX + dx - tileWidth / 4,
              centerY + dy + (i * tileHeight / 3),
            ),
            Offset(
              centerX + dx + tileWidth / 4,
              centerY + dy + (i * tileHeight / 3),
            ),
            grainPaint,
          );
        }
      } else if (texturePath.contains('carpet') ||
          texturePath.contains('floor.png')) {
        texturePaint.color = baseColor; // dynamic color
        canvas.drawPath(path, texturePaint);

        final patternPaint = Paint()
          ..color =
              const Color(0xFFB8860B).withOpacity(0.3) // carpet dots color
          ..strokeWidth = 1;

        final patternPath = Path()
          ..addOval(
            Rect.fromCenter(
              center: Offset(centerX + dx, centerY + dy + tileHeight / 2),
              width: tileWidth / 3,
              height: tileHeight / 3,
            ),
          );
        canvas.drawPath(patternPath, patternPaint);
      } else if (texturePath.contains('marble')) {
        texturePaint.color = baseColor; // dynamic marble base
        canvas.drawPath(path, texturePaint);

        final veinPaint = Paint()
          ..color = const Color(0xFFD3D3D3).withOpacity(0.6)
          ..strokeWidth = 1.5;

        canvas.drawLine(
          Offset(centerX + dx - tileWidth / 3, centerY + dy + tileHeight / 4),
          Offset(
            centerX + dx + tileWidth / 3,
            centerY + dy + 3 * tileHeight / 4,
          ),
          veinPaint,
        );
      }
    }

    canvas.restore();

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white,
    );
  }

  void _drawWalls(
    Canvas canvas,
    double centerX,
    double centerY,
    int rows,
    int cols,
  ) {
    const wallExtension = 1;
    final rightExtension = (this.secondFloorCols > 0) ? this.tileWidth * 0 : 0;

    final bottomLeft = Offset(
      centerX + (-rows * this.tileWidth / 2),
      centerY + (rows * this.tileHeight / 2),
    );

    final bottomRight = Offset(
      centerX + (cols * this.tileWidth / 2) + rightExtension + wallExtension,
      centerY + (cols * this.tileHeight / 2),
    );

    final topLeft = bottomLeft.translate(0, -wallHeight);
    final topRight = bottomRight.translate(0, -wallHeight);
    final topCenter = Offset(centerX, centerY - wallHeight);

    // LEFT WALL
    final leftWall = Path()
      ..moveTo(centerX, centerY)
      ..lineTo(bottomLeft.dx, bottomLeft.dy)
      ..lineTo(topLeft.dx, topLeft.dy)
      ..lineTo(topCenter.dx, topCenter.dy)
      ..close();
    canvas.drawPath(
      leftWall,
      Paint()
        ..color = const Color(0xFFFFF7EA)
        ..style = PaintingStyle.fill,
    );
    //    if (secondFloorRows > 0 && secondFloorCols > 0) {
    //   _drawSecondFloor(canvas, centerX, centerY);
    //  //(canvas, paintCenterX, paintCenterY);
    // }

    // RIGHT WALL
    final rightWall = Path()
      ..moveTo(centerX, centerY)
      ..lineTo(bottomRight.dx, bottomRight.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(topCenter.dx, topCenter.dy)
      ..close();
    canvas.drawPath(
      rightWall,
      Paint()
        ..color = const ui.Color(0xFFFFF7EA)
        ..style = PaintingStyle.fill,
    );
    if (secondFloorRows > 0 && secondFloorCols > 0) {
      // _drawSecondFloor(canvas, centerX, centerY);
      //(canvas, paintCenterX, paintCenterY);
    }

    // ONLY DRAW WALL GRIDS IF NO SECOND FLOOR IMAGE OR IF SHOWING DEBUG GRIDS
    if (currentSecondFloorImagePath == null || showGridLines) {
      _drawWallGrid(
        canvas,
        centerX,
        centerY,
        rows,
        cols,
        rightExtension + wallExtension.toDouble(),
      );
    }

    // DRAW WALL BORDERS
    _drawWallBorders(
      canvas,
      centerX,
      centerY,
      rows,
      cols,
      rightExtension + wallExtension.toDouble(),
    );
  }

  // NEW METHOD: Draw wall borders
  void _drawWallBorders(
    Canvas canvas,
    double centerX,
    double centerY,
    int rows,
    int cols,
    double rightExtension,
  ) {
    final borderPaint = Paint()
      ..color = const Color(0xFFa5896d) // Brown border color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;

    final bottomLeft = Offset(
      centerX + (-rows * this.tileWidth / 2),
      centerY + (rows * this.tileHeight / 2),
    );

    final bottomRight = Offset(
      centerX + (cols * this.tileWidth / 2) + rightExtension,
      centerY + (cols * this.tileHeight / 2),
    );

    final topLeft = bottomLeft.translate(0, -wallHeight);
    final topRight = bottomRight.translate(0, -wallHeight);
    final topCenter = Offset(centerX, centerY - wallHeight);

    // LEFT WALL BORDER
    final leftWallBorder = Path()
      ..moveTo(centerX, centerY)
      ..lineTo(bottomLeft.dx, bottomLeft.dy)
      ..lineTo(topLeft.dx, topLeft.dy)
      ..lineTo(topCenter.dx, topCenter.dy)
      ..close();

    canvas.drawPath(leftWallBorder, borderPaint);

    // RIGHT WALL BORDER
    final rightWallBorder = Path()
      ..moveTo(centerX, centerY)
      ..lineTo(bottomRight.dx, bottomRight.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(topCenter.dx, topCenter.dy)
      ..close();

    canvas.drawPath(rightWallBorder, borderPaint);

    // FLOOR BORDER (connecting the bottom edges)
    final floorBorderPath = Path()
      ..moveTo(bottomLeft.dx, bottomLeft.dy)
      ..lineTo(centerX, centerY)
      ..lineTo(bottomRight.dx, bottomRight.dy);

    canvas.drawPath(floorBorderPath, borderPaint);

    // TOP WALL EDGE BORDER (connecting the top edges)
    final topBorderPath = Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(topCenter.dx, topCenter.dy)
      ..lineTo(topRight.dx, topRight.dy);

    canvas.drawPath(topBorderPath, borderPaint);

    // CORNER VERTICAL LINES
    canvas.drawLine(bottomLeft, topLeft, borderPaint);
    canvas.drawLine(bottomRight, topRight, borderPaint);
  }

  void _drawWallGrid(
    Canvas canvas,
    double centerX,
    double centerY,
    int rows,
    int cols,
    double rightExtension,
  ) {
    final gridPaint = Paint()
      ..color = Colors.red.withOpacity(0.6)
      ..strokeWidth = 1.0;

    // Calculate wall dimensions
    final bottomLeft = Offset(
      centerX + (-rows * this.tileWidth / 2),
      centerY + (rows * this.tileHeight / 2),
    );

    final bottomRight = Offset(
      centerX + (cols * this.tileWidth / 2) + rightExtension,
      centerY + (cols * this.tileHeight / 2),
    );

    final topLeft = bottomLeft.translate(0, -wallHeight);
    final topRight = bottomRight.translate(0, -wallHeight);
    final topCenter = Offset(centerX, centerY - wallHeight);

    // Grid settings
    final gridSpacing = this.tileWidth * 0.5; // Adjust grid density
    final verticalSpacing = wallHeight / 6; // 6 rows of grid

    // LEFT WALL GRID
    // Calculate left wall grid points in isometric perspective
    final leftWallWidth = _calculateDistance(topCenter, topLeft);
    final leftGridSteps = (leftWallWidth / gridSpacing).floor();

    for (int i = 0; i <= leftGridSteps; i++) {
      final t = i / leftGridSteps.clamp(1, leftGridSteps);

      // Vertical grid lines on left wall
      final topPoint = Offset(
        topCenter.dx + (topLeft.dx - topCenter.dx) * t,
        topCenter.dy + (topLeft.dy - topCenter.dy) * t,
      );
      final bottomPoint = Offset(
        centerX + (bottomLeft.dx - centerX) * t,
        centerY + (bottomLeft.dy - centerY) * t,
      );

      canvas.drawLine(topPoint, bottomPoint, gridPaint);
    }

    // Horizontal grid lines on left wall
    for (int i = 0; i <= 6; i++) {
      final t = i / 6.0;

      final leftPoint = Offset(
        topLeft.dx + (bottomLeft.dx - topLeft.dx) * t,
        topLeft.dy + (bottomLeft.dy - topLeft.dy) * t,
      );
      final centerPoint = Offset(
        topCenter.dx + (centerX - topCenter.dx) * t,
        topCenter.dy + (centerY - topCenter.dy) * t,
      );

      canvas.drawLine(leftPoint, centerPoint, gridPaint);
    }

    // RIGHT WALL GRID
    // Calculate right wall grid points in isometric perspective
    final rightWallWidth = _calculateDistance(topCenter, topRight);
    final rightGridSteps = (rightWallWidth / gridSpacing).floor();

    for (int i = 0; i <= rightGridSteps; i++) {
      final t = i / rightGridSteps.clamp(1, rightGridSteps);

      // Vertical grid lines on right wall
      final topPoint = Offset(
        topCenter.dx + (topRight.dx - topCenter.dx) * t,
        topCenter.dy + (topRight.dy - topCenter.dy) * t,
      );
      final bottomPoint = Offset(
        centerX + (bottomRight.dx - centerX) * t,
        centerY + (bottomRight.dy - centerY) * t,
      );

      canvas.drawLine(topPoint, bottomPoint, gridPaint);
    }

    // Horizontal grid lines on right wall
    for (int i = 0; i <= 6; i++) {
      final t = i / 6.0;

      final rightPoint = Offset(
        topRight.dx + (bottomRight.dx - topRight.dx) * t,
        topRight.dy + (bottomRight.dy - topRight.dy) * t,
      );
      final centerPoint = Offset(
        topCenter.dx + (centerX - topCenter.dx) * t,
        topCenter.dy + (centerY - topCenter.dy) * t,
      );

      canvas.drawLine(rightPoint, centerPoint, gridPaint);
    }
  }

  double _calculateDistance(Offset point1, Offset point2) {
    return sqrt(pow(point2.dx - point1.dx, 2) + pow(point2.dy - point1.dy, 2));
  }

  // Helper method to get second floor snap position
  Offset? getSecondFloorSnapPosition(Offset tapPosition) {
    if (secondFloorRows == 0 || secondFloorCols == 0) return null;

    final secondFloorCenterY = centerY - (wallHeight * 0.5);

    // Find closest grid position on second floor
    for (int row = 0; row < secondFloorRows; row++) {
      for (int col = 0; col < secondFloorCols; col++) {
        final dx = (col - row) * tileWidth / 2;
        final dy = (col + row) * tileHeight / 2;

        final tileCenter = Offset(
          centerX + dx,
          secondFloorCenterY + dy + tileHeight / 2,
        );

        // Check if tap is within tile bounds
        final distance = (tapPosition - tileCenter).distance;
        if (distance < tileWidth / 2) {
          return tileCenter;
        }
      }
    }

    return null;
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
