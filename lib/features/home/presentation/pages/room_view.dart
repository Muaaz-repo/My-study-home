// // import 'dart:math';
// // import 'dart:ui' as ui;
// // import 'dart:typed_data';
// // import 'package:cloud_firestore/cloud_firestore.dart';
// // import 'package:flutter/material.dart';
// // import 'package:flutter/services.dart';
// // import 'package:lottie/lottie.dart';
// // import 'dart:math' as math;
//
// // class RoomView extends StatelessWidget {
// //   final String roomId;
//
// //   const RoomView({super.key, required this.roomId});
//
// //   // FIXED: Use exact same tile dimensions as main screen
// //   static const double TILE_WIDTH = 60.0;  // Same as main screen
// //   static const double TILE_HEIGHT = 30.0; // Same as main screen
//
// //   // Preload images for saved room
// //   Future<Map<String, ui.Image>> _preloadImagesForSavedRoom(
// //       Map<String, dynamic> roomData) async {
// //     Map<String, ui.Image> imageCache = {};
//
// //     // List of all images to preload
// //     List<String> imagesToLoad = [
// //       roomData['mainFloorTexture'] ?? 'lib/assets/floor_wood.png',
// //       roomData['secondFloorTexture'] ?? 'lib/assets/floor_carpet.png',
// //       'lib/assets/brown_floor.png', // Default stairs image
// //     ];
//
// //     // Add second floor image if exists
// //     if (roomData['currentSecondFloorImagePath'] != null) {
// //       imagesToLoad.add(roomData['currentSecondFloorImagePath']);
// //     }
//
// //     // Load furniture images from the saved data
// //     final List furnitureData = roomData['furniture'] ?? [];
// //     for (final item in furnitureData) {
// //       final imagePath = item['imagePath'];
// //       if (imagePath != null && !imagesToLoad.contains(imagePath)) {
// //         imagesToLoad.add(imagePath);
// //       }
// //     }
//
// //     // Load all images
// //     for (final imagePath in imagesToLoad) {
// //       try {
// //         final ByteData data = await rootBundle.load(imagePath);
// //         final Uint8List bytes = data.buffer.asUint8List();
// //         final ui.Codec codec = await ui.instantiateImageCodec(bytes);
// //         final ui.FrameInfo frameInfo = await codec.getNextFrame();
// //         imageCache[imagePath] = frameInfo.image;
// //       } catch (e) {
// //         debugPrint('Failed to load image $imagePath: $e');
// //       }
// //     }
//
// //     return imageCache;
// //   }
//
// //   // FIXED: Use exact same coordinate conversion as main screen
// //   Point<int> screenToGrid(Offset position, bool isSecondFloor, double centerX, double centerY, int gridCols) {
// //     double adjustedCenterX = centerX;
// //     double adjustedCenterY = centerY;
//
// //     if (isSecondFloor) {
// //       adjustedCenterX = centerX + (gridCols * TILE_WIDTH / 4);
// //       adjustedCenterY = centerY - 200;
// //     }
//
// //     final relativeX = position.dx - adjustedCenterX;
// //     final relativeY = position.dy - adjustedCenterY;
//
// //     final col = ((relativeX / (TILE_WIDTH / 2)) + (relativeY / (TILE_HEIGHT / 2))) / 2;
// //     final row = ((relativeY / (TILE_HEIGHT / 2)) - (relativeX / (TILE_WIDTH / 2))) / 2;
//
// //     return Point(row.round(), col.round());
// //   }
//
// //   // FIXED: Use exact same coordinate conversion as main screen
// //   Offset gridToScreen(int row, int col, bool isSecondFloor, double centerX, double centerY, int gridCols) {
// //     double adjustedCenterX = centerX;
// //     double adjustedCenterY = centerY;
//
// //     if (isSecondFloor) {
// //       adjustedCenterX = centerX + (gridCols * TILE_WIDTH / 4);
// //       adjustedCenterY = centerY - 200;
// //     }
//
// //     final dx = (col - row) * (TILE_WIDTH / 2);
// //     final dy = (col + row) * (TILE_HEIGHT / 2);
//
// //     return Offset(
// //       adjustedCenterX + dx,
// //       adjustedCenterY + dy + (TILE_HEIGHT / 2),
// //     );
// //   }
//
// //   @override
// //   Widget build(BuildContext context) {
// //     return FutureBuilder<DocumentSnapshot>(
// //       future: FirebaseFirestore.instance.collection('rooms').doc(roomId).get(),
// //       builder: (context, snapshot) {
// //         if (!snapshot.hasData) {
// //           return const Scaffold(
// //             body: Center(child: CircularProgressIndicator()),
// //           );
// //         }
//
// //         final data = snapshot.data!.data() as Map<String, dynamic>;
//
// //         final int gridRows = data['gridRows'] ?? 5;
// //         final int gridCols = data['gridCols'] ?? 5;
// //         final int secondFloorRows = data['secondFloorRows'] ?? 0;
// //         final int secondFloorCols = data['secondFloorCols'] ?? 0;
//
// //         final List furnitureData = data['furniture'] ?? [];
//
// //         return Scaffold(
// //           appBar: AppBar(
// //             title: const Text("Room Preview"),
// //             backgroundColor: Colors.blue.shade50,
// //           ),
// //           body: LayoutBuilder(
// //             builder: (context, constraints) {
// //               // FIXED: Use exact same center calculation as main screen
// //               final double screenWidth = constraints.maxWidth;
// //               final double availableRoomHeight = constraints.maxHeight - 120; // Same calculation as main screen
// //               final double centerX = screenWidth / 2;
// //               final double centerY = availableRoomHeight / 2.2; // Same ratio as main screen
//
// //               return Column(
// //                 children: [
// //                   Expanded(
// //                     child: FutureBuilder<Map<String, ui.Image>>(
// //                       future: _preloadImagesForSavedRoom(data),
// //                       builder: (context, imageSnapshot) {
// //                         if (!imageSnapshot.hasData) {
// //                           return const Center(
// //                             child: Column(
// //                               mainAxisAlignment: MainAxisAlignment.center,
// //                               children: [
// //                                 CircularProgressIndicator(),
// //                                 SizedBox(height: 16),
// //                                 Text('Loading room images...'),
// //                               ],
// //                             ),
// //                           );
// //                         }
//
// //                         final floorImageCache = imageSnapshot.data!;
//
// //                         return InteractiveViewer(
// //                           boundaryMargin: const EdgeInsets.all(100),
// //                           minScale: 0.5,
// //                           maxScale: 2.5,
// //                           child: Container(
// //                             width: screenWidth,
// //                             height: availableRoomHeight,
// //                             child: Stack(
// //                               children: [
// //                                 // FIXED: Use exact same CustomPaint parameters as main screen
// //                                 CustomPaint(
// //                                   painter: FixedIsometricRoomPainter(
// //                                     rows: gridRows,
// //                                     cols: gridCols,
// //                                     secondFloorCols: secondFloorCols,
// //                                     secondFloorRows: secondFloorRows,
// //                                     mainFloorTexture: data['mainFloorTexture'] ?? 'lib/assets/floor_wood.png',
// //                                     secondFloorTexture: data['secondFloorTexture'] ?? 'lib/assets/floor_carpet.png',
// //                                     floorImageCache: floorImageCache,
// //                                     stairsImage: floorImageCache['lib/assets/brown_floor.png'],
// //                                     currentSecondFloorImagePath: data['currentSecondFloorImagePath'],
// //                                     centerX: centerX,
// //                                     centerY: centerY,
// //                                     showGridLines: false, // Don't show grid in preview
// //                                   ),
// //                                   size: Size(screenWidth, availableRoomHeight),
// //                                 ),
//
// //                                 // FIXED: Render furniture using saved screen coordinates converted to grid coordinates
// //                                 ...furnitureData.map<Widget>((item) {
// //                                   // Get furniture properties from saved data
// //                                   final imagePath = item['imagePath'] ?? '';
// //                                   final isFlipped = item['isFlipped'] ?? false;
// //                                   final isAnimated = item['isAnimated'] ?? false;
// //                                   final isOnSecondFloor = item['isOnSecondFloor'] ?? false;
//
// //                                   // Get the default dimensions based on furniture type
// //                                   int widthInTiles = 1;
// //                                   int heightInTiles = 1;
//
// //                                   // You can add more specific sizing here based on imagePath
// //                                   if (imagePath.contains('bed')) {
// //                                     widthInTiles = 2;
// //                                     heightInTiles = 1;
// //                                   } else if (imagePath.contains('table')) {
// //                                     widthInTiles = 2;
// //                                     heightInTiles = 2;
// //                                   }
// //                                   // Add more furniture size mappings as needed
//
// //                                   // FIXED: Use saved screen coordinates if grid coordinates don't exist
// //                                   Offset correctPosition;
//
// //                                   if (item['gridRows'] != null && item['gridCols'] != null) {
// //                                     // Use grid coordinates if available
// //                                     final gridRow = item['gridRows'];
// //                                     final gridCol = item['gridCols'];
// //                                     correctPosition = gridToScreen(
// //                                       gridRow,
// //                                       gridCol,
// //                                       isOnSecondFloor,
// //                                       centerX,
// //                                       centerY,
// //                                       gridCols
// //                                     );
// //                                   } else if (item['position'] != null) {
// //                                     // FIXED: Use saved screen coordinates directly
// //                                     final savedPosition = item['position'];
// //                                     correctPosition = Offset(
// //                                       savedPosition['dx']?.toDouble() ?? 0.0,
// //                                       savedPosition['dy']?.toDouble() ?? 0.0,
// //                                     );
//
// //                                     print('🔧 PREVIEW: Using saved screen coordinates');
// //                                     print('🔧 Saved Position: (${correctPosition.dx}, ${correctPosition.dy})');
// //                                   } else {
// //                                     // Fallback to center
// //                                     correctPosition = Offset(centerX, centerY);
// //                                   }
//
// //                                   // FIXED: Use exact same sizing as main screen
// //                                   final furnitureWidth = widthInTiles * TILE_WIDTH;
// //                                   final furnitureHeight = heightInTiles * TILE_HEIGHT;
//
// //                                   print('🔧 PREVIEW: Furniture ${imagePath.split('/').last}');
// //                                   print('🔧 Floor: ${isOnSecondFloor ? "2nd" : "Main"}');
// //                                   print('🔧 Screen Position: (${correctPosition.dx.toInt()}, ${correctPosition.dy.toInt()})');
//
// //                                   return Positioned(
// //                                     // FIXED: Center furniture exactly like main screen
// //                                     left: correctPosition.dx - (furnitureWidth / 2),
// //                                     top: correctPosition.dy - (furnitureHeight / 2),
// //                                     child: Transform(
// //                                       alignment: Alignment.center,
// //                                       transform: Matrix4.rotationY(isFlipped ? math.pi : 0),
// //                                       child: Container(
// //                                         width: furnitureWidth,
// //                                         height: furnitureHeight,
// //                                         decoration: BoxDecoration(
// //                                           // Light border to show furniture bounds in preview
// //                                           border: Border.all(
// //                                             color: Colors.blue.withOpacity(0.3),
// //                                             width: 1,
// //                                           ),
// //                                           borderRadius: BorderRadius.circular(4),
// //                                         ),
// //                                         child: Center(
// //                                           child: isAnimated
// //                                               ? SizedBox(
// //                                                   width: furnitureWidth * 0.9,
// //                                                   height: furnitureHeight * 0.9,
// //                                                   child: Lottie.asset(
// //                                                     imagePath,
// //                                                     fit: BoxFit.contain,
// //                                                     repeat: false, // Don't repeat in preview
// //                                                     errorBuilder: (context, error, stackTrace) {
// //                                                       return Container(
// //                                                         color: Colors.grey.shade200,
// //                                                         child: const Icon(
// //                                                           Icons.error,
// //                                                           size: 30,
// //                                                           color: Colors.red,
// //                                                         ),
// //                                                       );
// //                                                     },
// //                                                   ),
// //                                                 )
// //                                               : Image.asset(
// //                                                   imagePath,
// //                                                   width: furnitureWidth * 0.9,
// //                                                   height: furnitureHeight * 0.9,
// //                                                   fit: BoxFit.contain,
// //                                                   errorBuilder: (context, error, stackTrace) {
// //                                                     return Container(
// //                                                       width: furnitureWidth * 0.9,
// //                                                       height: furnitureHeight * 0.9,
// //                                                       color: Colors.grey.shade200,
// //                                                       child: const Icon(
// //                                                         Icons.chair,
// //                                                         size: 30,
// //                                                         color: Colors.grey,
// //                                                       ),
// //                                                     );
// //                                                   },
// //                                                 ),
// //                                         ),
// //                                       ),
// //                                     ),
// //                                   );
// //                                 }).toList(),
// //                               ],
// //                             ),
// //                           ),
// //                         );
// //                       },
// //                     ),
// //                   ),
//
// //                   // Room info panel
// //                   Container(
// //                     padding: const EdgeInsets.all(16),
// //                     decoration: BoxDecoration(
// //                       color: Colors.grey.shade50,
// //                       border: Border(top: BorderSide(color: Colors.grey.shade300)),
// //                     ),
// //                     child: Column(
// //                       mainAxisSize: MainAxisSize.min,
// //                       children: [
// //                         Row(
// //                           mainAxisAlignment: MainAxisAlignment.spaceEvenly,
// //                           children: [
// //                             _buildInfoCard(
// //                               'Main Floor',
// //                               '${gridRows}x${gridCols}',
// //                               Icons.home,
// //                               Colors.brown,
// //                             ),
// //                             if (secondFloorRows > 0 && secondFloorCols > 0)
// //                               _buildInfoCard(
// //                                 'Second Floor',
// //                                 '${secondFloorRows}x${secondFloorCols}',
// //                                 Icons.stairs,
// //                                 Colors.orange,
// //                               ),
// //                             _buildInfoCard(
// //                               'Furniture',
// //                               '${furnitureData.length}',
// //                               Icons.chair,
// //                               Colors.green,
// //                             ),
// //                           ],
// //                         ),
//
// //                         const SizedBox(height: 8),
//
// //                         if (data['savedAt'] != null)
// //                           Text(
// //                             'Saved: ${_formatTimestamp(data['savedAt'])}',
// //                             style: TextStyle(
// //                               fontSize: 12,
// //                               color: Colors.grey.shade600,
// //                             ),
// //                           ),
// //                       ],
// //                     ),
// //                   ),
// //                 ],
// //               );
// //             },
// //           ),
// //         );
// //       },
// //     );
// //   }
//
// //   Widget _buildInfoCard(String title, String value, IconData icon, Color color) {
// //     return Container(
// //       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
// //       decoration: BoxDecoration(
// //         color: color.withOpacity(0.1),
// //         borderRadius: BorderRadius.circular(8),
// //         border: Border.all(color: color.withOpacity(0.3)),
// //       ),
// //       child: Column(
// //         mainAxisSize: MainAxisSize.min,
// //         children: [
// //           Icon(icon, color: color, size: 20),
// //           const SizedBox(height: 4),
// //           Text(
// //             title,
// //             style: TextStyle(
// //               fontSize: 12,
// //               fontWeight: FontWeight.w500,
// //               color: color,
// //             ),
// //           ),
// //           Text(
// //             value,
// //             style: TextStyle(
// //               fontSize: 14,
// //               fontWeight: FontWeight.bold,
// //               color: color,
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
//
// //   String _formatTimestamp(Timestamp timestamp) {
// //     final date = timestamp.toDate();
// //     return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
// //   }
// // }
//
// // // FIXED: Updated IsometricRoomPainter with exact same parameters as main screen
// // class FixedIsometricRoomPainter extends CustomPainter {
// //   final int rows;
// //   final int cols;
// //   final int secondFloorRows;
// //   final int secondFloorCols;
// //   final Map<String, ui.Image>? floorImageCache;
// //   final ui.Image? stairsImage;
// //   final String? currentSecondFloorImagePath;
// //   final String? mainFloorTexture;
// //   final String? secondFloorTexture;
// //   final double centerX;
// //   final double centerY;
// //   final bool showGridLines;
//
// //   // FIXED: Use exact same constants as main screen
// //   static const double TILE_WIDTH = 60.0;
// //   static const double TILE_HEIGHT = 30.0;
// //   static const double WALL_HEIGHT = 200.0;
//
// //   FixedIsometricRoomPainter({
// //     required this.rows,
// //     required this.cols,
// //     this.secondFloorRows = 0,
// //     this.secondFloorCols = 0,
// //     this.floorImageCache,
// //     this.stairsImage,
// //     this.currentSecondFloorImagePath,
// //     this.mainFloorTexture,
// //     this.secondFloorTexture,
// //     required this.centerX,
// //     required this.centerY,
// //     this.showGridLines = false,
// //   });
//
// //   @override
// //   void paint(Canvas canvas, Size size) {
// //     // Draw main floor tiles with actual texture images
// //     for (int row = 0; row < rows; row++) {
// //       for (int col = 0; col < cols; col++) {
// //         _drawTileWithTexture(
// //           canvas,
// //           centerX,
// //           centerY,
// //           row,
// //           col,
// //           Colors.brown,
// //           mainFloorTexture ?? 'lib/assets/floor_wood.png',
// //           size,
// //         );
// //       }
// //     }
//
// //     // Draw walls
// //     _drawWalls(canvas, centerX, centerY, rows, cols);
//
// //     // Draw stairs and second floor image
// //     if (secondFloorRows > 0 && secondFloorCols > 0 && stairsImage != null) {
// //       _drawStairsAndSecondFloorImage(canvas, centerX, centerY);
// //     }
// //   }
//
// //   void _drawStairsAndSecondFloorImage(Canvas canvas, double centerX, double centerY) {
// //     ui.Image? imageToUse = stairsImage;
//
// //     if (currentSecondFloorImagePath != null && floorImageCache != null) {
// //       imageToUse = floorImageCache![currentSecondFloorImagePath];
// //     }
//
// //     if (imageToUse == null) return;
//
// //     // FIXED: Use exact same positioning calculation as main screen
// //     final imageWidth = this.cols * TILE_WIDTH * 0.75;
// //     final imageHeight = WALL_HEIGHT * 1.11;
//
// //     final imageX = centerX - (this.cols * TILE_WIDTH / 4.2) + 3;
// //     final imageY = centerY - (WALL_HEIGHT * 0.68) + 35;
//
// //     final srcRect = Rect.fromLTWH(
// //       0,
// //       0,
// //       imageToUse.width.toDouble(),
// //       imageToUse.height.toDouble(),
// //     );
//
// //     final dstRect = Rect.fromLTWH(imageX, imageY, imageWidth, imageHeight);
//
// //     canvas.drawImageRect(
// //       imageToUse,
// //       srcRect,
// //       dstRect,
// //       Paint()..filterQuality = FilterQuality.high,
// //     );
// //   }
//
// //   void _drawTileWithTexture(
// //     Canvas canvas,
// //     double centerX,
// //     double centerY,
// //     int row,
// //     int col,
// //     Color borderColor,
// //     String texturePath,
// //     Size canvasSize,
// //   ) {
// //     final dx = (col - row) * TILE_WIDTH / 2;
// //     final dy = (col + row) * TILE_HEIGHT / 2;
//
// //     final path = Path()
// //       ..moveTo(centerX + dx, centerY + dy)
// //       ..lineTo(centerX + dx + TILE_WIDTH / 2, centerY + dy + TILE_HEIGHT / 2)
// //       ..lineTo(centerX + dx, centerY + dy + TILE_HEIGHT)
// //       ..lineTo(centerX + dx - TILE_WIDTH / 2, centerY + dy + TILE_HEIGHT / 2)
// //       ..close();
//
// //     // Create a clipping region for the tile
// //     canvas.save();
// //     canvas.clipPath(path);
//
// //     // Try to draw actual texture image if available
// //     if (floorImageCache != null) {
// //       final image = floorImageCache![texturePath];
// //       if (image != null) {
// //         final srcRect = Rect.fromLTWH(
// //           0,
// //           0,
// //           image.width.toDouble(),
// //           image.height.toDouble(),
// //         );
// //         final dstRect = Rect.fromCenter(
// //           center: Offset(centerX + dx, centerY + dy + TILE_HEIGHT / 2),
// //           width: TILE_WIDTH,
// //           height: TILE_HEIGHT,
// //         );
//
// //         canvas.drawImageRect(image, srcRect, dstRect, Paint());
// //       } else {
// //         // Fallback to solid color
// //         canvas.drawPath(path, Paint()..color = borderColor.withOpacity(0.3));
// //       }
// //     } else {
// //       // Fallback to solid color
// //       canvas.drawPath(path, Paint()..color = borderColor.withOpacity(0.3));
// //     }
//
// //     canvas.restore();
//
// //     // Draw tile border
// //     canvas.drawPath(
// //       path,
// //       Paint()
// //         ..style = PaintingStyle.stroke
// //         ..strokeWidth = 1.2
// //         ..color = borderColor.withOpacity(0.7),
// //     );
// //   }
//
// //   void _drawWalls(Canvas canvas, double centerX, double centerY, int rows, int cols) {
// //     // FIXED: Use exact same wall calculation as main screen
// //     const wallExtension = 1;
// //     final rightExtension = (secondFloorCols > 0) ? TILE_WIDTH * 0 : 0;
//
// //     final bottomLeft = Offset(
// //       centerX + (-rows * TILE_WIDTH / 2),
// //       centerY + (rows * TILE_HEIGHT / 2),
// //     );
//
// //     final bottomRight = Offset(
// //       centerX + (cols * TILE_WIDTH / 2) + rightExtension + wallExtension,
// //       centerY + (cols * TILE_HEIGHT / 2),
// //     );
//
// //     final topLeft = bottomLeft.translate(0, -WALL_HEIGHT);
// //     final topRight = bottomRight.translate(0, -WALL_HEIGHT);
// //     final topCenter = Offset(centerX, centerY - WALL_HEIGHT);
//
// //     // Left wall path
// //     final leftWall = Path()
// //       ..moveTo(centerX, centerY)
// //       ..lineTo(bottomLeft.dx, bottomLeft.dy)
// //       ..lineTo(topLeft.dx, topLeft.dy)
// //       ..lineTo(topCenter.dx, topCenter.dy)
// //       ..close();
//
// //     canvas.drawPath(
// //       leftWall,
// //       Paint()
// //         ..color = const Color(0xFFFFF5DC)
// //         ..style = PaintingStyle.fill,
// //     );
//
// //     // Right wall path
// //     final rightWall = Path()
// //       ..moveTo(centerX, centerY)
// //       ..lineTo(bottomRight.dx, bottomRight.dy)
// //       ..lineTo(topRight.dx, topRight.dy)
// //       ..lineTo(topCenter.dx, topCenter.dy)
// //       ..close();
//
// //     canvas.drawPath(
// //       rightWall,
// //       Paint()
// //         ..color = const Color.fromARGB(255, 249, 219, 189)
// //         ..style = PaintingStyle.fill,
// //     );
// //   }
//
// //   @override
// //   bool shouldRepaint(CustomPainter oldDelegate) => true;
// // }
//
// import 'dart:math';
// import 'dart:ui' as ui;
// import 'dart:typed_data';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:lottie/lottie.dart';
// import 'dart:math' as math;
// import 'package:my_study_home/features/home/presentation/pages/isometric_room.dart';
//
// class RoomView extends StatelessWidget {
//   final String roomId;
//
//   const RoomView({super.key, required this.roomId});
//   static const double TILE_WIDTH = 70.0;
//   static const double TILE_HEIGHT = 35.0;
//
//   Future<Map<String, ui.Image>> _preloadImagesForSavedRoom(
//       Map<String, dynamic> roomData) async {
//     Map<String, ui.Image> imageCache = {};
//     List<String> imagesToLoad = [
//       roomData['mainFloorTexture'] ?? 'lib/assets/floor_wood.png',
//       roomData['secondFloorTexture'] ?? 'lib/assets/floor_carpet.png',
//       'lib/assets/my_stairs.png',
//     ];
//     if (roomData['currentSecondFloorImagePath'] != null) {
//       imagesToLoad.add(roomData['currentSecondFloorImagePath']);
//     }
//     final List furnitureData = roomData['furniture'] ?? [];
//     for (final item in furnitureData) {
//       final imagePath = item['imagePath'];
//       if (imagePath != null && !imagesToLoad.contains(imagePath)) {
//         imagesToLoad.add(imagePath);
//       }
//     }
//     for (final imagePath in imagesToLoad) {
//       try {
//         final ByteData data = await rootBundle.load(imagePath);
//         final Uint8List bytes = data.buffer.asUint8List();
//         final ui.Codec codec = await ui.instantiateImageCodec(bytes);
//         final ui.FrameInfo frameInfo = await codec.getNextFrame();
//         imageCache[imagePath] = frameInfo.image;
//       } catch (e) {
//         debugPrint('Failed to load image $imagePath: $e');
//       }
//     }
//     return imageCache;
//   }
//
//
//
//   Point<int> _screenToGrid(
//       Offset pos,
//       bool isSecondFloor,
//       double centerX,
//       double centerY,
//       int gridCols,
//       ) {
//     double cx = centerX + (isSecondFloor ? (gridCols * TILE_WIDTH / 4) : 0.0);
//     double cy = centerY + (isSecondFloor ? -200.0 : 0.0);
//
//     final double localX = pos.dx - cx;
//     final double localY = pos.dy - cy;
//
//     final double A = localX / (TILE_WIDTH / 2.0);
//     final double B = localY / (TILE_HEIGHT / 2.0);
//
//     final double colF = (A + B) / 2.0;
//     final double rowF = (B - A) / 2.0;
//     return Point<int>(rowF.round(), colF.round());
//   }
//
//   Offset gridToScreen(int row, int col, bool isSecondFloor, double centerX,
//       double centerY, int gridCols) {
//     double adjustedCenterX = centerX;
//     double adjustedCenterY = centerY;
//
//     if (isSecondFloor) {
//       adjustedCenterX = centerX + (gridCols * TILE_WIDTH / 4);
//       adjustedCenterY = centerY - 200;
//     }
//
//     final dx = (col - row) * (TILE_WIDTH / 2);
//     final dy = (col + row) * (TILE_HEIGHT / 2);
//
//     return Offset(
//       adjustedCenterX + dx,
//       adjustedCenterY + dy + (TILE_HEIGHT / 2),
//     );
//   }
//
//
//
//
//
//
//
//
//
//
//
//
//
//
//   // Point<int> _screenToGrid(
//   //   Offset pos,
//   //   bool isSecondFloor,
//   //   double centerX,
//   //   double centerY,
//   //   int gridCols,
//   // ) {
//   //   double cx = centerX + (isSecondFloor ? (gridCols * TILE_WIDTH / 4) : 0.0);
//   //   double cy = centerY + (isSecondFloor ? -200.0 : 0.0);
//   //
//   //   final double localX = pos.dx - cx;
//   //   final double localY = pos.dy - cy;
//   //
//   //   final double A = localX / (TILE_WIDTH / 2.0);
//   //   final double B = localY / (TILE_HEIGHT / 2.0);
//   //
//   //   final double colF = (A + B) / 2.0;
//   //   final double rowF = (B - A) / 2.0;
//   //   return Point<int>(rowF.round(), colF.round());
//   // }
//   //
//   // // EXACT same coordinate conversion as main screen
//   // Offset gridToScreen(int row, int col, bool isSecondFloor, double centerX,
//   //     double centerY, int gridCols) {
//   //   double adjustedCenterX = centerX;
//   //   double adjustedCenterY = centerY;
//   //
//   //   if (isSecondFloor) {
//   //     adjustedCenterX = centerX + (gridCols * TILE_WIDTH / 4);
//   //     adjustedCenterY = centerY - 200;
//   //   }
//   //
//   //   final dx = (col - row) * (TILE_WIDTH / 2);
//   //   final dy = (col + row) * (TILE_HEIGHT / 2);
//   //
//   //   return Offset(
//   //     adjustedCenterX + dx,
//   //     adjustedCenterY + dy + (TILE_HEIGHT / 2),
//   //   );
//   // }
//
//   @override
//   Widget build(BuildContext context) {
//     return FutureBuilder<DocumentSnapshot>(
//       future: FirebaseFirestore.instance.collection('rooms').doc(roomId).get(),
//       builder: (context, snapshot) {
//         if (!snapshot.hasData) {
//           return const Scaffold(
//             body: Center(child: CircularProgressIndicator()),
//           );
//         }
//
//         final data = snapshot.data!.data() as Map<String, dynamic>;
//         final int gridRows = data['gridRows'] ?? 5;
//         final int gridCols = data['gridCols'] ?? 5;
//         final int secondFloorRows = data['secondFloorRows'] ?? 0;
//         final int secondFloorCols = data['secondFloorCols'] ?? 0;
//         final List furnitureData = data['furniture'] ?? [];
//         return Scaffold(
//           appBar: AppBar(
//             title: const Text("Room Preview"),
//             backgroundColor: Colors.blue.shade50,
//           ),
//           body: LayoutBuilder(
//             builder: (context, constraints) {
//               // EXACT same center calculation as main screen
//               final double screenWidth = constraints.maxWidth;
//               final double availableRoomHeight = constraints.maxHeight - 120;
//               final double centerX = screenWidth / 2;
//               final double centerY = availableRoomHeight / 2.2;
//
//               print(
//                   '🏠 PREVIEW: Screen size: ${screenWidth}x${availableRoomHeight}');
//               print('🏠 PREVIEW: Center: ($centerX, $centerY)');
//               print('🏠 PREVIEW: Grid: ${gridRows}x${gridCols}');
//               print(
//                   '🏠 PREVIEW: Second Floor: ${secondFloorRows}x${secondFloorCols}');
//
//               return Column(
//                 children: [
//                   Expanded(
//                     child: FutureBuilder<Map<String, ui.Image>>(
//                       future: _preloadImagesForSavedRoom(data),
//                       builder: (context, imageSnapshot) {
//                         if (!imageSnapshot.hasData) {
//                           return const Center(
//                             child: Column(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 CircularProgressIndicator(),
//                                 SizedBox(height: 16),
//                                 Text('Loading room images...'),
//                               ],
//                             ),
//                           );
//                         }
//
//                         final floorImageCache = imageSnapshot.data!;
//
//                         return InteractiveViewer(
//                           boundaryMargin: const EdgeInsets.all(100),
//                           minScale: 0.5,
//                           maxScale: 2.5,
//                           child: SizedBox(
//                             width: screenWidth,
//                             height: availableRoomHeight,
//                             child: Stack(
//                               children: [
//                                 // Room painter (reuse the editor's IsometricRoomPainter)
//                                 CustomPaint(
//                                   painter: IsometricRoomPainter(
//                                     rows: gridRows,
//                                     cols: gridCols,
//                                     secondFloorCols: secondFloorCols,
//                                     secondFloorRows: secondFloorRows,
//                                     mainFloorTexture:
//                                         data['mainFloorTexture'] ??
//                                             'lib/assets/floor_wood.png',
//                                     secondFloorTexture:
//                                         data['secondFloorTexture'] ??
//                                             'lib/assets/floor_carpet.png',
//                                     floorImageCache: floorImageCache,
//                                     stairsImage: floorImageCache[
//                                         'lib/assets/my_stairs.png'],
//                                     currentSecondFloorImagePath:
//                                         data['currentSecondFloorImagePath'],
//                                     centerX: centerX,
//                                     centerY: centerY,
//                                     showGridLines: false,
//                                     tileWidth: TILE_WIDTH,
//                                     tileHeight: TILE_HEIGHT,
//                                   ),
//                                   size: Size(screenWidth, availableRoomHeight),
//                                 ),
//
//                                 // FIXED: Multi-tile furniture positioning with EXACT placement
//                                 ...furnitureData
//                                     .asMap()
//                                     .entries
//                                     .map<Widget>((entry) {
//                                   final index = entry.key;
//                                   final item = entry.value;
//
//                                   final imagePath = item['imagePath'] ?? '';
//                                   final isFlipped = item['isFlipped'] ?? false;
//                                   final isAnimated =
//                                       item['isAnimated'] ?? false;
//                                   final isOnSecondFloor =
//                                       item['isOnSecondFloor'] ?? false;
//                                   final type = (item['type'] ?? '').toString();
//
//                                   // CRITICAL: Get furniture dimensions from saved data
//                                   int widthInTiles = item['widthInTiles'] ?? 1;
//                                   int heightInTiles =
//                                       item['heightInTiles'] ?? 1;
//
//                                   print(
//                                       '📦 Loading FURNITURE $index: ${imagePath.split('/').last}');
//                                   print(
//                                       '📦 Size: ${widthInTiles}x${heightInTiles} tiles');
//                                   print('📦 Type: $type');
//                                   print(
//                                       '📦 Floor: ${isOnSecondFloor ? "Second" : "Main"}');
//                                   Offset correctPosition;
//
//                                   if (item['position'] != null) {
//                                     final savedPosition = item['position'];
//                                     final savedX =
//                                         savedPosition['dx']?.toDouble() ??
//                                             centerX;
//                                     final savedY =
//                                         savedPosition['dy']?.toDouble() ??
//                                             centerY;
//                                     final savedCenterX =
//                                         item['savedCenterX']?.toDouble();
//                                     final savedCenterY =
//                                         item['savedCenterY']?.toDouble();
//                                     final savedTileWidth =
//                                         item['savedTileWidth']?.toDouble();
//                                     final savedTileHeight =
//                                         item['savedTileHeight']?.toDouble();
//
//                                     if (savedCenterX != null &&
//                                         savedCenterY != null &&
//                                         savedTileWidth != null &&
//                                         savedTileHeight != null) {
//                                       final scaleX = savedTileWidth /
//                                           savedTileWidth; // 1.0 if same
//                                       final scaleY = savedTileHeight /
//                                           savedTileHeight; // 1.0 if same
//                                       final deltaX =
//                                           (savedX - savedCenterX) * scaleX;
//                                       final deltaY =
//                                           (savedY - savedCenterY) * scaleY;
//                                       correctPosition = Offset(
//                                           centerX + deltaX, centerY + deltaY);
//                                       print(
//                                           '✅ EXACT: Saved (${savedX.toInt()}, ${savedY.toInt()}) -> Current (${correctPosition.dx.toInt()}, ${correctPosition.dy.toInt()})');
//                                       print(
//                                           '✅ SCALE: Tile ${savedTileWidth.toInt()}x${savedTileHeight.toInt()} -> ${TILE_WIDTH.toInt()}x${TILE_HEIGHT.toInt()}');
//                                     } else {
//                                       correctPosition = Offset(savedX, savedY);
//                                       print(
//                                           '⚠️ FALLBACK: Using saved position directly (${savedX.toInt()}, ${savedY.toInt()})');
//                                     }
//                                   } else {
//                                     correctPosition = Offset(centerX, centerY);
//                                     print(
//                                         '❌ NO POSITION: Using center (${centerX.toInt()}, ${centerY.toInt()})');
//                                   }
//
//                                   final double furnitureDisplayWidth =
//                                       widthInTiles * TILE_WIDTH;
//                                   final double furnitureDisplayHeight =
//                                       heightInTiles * TILE_HEIGHT;
//                                   return Positioned(
//                                     left: correctPosition.dx -
//                                         (furnitureDisplayWidth / 2),
//                                     top: correctPosition.dy -
//                                         (furnitureDisplayHeight / 2),
//                                     child: Transform(
//                                       alignment: Alignment.center,
//                                       transform: Matrix4.rotationY(
//                                           isFlipped ? math.pi : 0),
//                                       child: Container(
//                                         width: furnitureDisplayWidth,
//                                         height: furnitureDisplayHeight,
//                                         child: Center(
//                                           child: isAnimated
//                                               ? SizedBox(
//                                                   width: furnitureDisplayWidth *
//                                                       0.95,
//                                                   height:
//                                                       furnitureDisplayHeight *
//                                                           0.95,
//                                                   child: Lottie.asset(
//                                                     imagePath,
//                                                     fit: BoxFit.contain,
//                                                     repeat: false,
//                                                     errorBuilder: (context,
//                                                         error, stackTrace) {
//                                                       return Container(
//                                                         color: Colors
//                                                             .grey.shade200,
//                                                         child: const Icon(
//                                                           Icons.error,
//                                                           size: 30,
//                                                           color: Colors.red,
//                                                         ),
//                                                       );
//                                                     },
//                                                   ),
//                                                 )
//                                               : Image.asset(
//                                                   imagePath,
//                                                   width: furnitureDisplayWidth *
//                                                       0.95,
//                                                   height:
//                                                       furnitureDisplayHeight *
//                                                           0.95,
//                                                   fit: BoxFit.contain,
//                                                   errorBuilder: (context, error,
//                                                       stackTrace) {
//                                                     return Container(
//                                                       width:
//                                                           furnitureDisplayWidth *
//                                                               0.95,
//                                                       height:
//                                                           furnitureDisplayHeight *
//                                                               0.95,
//                                                       color:
//                                                           Colors.grey.shade200,
//                                                       child: Icon(
//                                                         Icons.chair,
//                                                         size: math.min(
//                                                                 furnitureDisplayWidth,
//                                                                 furnitureDisplayHeight) *
//                                                             0.5,
//                                                         color: Colors.grey,
//                                                       ),
//                                                     );
//                                                   },
//                                                 ),
//                                         ),
//                                       ),
//                                     ),
//                                   );
//                                 }).toList(),
//                               ],
//                             ),
//                           ),
//                         );
//                       },
//                     ),
//                   ),
//
//                   // Room info panel
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: Colors.grey.shade50,
//                       border:
//                           Border(top: BorderSide(color: Colors.grey.shade300)),
//                     ),
//                     child: Column(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                           children: [
//                             _buildInfoCard(
//                               'Main Floor',
//                               '${gridRows}x${gridCols}',
//                               Icons.home,
//                               Colors.brown,
//                             ),
//                             if (secondFloorRows > 0 && secondFloorCols > 0)
//                               _buildInfoCard(
//                                 'Second Floor',
//                                 '${secondFloorRows}x${secondFloorCols}',
//                                 Icons.stairs,
//                                 Colors.orange,
//                               ),
//                             _buildInfoCard(
//                               'Furniture',
//                               '${furnitureData.length}',
//                               Icons.chair,
//                               Colors.green,
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 8),
//                         if (data['savedAt'] != null)
//                           Text(
//                             'Saved: ${_formatTimestamp(data['savedAt'])}',
//                             style: TextStyle(
//                               fontSize: 12,
//                               color: Colors.grey.shade600,
//                             ),
//                           ),
//                       ],
//                     ),
//                   ),
//                 ],
//               );
//             },
//           ),
//         );
//       },
//     );
//   }
//
//   Widget _buildInfoCard(
//       String title, String value, IconData icon, Color color) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.1),
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: color.withOpacity(0.3)),
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(icon, color: color, size: 20),
//           const SizedBox(height: 4),
//           Text(
//             title,
//             style: TextStyle(
//               fontSize: 12,
//               fontWeight: FontWeight.w500,
//               color: color,
//             ),
//           ),
//           Text(
//             value,
//             style: TextStyle(
//               fontSize: 14,
//               fontWeight: FontWeight.bold,
//               color: color,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   String _formatTimestamp(Timestamp timestamp) {
//     final date = timestamp.toDate();
//     return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
//   }
// }
import 'dart:math';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'dart:math' as math;
import 'package:my_study_home/features/home/presentation/pages/isometric_room.dart';

class RoomView extends StatelessWidget {
  final String roomId;

  const RoomView({super.key, required this.roomId});

  static const double TILE_WIDTH = 70.0;
  static const double TILE_HEIGHT = 35.0;
  static const double SECOND_FLOOR_Y_OFFSET = -200.0;

  Future<Map<String, ui.Image>> _preloadImagesForSavedRoom(Map<String, dynamic> roomData) async {
    Map<String, ui.Image> imageCache = {};
    List<String> imagesToLoad = [
      roomData['mainFloorTexture'] ?? 'lib/assets/floor_wood.png',
      roomData['secondFloorTexture'] ?? 'lib/assets/floor_carpet.png',
      'lib/assets/my_stairs.png',
    ];
    if (roomData['currentSecondFloorImagePath'] != null) {
      imagesToLoad.add(roomData['currentSecondFloorImagePath']);
    }
    final List furnitureData = roomData['furniture'] ?? [];
    for (final item in furnitureData) {
      final imagePath = item['imagePath'];
      if (imagePath != null && !imagesToLoad.contains(imagePath)) {
        imagesToLoad.add(imagePath);
      }
    }
    for (final imagePath in imagesToLoad) {
      try {
        final ByteData data = await rootBundle.load(imagePath);
        final Uint8List bytes = data.buffer.asUint8List();
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);
        final ui.FrameInfo frameInfo = await codec.getNextFrame();
        imageCache[imagePath] = frameInfo.image;
      } catch (e) {
        debugPrint('Failed to load image $imagePath: $e');
      }
    }
    return imageCache;
  }

  Point<int> _screenToGrid(
      Offset pos,
      bool isSecondFloor,
      double centerX,
      double centerY,
      int gridCols,
      ) {
    double cx = centerX + (isSecondFloor ? (gridCols * TILE_WIDTH / 4) : 0.0);
    double cy = centerY + (isSecondFloor ? SECOND_FLOOR_Y_OFFSET : 0.0);

    final double localX = pos.dx - cx;
    final double localY = pos.dy - cy;

    final double A = localX / (TILE_WIDTH / 2.0);
    final double B = localY / (TILE_HEIGHT / 2.0);

    final double colF = (A + B) / 2.0;
    final double rowF = (B - A) / 2.0;
    return Point<int>(rowF.round(), colF.round());
  }

  Offset gridToScreen(int row, int col, bool isSecondFloor, double centerX,
      double centerY, int gridCols) {
    double adjustedCenterX = centerX;
    double adjustedCenterY = centerY;

    if (isSecondFloor) {
      adjustedCenterX = centerX + (gridCols * TILE_WIDTH / 4);
      adjustedCenterY = centerY + SECOND_FLOOR_Y_OFFSET;
    }

    final dx = (col - row) * (TILE_WIDTH / 2);
    final dy = (col + row) * (TILE_HEIGHT / 2);

    return Offset(
      adjustedCenterX + dx,
      adjustedCenterY + dy + (TILE_HEIGHT / 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('rooms').doc(roomId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final int gridRows = data['gridRows'] ?? 5;
        final int gridCols = data['gridCols'] ?? 5;
        final int secondFloorRows = data['secondFloorRows'] ?? 0;
        final int secondFloorCols = data['secondFloorCols'] ?? 0;
        final List furnitureData = data['furniture'] ?? [];

        return Scaffold(
          appBar: AppBar(
            title: const Text("Room Preview"),
            backgroundColor: Colors.blue.shade50,
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final double screenWidth = constraints.maxWidth;
              final double availableRoomHeight = constraints.maxHeight - 120;
              final double centerX = screenWidth / 2;
              final double centerY = availableRoomHeight / 2.2;

              return Column(
                children: [
                  Expanded(
                    child: FutureBuilder<Map<String, ui.Image>>(
                      future: _preloadImagesForSavedRoom(data),
                      builder: (context, imageSnapshot) {
                        if (!imageSnapshot.hasData) {
                          return const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text('Loading room images...'),
                              ],
                            ),
                          );
                        }
                        final floorImageCache = imageSnapshot.data!;

                        return InteractiveViewer(
                          boundaryMargin: const EdgeInsets.all(100),
                          minScale: 0.5,
                          maxScale: 2.5,
                          child: SizedBox(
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
                                    mainFloorTexture:
                                    data['mainFloorTexture'] ??
                                        'lib/assets/floor_wood.png',
                                    secondFloorTexture:
                                    data['secondFloorTexture'] ??
                                        'lib/assets/floor_carpet.png',
                                    floorImageCache: floorImageCache,
                                    stairsImage: floorImageCache['lib/assets/my_stairs.png'],
                                    currentSecondFloorImagePath:
                                    data['currentSecondFloorImagePath'],
                                    centerX: centerX,
                                    centerY: centerY,
                                    showGridLines: false,
                                    tileWidth: TILE_WIDTH,
                                    tileHeight: TILE_HEIGHT,
                                  ),
                                  size: Size(screenWidth, availableRoomHeight),
                                ),

                                // Updated furniture positioning handling
                                ...furnitureData.asMap().entries.map<Widget>((entry) {
                                  final int index = entry.key;
                                  final item = entry.value;

                                  final imagePath = item['imagePath'] ?? '';
                                  final bool isFlipped = item['isFlipped'] ?? false;
                                  final bool isAnimated = item['isAnimated'] ?? false;
                                  final bool isOnSecondFloor = item['isOnSecondFloor'] ?? false;
                                  int widthInTiles = item['widthInTiles'] ?? 1;
                                  int heightInTiles = item['heightInTiles'] ?? 1;

                                  Offset correctPosition;
                                  if (item['gridRows'] != null && item['gridCols'] != null) {
                                    final int gridRow = item['gridRows'];
                                    final int gridCol = item['gridCols'];
                                    correctPosition = gridToScreen(
                                      gridRow,
                                      gridCol,
                                      isOnSecondFloor,
                                      centerX,
                                      centerY,
                                      gridCols,
                                    );
                                  } else if (item['position'] != null) {
                                    final savedPosition = item['position'];
                                    correctPosition = Offset(
                                      savedPosition['dx']?.toDouble() ?? 0.0,
                                      savedPosition['dy']?.toDouble() ?? 0.0,
                                    );
                                  } else {
                                    correctPosition = Offset(centerX, centerY);
                                  }

                                  final double furnitureDisplayWidth = widthInTiles * TILE_WIDTH;
                                  final double furnitureDisplayHeight = heightInTiles * TILE_HEIGHT;

                                  // Adjust positioning logic to fix stairs side furniture alignment
                                  double left, top;

                                  // Example: bottom-left anchor furniture (like beds)
                                  if (imagePath.contains('bed')) {
                                    // Anchor at bottom-left tile position
                                    left = correctPosition.dx - (furnitureDisplayWidth / 2);
                                    top = correctPosition.dy - furnitureDisplayHeight;
                                  } else {
                                    // Default to center anchored
                                    left = correctPosition.dx - (furnitureDisplayWidth / 2);
                                    top = correctPosition.dy - (furnitureDisplayHeight / 2);
                                  }

                                  return Positioned(
                                    left: left,
                                    top: top,
                                    child: Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.rotationY(isFlipped ? math.pi : 0),
                                      child: Container(
                                        width: furnitureDisplayWidth,
                                        height: furnitureDisplayHeight,
                                        child: Center(
                                          child: isAnimated
                                              ? SizedBox(
                                            width: furnitureDisplayWidth * 0.95,
                                            height: furnitureDisplayHeight * 0.95,
                                            child: Lottie.asset(
                                              imagePath,
                                              fit: BoxFit.contain,
                                              repeat: false,
                                              errorBuilder: (context, error, stackTrace) {
                                                return Container(
                                                  color: Colors.grey.shade200,
                                                  child: const Icon(
                                                    Icons.error,
                                                    size: 30,
                                                    color: Colors.red,
                                                  ),
                                                );
                                              },
                                            ),
                                          )
                                              : Image.asset(
                                            imagePath,
                                            width: furnitureDisplayWidth * 0.95,
                                            height: furnitureDisplayHeight * 0.95,
                                            fit: BoxFit.contain,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                width: furnitureDisplayWidth * 0.95,
                                                height: furnitureDisplayHeight * 0.95,
                                                color: Colors.grey.shade200,
                                                child: Icon(
                                                  Icons.chair,
                                                  size: math.min(
                                                      furnitureDisplayWidth,
                                                      furnitureDisplayHeight) *
                                                      0.5,
                                                  color: Colors.grey,
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Room info panel
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      border: Border(top: BorderSide(color: Colors.grey.shade300)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildInfoCard(
                              'Main Floor',
                              '${gridRows}x${gridCols}',
                              Icons.home,
                              Colors.brown,
                            ),
                            if (secondFloorRows > 0 && secondFloorCols > 0)
                              _buildInfoCard(
                                'Second Floor',
                                '${secondFloorRows}x${secondFloorCols}',
                                Icons.stairs,
                                Colors.orange,
                              ),
                            _buildInfoCard(
                              'Furniture',
                              '${furnitureData.length}',
                              Icons.chair,
                              Colors.green,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (data['savedAt'] != null)
                          Text(
                            'Saved: ${_formatTimestamp(data['savedAt'])}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    final date = timestamp.toDate();
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
