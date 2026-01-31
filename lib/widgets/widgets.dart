import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';

// Widget de tarjeta de marca
class MarcaCard extends StatelessWidget {
  final Marca marca;
  final Categoria? categoria;
  final VoidCallback? onTap;
  final VoidCallback? onComplete;
  final VoidCallback? onDelete;

  const MarcaCard({
    Key? key,
    required this.marca,
    this.categoria,
    this.onTap,
    this.onComplete,
    this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colorBorde = marca.getColorUrgencia();
    final colorCategoria = categoria?.color ?? Colors.grey;
    final tiempoRestante = marca.fechaVencimiento.difference(DateTime.now());
    final esVencida = tiempoRestante.isNegative;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: marca.completada ? 0 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: marca.completada ? Colors.grey.shade300 : colorBorde,
          width: 3,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  // Indicador de categoría
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: colorCategoria,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      marca.titulo,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        decoration: marca.completada ? TextDecoration.lineThrough : null,
                        color: marca.completada ? Colors.grey : null,
                      ),
                    ),
                  ),
                  if (!marca.completada) ...[
                    IconButton(
                      icon: const Icon(Icons.check_circle_outline),
                      color: Colors.green,
                      onPressed: onComplete,
                      tooltip: 'Completar',
                    ),
                  ],
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    color: Colors.red,
                    onPressed: onDelete,
                    tooltip: 'Eliminar',
                  ),
                ],
              ),

              // Descripción
              if (marca.descripcion != null && marca.descripcion!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  marca.descripcion!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              const SizedBox(height: 12),

              // Info de fecha y tiempo
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _buildChip(
                    context,
                    icon: Icons.calendar_today,
                    label: DateFormat('dd/MM/yyyy HH:mm').format(marca.fechaVencimiento),
                    color: esVencida ? Colors.red : null,
                  ),
                  if (!marca.completada) ...[
                    _buildChip(
                      context,
                      icon: Icons.timer,
                      label: _formatearTiempoRestante(tiempoRestante),
                      color: colorBorde,
                    ),
                  ],
                  if (categoria != null)
                    _buildChip(
                      context,
                      icon: Icons.category,
                      label: categoria!.nombre,
                      color: colorCategoria,
                    ),
                ],
              ),

              // Subtareas
              if (marca.subtareas.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildSubtareasProgress(context),
              ],

              // Indicador de configuración personalizada
              if (marca.usarConfigPersonalizada == true) ...[
                const SizedBox(height: 8),
                Chip(
                  label: const Text('Config. personalizada'),
                  avatar: const Icon(Icons.settings, size: 16),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChip(BuildContext context, {
    required IconData icon,
    required String label,
    Color? color,
  }) {
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label),
      visualDensity: VisualDensity.compact,
      labelStyle: TextStyle(color: color),
    );
  }

  Widget _buildSubtareasProgress(BuildContext context) {
    final total = marca.subtareas.length;
    final completadas = marca.subtareas.where((s) => s.completada).length;
    final progreso = completadas / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.checklist, size: 16),
            const SizedBox(width: 4),
            Text(
              'Subtareas: $completadas/$total',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: progreso,
          backgroundColor: Colors.grey.shade300,
        ),
      ],
    );
  }

  String _formatearTiempoRestante(Duration duracion) {
    if (duracion.isNegative) {
      final abs = duracion.abs();
      if (abs.inDays > 0) return 'Vencido hace ${abs.inDays}d';
      if (abs.inHours > 0) return 'Vencido hace ${abs.inHours}h';
      return 'Vencido hace ${abs.inMinutes}m';
    }

    if (duracion.inDays > 0) return 'En ${duracion.inDays}d';
    if (duracion.inHours > 0) return 'En ${duracion.inHours}h';
    return 'En ${duracion.inMinutes}m';
  }
}

// Filtro de categorías
class FiltroCategorias extends StatelessWidget {
  final List<Categoria> categorias;
  final String categoriaSeleccionada;
  final ValueChanged<String> onCategoriaChanged;

  const FiltroCategorias({
    Key? key,
    required this.categorias,
    required this.categoriaSeleccionada,
    required this.onCategoriaChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          FilterChip(
            label: const Text('Todas'),
            selected: categoriaSeleccionada == 'todas',
            onSelected: (_) => onCategoriaChanged('todas'),
          ),
          const SizedBox(width: 8),
          ...categorias.map((cat) {
            final isSelected = categoriaSeleccionada == cat.id;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(cat.nombre),
                avatar: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: cat.color,
                    shape: BoxShape.circle,
                  ),
                ),
                selected: isSelected,
                selectedColor: cat.color.withOpacity(0.3),
                onSelected: (_) => onCategoriaChanged(cat.id),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}