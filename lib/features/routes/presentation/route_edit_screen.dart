import 'dart:io';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:drift/drift.dart' show Value;

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/services/image_storage_service.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../application/routes_providers.dart';

class RouteEditScreen extends ConsumerStatefulWidget {
  const RouteEditScreen({super.key, this.routeId});

  final int? routeId;

  bool get isEditing => routeId != null;

  @override
  ConsumerState<RouteEditScreen> createState() => _RouteEditScreenState();
}

class _RouteEditScreenState extends ConsumerState<RouteEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();
  int _vGrade = 0;
  bool _isArchived = false;
  String? _imagePath;
  File? _pendingImageFile;
  bool _loadedExisting = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _populateFromRoute(Route route) {
    if (_loadedExisting) return;
    _loadedExisting = true;
    _nameController.text = route.name;
    _notesController.text = route.notes ?? '';
    _vGrade = route.vGrade;
    _isArchived = route.isArchived;
    _imagePath = route.imagePath;
  }

  Future<void> _pickImage() async {
    ImageSource? source = ImageSource.gallery;
    if (defaultTargetPlatform == TargetPlatform.android) {
      source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (context) => SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Camera'),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Gallery'),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
    }
    if (source == null) return;

    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: source, imageQuality: 85);
    if (xfile == null) return;
    setState(() => _pendingImageFile = File(xfile.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final db = ref.read(appDatabaseProvider);
    final imageStorage = ref.read(imageStorageServiceProvider);

    var finalImagePath = _imagePath;
    if (_pendingImageFile != null) {
      final newPath = await imageStorage.saveImage(
        _pendingImageFile!,
        prefix: 'route',
      );
      if (_imagePath != null) {
        await imageStorage.deleteImage(_imagePath);
      }
      finalImagePath = newPath;
    }

    final name = _nameController.text.trim();
    final notes = _notesController.text.trim();

    if (widget.isEditing) {
      await db.routesDao.updateRoute(
        RoutesCompanion(
          id: Value(widget.routeId!),
          name: Value(name),
          vGrade: Value(_vGrade),
          notes: Value(notes.isEmpty ? null : notes),
          isArchived: Value(_isArchived),
          imagePath: Value(finalImagePath),
        ),
      );
    } else {
      await db.routesDao.insertRoute(
        RoutesCompanion.insert(
          name: name,
          vGrade: _vGrade,
          notes: Value(notes.isEmpty ? null : notes),
          imagePath: Value(finalImagePath),
        ),
      );
    }

    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Delete route?',
      message:
          'This permanently deletes "${_nameController.text}" and all of '
          'its logged visit history. This cannot be undone.',
    );
    if (!confirmed) return;

    final db = ref.read(appDatabaseProvider);
    final imageStorage = ref.read(imageStorageServiceProvider);
    await imageStorage.deleteImage(_imagePath);
    await db.routesDao.deleteRoute(widget.routeId!);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isEditing) {
      return _buildForm(context);
    }

    final routeAsync = ref.watch(routeProvider(widget.routeId!));
    return routeAsync.when(
      data: (route) {
        if (route == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Route not found')),
          );
        }
        _populateFromRoute(route);
        return _buildForm(context);
      },
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) =>
          Scaffold(appBar: AppBar(), body: Center(child: Text('Error: $e'))),
    );
  }

  Widget _buildForm(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Route' : 'New Route'),
        actions: [
          if (widget.isEditing)
            IconButton(
              icon: Icon(Icons.delete_outline, color: scheme.error),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: _buildImagePreview(scheme),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Route name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            _buildGradeSelector(),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(labelText: 'Notes'),
              maxLines: 4,
            ),
            if (widget.isEditing) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Archived'),
                subtitle: const Text('Gym has taken this route down'),
                value: _isArchived,
                onChanged: (v) => setState(() => _isArchived = v),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview(ColorScheme scheme) {
    if (_pendingImageFile != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          _pendingImageFile!,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }
    if (_imagePath != null) {
      return Consumer(
        builder: (context, ref, _) {
          final dirAsync = ref.watch(imagesDirPathProvider);
          return dirAsync.when(
            data: (dirPath) => ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                resolveImageFile(dirPath, _imagePath!),
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _imagePlaceholder(scheme),
              ),
            ),
            loading: () => Container(
              height: 200,
              alignment: Alignment.center,
              child: const CircularProgressIndicator(),
            ),
            error: (_, _) => _imagePlaceholder(scheme),
          );
        },
      );
    }
    return _imagePlaceholder(scheme);
  }

  Widget _imagePlaceholder(ColorScheme scheme) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              size: 36,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text('Add a photo', style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  Widget _buildGradeSelector() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('V-Grade:', style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final grade in const [
                -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12,
              ])
                ChoiceChip(
                  label: Text(grade < 0 ? 'VB' : 'V$grade'),
                  selected: _vGrade == grade,
                  onSelected: (_) => setState(() => _vGrade = grade),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
