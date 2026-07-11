import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/db/app_database.dart';
import '../../../../core/services/image_storage_service.dart';
import '../../../../core/widgets/archived_badge.dart';
import '../../../../core/widgets/v_rating_badge.dart';

class RouteCard extends ConsumerWidget {
  const RouteCard({super.key, required this.route, required this.onTap});

  final Route route;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dirAsync = ref.watch(imagesDirPathProvider);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: route.isArchived ? 0.55 : 1.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _RouteImage(imagePath: route.imagePath, dirAsync: dirAsync),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: VRatingBadge(vGrade: route.vGrade),
                    ),
                    if (route.isArchived)
                      const Positioned(
                        top: 8,
                        right: 8,
                        child: ArchivedBadge(),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  route.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteImage extends StatelessWidget {
  const _RouteImage({required this.imagePath, required this.dirAsync});

  final String? imagePath;
  final AsyncValue<String> dirAsync;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final path = imagePath;
    if (path == null) {
      return Container(
        color: scheme.surfaceContainerHigh,
        child: Icon(Icons.terrain, size: 40, color: scheme.onSurfaceVariant),
      );
    }
    return dirAsync.when(
      data: (dirPath) => Image.file(
        resolveImageFile(dirPath, path),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          color: scheme.surfaceContainerHigh,
          child: Icon(Icons.broken_image, color: scheme.onSurfaceVariant),
        ),
      ),
      loading: () => Container(color: scheme.surfaceContainerHigh),
      error: (_, _) => Container(color: scheme.surfaceContainerHigh),
    );
  }
}
