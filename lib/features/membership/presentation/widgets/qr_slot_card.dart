import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/db/app_database.dart';
import '../../../../core/db/database_provider.dart';
import '../../../../core/services/image_storage_service.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';

/// A single membership QR slot (one of 6, fixed). Uploading a new image
/// overwrites the previous one for this slot, deleting the old file.
class QrSlotCard extends ConsumerStatefulWidget {
  const QrSlotCard({super.key, required this.slot});

  final QrCodeSlot slot;

  @override
  ConsumerState<QrSlotCard> createState() => _QrSlotCardState();
}

class _QrSlotCardState extends ConsumerState<QrSlotCard> {
  late final _nameController = TextEditingController(
    text: widget.slot.memberName,
  );

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (xfile == null) return;

    final imageStorage = ref.read(imageStorageServiceProvider);
    final newPath = await imageStorage.saveImage(
      File(xfile.path),
      prefix: 'qr_${widget.slot.slotIndex}',
    );
    final oldPath = widget.slot.imagePath;
    if (oldPath != null) {
      await imageStorage.deleteImage(oldPath);
    }
    await ref
        .read(appDatabaseProvider)
        .qrSlotsDao
        .updateSlot(
          slotIndex: widget.slot.slotIndex,
          imagePath: Value(newPath),
        );
  }

  Future<void> _deleteImage() async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Remove QR code?',
      message: 'This deletes the image for this slot.',
    );
    if (!confirmed) return;

    final oldPath = widget.slot.imagePath;
    await ref.read(imageStorageServiceProvider).deleteImage(oldPath);
    await ref
        .read(appDatabaseProvider)
        .qrSlotsDao
        .updateSlot(
          slotIndex: widget.slot.slotIndex,
          imagePath: const Value(null),
        );
  }

  void _viewImage(String dirPath, String imagePath) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: InteractiveViewer(
          child: Image.file(resolveImageFile(dirPath, imagePath)),
        ),
      ),
    );
  }

  void _saveName() {
    ref
        .read(appDatabaseProvider)
        .qrSlotsDao
        .updateSlot(
          slotIndex: widget.slot.slotIndex,
          memberName: _nameController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dirAsync = ref.watch(imagesDirPathProvider);
    final imagePath = widget.slot.imagePath;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: imagePath == null
                  ? _pickImage
                  : () {
                      final dirPath = dirAsync.value;
                      if (dirPath != null) _viewImage(dirPath, imagePath);
                    },
              onLongPress: imagePath == null ? null : _deleteImage,
              child: SizedBox(
                width: double.infinity,
                child: imagePath == null
                    ? Container(
                        color: scheme.surfaceContainerHigh,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.qr_code_2,
                                size: 32,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Add QR',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : dirAsync.when(
                        data: (dirPath) => Image.file(
                          resolveImageFile(dirPath, imagePath),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Container(color: scheme.surfaceContainerHigh),
                        ),
                        loading: () =>
                            Container(color: scheme.surfaceContainerHigh),
                        error: (_, _) =>
                            Container(color: scheme.surfaceContainerHigh),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: TextField(
              controller: _nameController,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Name',
              ),
              onSubmitted: (_) => _saveName(),
              onTapOutside: (_) => _saveName(),
            ),
          ),
        ],
      ),
    );
  }
}
