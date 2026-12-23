import 'package:flutter/material.dart';

class BannerLagiDitonton extends StatelessWidget {
  const BannerLagiDitonton({
    super.key,
    required this.judul,
    required this.ditonton,
    required this.total,
    this.poster,
    this.onTap,
  });

  final String judul;
  final int ditonton;
  final int total;
  final ImageProvider? poster;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final progres =
        total > 0 ? (ditonton / total).clamp(0.0, 1.0).toDouble() : 0.0;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      color: warna.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 80,
                  height: 116,
                  child: poster != null
                      ? Image(image: poster!, fit: BoxFit.cover)
                      : ColoredBox(
                          color: warna.surface,
                          child: Icon(Icons.movie, color: warna.primary),
                        ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('LAGI DITONTON',
                        style: teks.labelMedium?.copyWith(
                            color: warna.onPrimaryContainer,
                            letterSpacing: 1.5)),
                    const SizedBox(height: 6),
                    Text(judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: teks.headlineSmall?.copyWith(
                            color: warna.onPrimaryContainer,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: progres, minHeight: 6),
                    const SizedBox(height: 6),
                    Text('$ditonton dari $total episode',
                        style: teks.bodySmall
                            ?.copyWith(color: warna.onPrimaryContainer)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
