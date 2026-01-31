import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/providers.dart';
import '../models/models.dart';
import 'marca_form_screen.dart';
import 'screens.dart';
import '../widgets/widgets.dart';
import '../test_notifications.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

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
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Historial',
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
      case 0:
        return 'Mis Marcas';
      case 1:
        return 'Historial';
      case 2:
        return 'Estadísticas';
      case 3:
        return 'Configuración';
      default:
        return 'Agenda Inteligente';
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
            MaterialPageRoute(builder: (_) => const TestNotifications()),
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
      case 0:
        return const MarcasListView();
      case 1:
        return const HistorialScreen();
      case 2:
        return const EstadisticasScreen();
      case 3:
        return const ConfiguracionScreen();
      default:
        return const MarcasListView();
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

class MarcasListView extends StatelessWidget {
  const MarcasListView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer2<MarcaProvider, CategoriaProvider>(
      builder: (context, marcaProvider, categoriaProvider, _) {
        if (marcaProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final marcas = marcaProvider.marcas;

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
  addAutomaticKeepAlives: false, // ← AÑADIR
  addRepaintBoundaries: true,     // ← AÑADIR
  itemBuilder: (context, index) {
    final marca = marcas[index];
    final categoria = categoriaProvider.obtenerCategoria(marca.categoriaId);

    return MarcaCard(
      key: ValueKey(marca.id), // ← AÑADIR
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
        title: const Text('Completar marca'),
        content: Text('¿Marcar "${marca.titulo}" como completada?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Completar'),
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
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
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