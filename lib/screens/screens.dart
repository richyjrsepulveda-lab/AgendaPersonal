import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../providers/providers.dart';
// Pantalla de Historial (AHORA ES: Marcas Finalizadas)
class HistorialScreen extends StatefulWidget {
  const HistorialScreen({Key? key}) : super(key: key);

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  late Future<List<Marca>> _finalizadasFuture;

  @override
  void initState() {
    super.initState();
    _cargarFinalizadas();
  }

  void _cargarFinalizadas() {
    _finalizadasFuture = _obtenerFinalizadas();
  }

  Future<List<Marca>> _obtenerFinalizadas() async {
    final db = DatabaseService.instance;
    final marcas = await db.getMarcas();
    final ahora = DateTime.now();

    // Filtrar solo completadas
    final completadas = marcas.where((m) => m.completada).toList();

    // Auto-borrar las que pasaron 30 días
    final paraEliminar = completadas.where((m) {
      final diasDesdeCompletada = ahora.difference(m.fechaCreacion).inDays;
      return diasDesdeCompletada >= 30;
    }).toList();

    for (var marca in paraEliminar) {
      await db.deleteMarca(marca.id);
    }

    // Retornar solo las que NO se borrar
    return completadas.where((m) {
      final diasDesdeCompletada = ahora.difference(m.fechaCreacion).inDays;
      return diasDesdeCompletada < 30;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Marca>>(
      future: _finalizadasFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'No hay marcas finalizadas',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Aquí aparecerán las marcas que completes',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          );
        }

        final marcas = snapshot.data!;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: marcas.length,
          itemBuilder: (context, index) {
            final marca = marcas[index];
            return _buildMarcaFinalizada(context, marca);
          },
        );
      },
    );
  }

  Widget _buildMarcaFinalizada(BuildContext context, Marca marca) {
    final categoria = context.read<CategoriaProvider>().obtenerCategoria(marca.categoriaId);
    final colorCategoria = categoria?.color ?? Colors.grey;
    final diasRestantes = 30 - DateTime.now().difference(marca.fechaCreacion).inDays;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.green.shade300, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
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
                      decoration: TextDecoration.lineThrough,
                      color: Colors.grey,
                    ),
                  ),
                ),
                // ✅ Icono de completada
                const Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 8),
                // ❌ Solo borrar
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _eliminarMarcaFinalizada(context, marca),
                ),
              ],
            ),

            // Descripción
            if (marca.descripcion != null) ...[
              const SizedBox(height: 8),
              Text(marca.descripcion!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey)),
            ],

            const SizedBox(height: 12),

            // Info
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.calendar_today, size: 16),
                  label: Text(DateFormat('dd/MM/yyyy HH:mm').format(marca.fechaVencimiento)),
                ),
                if (categoria != null)
                  Chip(
                    avatar: Icon(Icons.category, size: 16, color: colorCategoria),
                    label: Text(categoria.nombre),
                  ),
                Chip(
                  avatar: Icon(Icons.timer, size: 16, color: diasRestantes <= 5 ? Colors.red : Colors.orange),
                  label: Text('Se borra en $diasRestantes días'),
                ),
              ],
            ),

            // Subtareas
            if (marca.subtareas.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...marca.subtareas.map((s) => ListTile(
                dense: true,
                leading: Icon(
                  s.completada ? Icons.check_box : Icons.check_box_outline_blank,
                  color: s.completada ? Colors.green : Colors.grey,
                ),
                title: Text(s.titulo, style: TextStyle(
                  decoration: s.completada ? TextDecoration.lineThrough : null,
                  color: Colors.grey,
                )),
              )),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _eliminarMarcaFinalizada(BuildContext context, Marca marca) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar marca'),
        content: Text('¿Estás seguro? "${marca.titulo}" se borrará para siempre.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await DatabaseService.instance.deleteMarca(marca.id);
      setState(() {
        _cargarFinalizadas();
      });
    }
  }
}

// Pantalla de Estadísticas
class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({Key? key}) : super(key: key);

  @override
  State<EstadisticasScreen> createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  late Future<Map<String, int>> _estadisticasFuture;

  @override
  void initState() {
    super.initState();
    _cargarEstadisticas();
  }

  void _cargarEstadisticas() {
    _estadisticasFuture = DatabaseService.instance.getEstadisticas();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, int>>(
      future: _estadisticasFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData) {
          return const Center(child: Text('Error al cargar estadísticas'));
        }

        final stats = snapshot.data!;
        final total = stats['total'] ?? 0;
        final completadas = stats['completadas'] ?? 0;
        final pendientes = stats['pendientes'] ?? 0;
        final vencidas = stats['vencidas'] ?? 0;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Tarjetas de resumen
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Total',
                    total.toString(),
                    Icons.assignment,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Completadas',
                    completadas.toString(),
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Pendientes',
                    pendientes.toString(),
                    Icons.pending,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Vencidas',
                    vencidas.toString(),
                    Icons.warning,
                    Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Gráfica de pastel
            if (total > 0) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'Distribución de Marcas',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sections: [
                              PieChartSectionData(
                                value: completadas.toDouble(),
                                title: '$completadas',
                                color: Colors.green,
                                radius: 50,
                              ),
                              PieChartSectionData(
                                value: pendientes.toDouble(),
                                title: '$pendientes',
                                color: Colors.orange,
                                radius: 50,
                              ),
                              PieChartSectionData(
                                value: vencidas.toDouble(),
                                title: '$vencidas',
                                color: Colors.red,
                                radius: 50,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildLegend(),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String titulo,
    String valor,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              valor,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              titulo,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildLegendItem('Completadas', Colors.green),
        _buildLegendItem('Pendientes', Colors.orange),
        _buildLegendItem('Vencidas', Colors.red),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(label),
      ],
    );
  }
}

// Pantalla de Categorías
class CategoriasScreen extends StatelessWidget {
  const CategoriasScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestionar Categorías'),
      ),
      body: Consumer<CategoriaProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: provider.categorias.length,
            itemBuilder: (context, index) {
              final categoria = provider.categorias[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: categoria.color,
                  ),
                  title: Text(categoria.nombre),
                  subtitle: Text(_getDescripcionRecordatorio(categoria)),
                  trailing: PopupMenuButton(
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'editar',
                        child: Row(
                          children: [
                            Icon(Icons.edit),
                            SizedBox(width: 8),
                            Text('Editar'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'eliminar',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Eliminar', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'editar') {
                        _editarCategoria(context, categoria);
                      } else if (value == 'eliminar') {
                        _eliminarCategoria(context, categoria);
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _crearCategoria(context),
        icon: const Icon(Icons.add),
        label: const Text('Nueva Categoría'),
      ),
    );
  }

  String _getDescripcionRecordatorio(Categoria cat) {
    switch (cat.tipoRecordatorio) {
      case TipoRecordatorio.constantemente:
        return 'Cada ${cat.intervaloMinutos} min';
      case TipoRecordatorio.unaVez:
        return '${cat.minutosAntes} min antes';
      case TipoRecordatorio.horaEspecifica:
        return 'A las ${cat.horaEspecifica}';
    }
  }

  Future<void> _crearCategoria(BuildContext context) async {
    final nombreController = TextEditingController();
    Color colorSeleccionado = Colors.blue;
    TipoRecordatorio tipoSeleccionado = TipoRecordatorio.constantemente;
    int intervaloMinutos = 30;
    int minutosAntes = 10;
    String horaEspecifica = '10:00';

    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Nueva Categoría'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('Color'),
                  trailing: CircleAvatar(backgroundColor: colorSeleccionado),
                  onTap: () async {
                    final color = await showDialog<Color>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Seleccionar color'),
                        content: SingleChildScrollView(
                          child: BlockPicker(
                            pickerColor: colorSeleccionado,
                            onColorChanged: (color) {
                              Navigator.pop(context, color);
                            },
                          ),
                        ),
                      ),
                    );
                    if (color != null) {
                      setState(() {
                        colorSeleccionado = color;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                const Divider(),
                const Text('Configuración de Recordatorios', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                SegmentedButton<TipoRecordatorio>(
                  segments: const [
                    ButtonSegment(value: TipoRecordatorio.constantemente, label: Text('Constante')),
                    ButtonSegment(value: TipoRecordatorio.unaVez, label: Text('Una vez')),
                    ButtonSegment(value: TipoRecordatorio.horaEspecifica, label: Text('Hora')),
                  ],
                  selected: {tipoSeleccionado},
                  onSelectionChanged: (Set<TipoRecordatorio> newSelection) {
                    setState(() {
                      tipoSeleccionado = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (tipoSeleccionado == TipoRecordatorio.constantemente)
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Intervalo (minutos)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    controller: TextEditingController(text: intervaloMinutos.toString()),
                    onChanged: (value) {
                      intervaloMinutos = int.tryParse(value) ?? 30;
                    },
                  ),
                if (tipoSeleccionado == TipoRecordatorio.unaVez)
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Minutos antes del vencimiento',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    controller: TextEditingController(text: minutosAntes.toString()),
                    onChanged: (value) {
                      minutosAntes = int.tryParse(value) ?? 10;
                    },
                  ),
                if (tipoSeleccionado == TipoRecordatorio.horaEspecifica)
                  ListTile(
                    title: const Text('Hora de recordatorio'),
                    subtitle: Text(horaEspecifica),
                    trailing: const Icon(Icons.access_time),
                    onTap: () async {
                      final partes = horaEspecifica.split(':');
                      final hora = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: int.parse(partes[0]),
                          minute: int.parse(partes[1]),
                        ),
                      );
                      if (hora != null) {
                        setState(() {
                          horaEspecifica = '${hora.hour}:${hora.minute.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );

    if (resultado == true && nombreController.text.isNotEmpty && context.mounted) {
      await context.read<CategoriaProvider>().agregarCategoria(
        nombreController.text,
        colorSeleccionado,
        tipo: tipoSeleccionado,
        intervaloMinutos: intervaloMinutos,
        horaEspecifica: tipoSeleccionado == TipoRecordatorio.horaEspecifica ? horaEspecifica : null,
        minutosAntes: minutosAntes,
      );
    }
  }

  Future<void> _editarCategoria(BuildContext context, Categoria categoria) async {
    final nombreController = TextEditingController(text: categoria.nombre);
    Color colorSeleccionado = categoria.color;
    TipoRecordatorio tipoSeleccionado = categoria.tipoRecordatorio;
    int intervaloMinutos = categoria.intervaloMinutos;
    int minutosAntes = categoria.minutosAntes;
    String horaEspecifica = categoria.horaEspecifica ?? '10:00';

    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Editar Categoría'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('Color'),
                  trailing: CircleAvatar(backgroundColor: colorSeleccionado),
                  onTap: () async {
                    final color = await showDialog<Color>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Seleccionar color'),
                        content: SingleChildScrollView(
                          child: BlockPicker(
                            pickerColor: colorSeleccionado,
                            onColorChanged: (color) {
                              Navigator.pop(context, color);
                            },
                          ),
                        ),
                      ),
                    );
                    if (color != null) {
                      setState(() {
                        colorSeleccionado = color;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                const Divider(),
                const Text('Configuración de Recordatorios', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                SegmentedButton<TipoRecordatorio>(
                  segments: const [
                    ButtonSegment(value: TipoRecordatorio.constantemente, label: Text('Constante')),
                    ButtonSegment(value: TipoRecordatorio.unaVez, label: Text('Una vez')),
                    ButtonSegment(value: TipoRecordatorio.horaEspecifica, label: Text('Hora')),
                  ],
                  selected: {tipoSeleccionado},
                  onSelectionChanged: (Set<TipoRecordatorio> newSelection) {
                    setState(() {
                      tipoSeleccionado = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (tipoSeleccionado == TipoRecordatorio.constantemente)
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Intervalo (minutos)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    controller: TextEditingController(text: intervaloMinutos.toString()),
                    onChanged: (value) {
                      intervaloMinutos = int.tryParse(value) ?? 30;
                    },
                  ),
                if (tipoSeleccionado == TipoRecordatorio.unaVez)
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Minutos antes del vencimiento',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    controller: TextEditingController(text: minutosAntes.toString()),
                    onChanged: (value) {
                      minutosAntes = int.tryParse(value) ?? 10;
                    },
                  ),
                if (tipoSeleccionado == TipoRecordatorio.horaEspecifica)
                  ListTile(
                    title: const Text('Hora de recordatorio'),
                    subtitle: Text(horaEspecifica),
                    trailing: const Icon(Icons.access_time),
                    onTap: () async {
                      final partes = horaEspecifica.split(':');
                      final hora = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: int.parse(partes[0]),
                          minute: int.parse(partes[1]),
                        ),
                      );
                      if (hora != null) {
                        setState(() {
                          horaEspecifica = '${hora.hour}:${hora.minute.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (resultado == true && context.mounted) {
      await context.read<CategoriaProvider>().editarCategoria(
        categoria.copyWith(
          nombre: nombreController.text,
          color: colorSeleccionado,
          tipoRecordatorio: tipoSeleccionado,
          intervaloMinutos: intervaloMinutos,
          horaEspecifica: tipoSeleccionado == TipoRecordatorio.horaEspecifica ? horaEspecifica : null,
          minutosAntes: minutosAntes,
        ),
      );
    }
  }

  Future<void> _eliminarCategoria(BuildContext context, Categoria categoria) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar categoría'),
        content: Text('¿Eliminar "${categoria.nombre}"? Las marcas asociadas quedarán sin categoría.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await context.read<CategoriaProvider>().eliminarCategoria(categoria.id);
    }
  }
}

// Pantalla de Configuración
class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Modo oscuro'),
                    subtitle: const Text('Cambiar entre tema claro y oscuro'),
                    secondary: Icon(
                      themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                    ),
                    value: themeProvider.isDarkMode,
                    onChanged: (_) => themeProvider.toggleTheme(),
                  ),
                  ListTile(
                    title: const Text('Color de acento'),
                    subtitle: const Text('Personaliza el color principal de la app'),
                    leading: const Icon(Icons.palette),
                    trailing: CircleAvatar(
                      backgroundColor: themeProvider.accentColor,
                    ),
                    onTap: () async {
                      final color = await showDialog<Color>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Seleccionar color'),
                          content: SingleChildScrollView(
                            child: BlockPicker(
                              pickerColor: themeProvider.accentColor,
                              onColorChanged: (color) {
                                Navigator.pop(context, color);
                              },
                            ),
                          ),
                        ),
                      );
                      if (color != null) {
                        await themeProvider.setAccentColor(color);
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Acerca de'),
                    subtitle: const Text('Agenda Inteligente v1.0.0'),
                    leading: const Icon(Icons.info),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}