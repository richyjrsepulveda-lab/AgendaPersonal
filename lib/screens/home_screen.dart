import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/providers.dart';
import '../models/models.dart';
import '../services/notification_service.dart';
import 'marca_form_screen.dart';
import 'screens.dart';
import '../widgets/widgets.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getTitulo()),
        actions: _getActions(),
      ),
      body: _getBody(),
      floatingActionButton: _currentIndex == 0 ? _buildFAB() : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.task_alt_outlined),
            selectedIcon: Icon(Icons.task_alt),
            label: 'Marcas',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'Finalizadas',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Estadísticas',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }

  String _getTitulo() {
    switch (_currentIndex) {
      case 0: return 'Mis Marcas';
      case 1: return 'Finalizadas';
      case 2: return 'Estadísticas';
      case 3: return 'Configuración';
      default: return 'Agenda';
    }
  }

  List<Widget> _getActions() {
    if (_currentIndex == 0) {
      return [
        IconButton(
          icon: const Icon(Icons.notifications_active),
          tooltip: 'Test notificaciones',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TestNotificationsScreen()),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.category),
          tooltip: 'Gestionar categorías',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CategoriasScreen()),
            );
          },
        ),
      ];
    }
    return [];
  }

  Widget _getBody() {
    switch (_currentIndex) {
      case 0: return const MarcasListView();
      case 1: return const HistorialScreen();
      case 2: return const EstadisticasScreen();
      case 3: return const ConfiguracionScreen();
      default: return const MarcasListView();
    }
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MarcaFormScreen()),
        );
      },
      icon: const Icon(Icons.add),
      label: const Text('Nueva Marca'),
    );
  }
}

// Widget de pantalla de test (pequeño, solo para pruebas)
class TestNotificationsScreen extends StatelessWidget {
  const TestNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Test Notificaciones')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () async {
                await NotificationService.instance.mostrarNotificacionInmediata(
                  'Test Inmediato',
                  'Si ves esto, las notificaciones funcionan ✅',
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Notificación inmediata enviada')),
                  );
                }
              },
              child: const Text('Test Inmediato'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await NotificationService.instance.testNotificacionProgramada();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Sal de la app y espera 10 seg')),
                  );
                }
              },
              child: const Text('Test en 10 segundos'),
            ),
          ],
        ),
      ),
    );
  }
}

class MarcasListView extends StatelessWidget {
  const MarcasListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<MarcaProvider, CategoriaProvider>(
      builder: (context, marcaProvider, categoriaProvider, _) {
        if (marcaProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        // Solo marcas activas (no completadas)
        final marcas = marcaProvider.marcas.where((m) => !m.completada).toList();

        return Column(
          children: [
            // Filtro de categorías
            if (categoriaProvider.categorias.isNotEmpty)
              FiltroCategorias(
                categorias: categoriaProvider.categorias,
                categoriaSeleccionada: marcaProvider.filtroCategoria,
                onCategoriaChanged: (categoriaId) {
                  marcaProvider.setFiltroCategoria(categoriaId);
                },
              ),

            // Lista de marcas
            Expanded(
              child: marcas.isEmpty
                  ? _buildEmptyState(context)
                  : RefreshIndicator(
                      onRefresh: () => marcaProvider.cargarMarcas(),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: marcas.length,
                        addAutomaticKeepAlives: false,
                        addRepaintBoundaries: true,
                        itemBuilder: (context, index) {
                          final marca = marcas[index];
                          final categoria = categoriaProvider.obtenerCategoria(marca.categoriaId);

                          return MarcaCard(
                            key: ValueKey(marca.id),
                            marca: marca,
                            categoria: categoria,
                            onTap: () => _editarMarca(context, marca),
                            onComplete: () => _completarMarca(context, marca),
                            onDelete: () => _eliminarMarca(context, marca),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 80,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            'No hay marcas',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Toca el botón + para crear una nueva marca',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editarMarca(BuildContext context, Marca marca) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MarcaFormScreen(marca: marca),
      ),
    );
  }

  Future<void> _completarMarca(BuildContext context, Marca marca) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finalizar marca'),
        content: Text('¿Finalizar "${marca.titulo}"? Se moverá a Finalizadas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Finalizar'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await context.read<MarcaProvider>().completarMarca(marca.id);
    }
  }

  Future<void> _eliminarMarca(BuildContext context, Marca marca) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar marca'),
        content: Text('¿Estás seguro de eliminar "${marca.titulo}"?'),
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
      await context.read<MarcaProvider>().eliminarMarca(marca.id);
    }
  }
}