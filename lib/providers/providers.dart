import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import 'package:flutter/foundation.dart'; // Para debugPrint
// Provider de Tema
class ThemeProvider extends ChangeNotifier {
  bool _isDarkMode = true;
  Color _accentColor = Colors.blue;

  bool get isDarkMode => _isDarkMode;
  Color get accentColor => _accentColor;

  ThemeProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? true;
    _accentColor = Color(prefs.getInt('accentColor') ?? Colors.blue.value);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDarkMode);
    notifyListeners();
  }

  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('accentColor', color.value);
    notifyListeners();
  }
}

// Provider de Categorías
class CategoriaProvider extends ChangeNotifier {
  final _db = DatabaseService.instance;
  List<Categoria> _categorias = [];
  bool _isLoading = false;

  List<Categoria> get categorias => _categorias;
  bool get isLoading => _isLoading;

  CategoriaProvider() {
    cargarCategorias();
  }

  Future<void> cargarCategorias() async {
    _isLoading = true;
    notifyListeners();

    _categorias = await _db.getCategorias();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> agregarCategoria(String nombre, Color color, {
    TipoRecordatorio tipo = TipoRecordatorio.constantemente,
    int intervaloMinutos = 30,
    String? horaEspecifica,
    int minutosAntes = 10,
  }) async {
    final categoria = Categoria(
      id: const Uuid().v4(),
      nombre: nombre,
      color: color,
      tipoRecordatorio: tipo,
      intervaloMinutos: intervaloMinutos,
      horaEspecifica: horaEspecifica,
      minutosAntes: minutosAntes,
    );

    await _db.insertCategoria(categoria);
    await _registrarHistorial(
      TipoHistorial.crearCategoria,
      'Categoría "$nombre" creada',
      categoriaId: categoria.id,
    );

    await cargarCategorias();
  }

  Future<void> editarCategoria(Categoria categoria) async {
    await _db.updateCategoria(categoria);
    await _registrarHistorial(
      TipoHistorial.editarCategoria,
      'Categoría "${categoria.nombre}" editada',
      categoriaId: categoria.id,
    );

    await cargarCategorias();
  }

  Future<void> eliminarCategoria(String id) async {
    final categoria = await _db.getCategoria(id);
    await _db.deleteCategoria(id);
    
    if (categoria != null) {
      await _registrarHistorial(
        TipoHistorial.eliminarCategoria,
        'Categoría "${categoria.nombre}" eliminada',
        categoriaId: id,
      );
    }

    await cargarCategorias();
  }

  Categoria? obtenerCategoria(String id) {
    try {
      return _categorias.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<void> _registrarHistorial(TipoHistorial tipo, String descripcion, {String? categoriaId}) async {
    final registro = RegistroHistorial(
      id: const Uuid().v4(),
      tipo: tipo,
      fecha: DateTime.now(),
      descripcion: descripcion,
      categoriaId: categoriaId,
    );
    await _db.insertHistorial(registro);
  }
}

// Provider de Marcas
class MarcaProvider extends ChangeNotifier {
  final _db = DatabaseService.instance;
  final _notificationService = NotificationService.instance;
  List<Marca> _marcas = [];
  bool _isLoading = false;
  String _filtroCategoria = 'todas';
  bool _cargaInicial = false;

  List<Marca> get marcas {
    if (_filtroCategoria == 'todas') {
      return _marcas;
    }
    return _marcas.where((m) => m.categoriaId == _filtroCategoria).toList();
  }

  List<Marca> get marcasActivas => _marcas.where((m) => !m.completada).toList();
  List<Marca> get marcasCompletadas => _marcas.where((m) => m.completada).toList();
  List<Marca> get marcasVencidas {
    final ahora = DateTime.now();
    return _marcas.where((m) => !m.completada && m.fechaVencimiento.isBefore(ahora)).toList();
  }

  bool get isLoading => _isLoading;
  String get filtroCategoria => _filtroCategoria;

  MarcaProvider() {
    _cargarInicial();
  }

  Future<void> _cargarInicial() async {
    if (!_cargaInicial) {
      await cargarMarcas();
      _cargaInicial = true;
    }
  }

  void setFiltroCategoria(String categoriaId) {
    _filtroCategoria = categoriaId;
    notifyListeners();
  }

  Future<void> cargarMarcas() async {
    if (_isLoading) return; // Prevenir múltiples cargas simultáneas
    
    _isLoading = true;
    notifyListeners();

    _marcas = await _db.getMarcas();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> agregarMarca({
    required String titulo,
    String? descripcion,
    required DateTime fechaVencimiento,
    required String categoriaId,
    Prioridad? prioridad,
    List<Subtarea> subtareas = const [],
    bool? usarConfigPersonalizada,
    TipoRecordatorio? tipoRecordatorioPersonal,
    int? intervaloMinutosPersonal,
    String? horaEspecificaPersonal,
    int? minutosAntesPersonal,
  }) async {
    final marca = Marca(
      id: const Uuid().v4(),
      titulo: titulo,
      descripcion: descripcion,
      fechaVencimiento: fechaVencimiento,
      categoriaId: categoriaId,
      prioridad: prioridad ?? Prioridad.media,
      fechaCreacion: DateTime.now(),
      subtareas: subtareas,
      usarConfigPersonalizada: usarConfigPersonalizada,
      tipoRecordatorioPersonal: tipoRecordatorioPersonal,
      intervaloMinutosPersonal: intervaloMinutosPersonal,
      horaEspecificaPersonal: horaEspecificaPersonal,
      minutosAntesPersonal: minutosAntesPersonal,
    );

    await _db.insertMarca(marca);
    await _registrarHistorial(
      TipoHistorial.crear,
      'Marca "$titulo" creada',
      marcaId: marca.id,
    );

    // Programar notificaciones
    try {
      final categoria = await _db.getCategoria(categoriaId);
      if (categoria != null) {
        print('🔔 Programando notificaciones para: ${marca.titulo}');
        await _notificationService.programarNotificaciones(marca, categoria);
        print('✅ Notificaciones programadas exitosamente');
      } else {
        print('⚠️ Categoría no encontrada: $categoriaId');
      }
    } catch (e) {
      print('❌ Error al programar notificaciones: $e');
    }

    await cargarMarcas();
  }

  Future<void> editarMarca(Marca marca) async {
    // Actualizar UI inmediatamente
    final index = _marcas.indexWhere((m) => m.id == marca.id);
    if (index != -1) {
      _marcas[index] = marca;
      notifyListeners();
    }

    // Guardar en segundo plano
    _guardarEdicionEnBackground(marca);
  }

  Future<void> _guardarEdicionEnBackground(Marca marca) async {
    try {
      await _db.updateMarca(marca);
      await _registrarHistorial(
        TipoHistorial.editar,
        'Marca "${marca.titulo}" editada',
        marcaId: marca.id,
      );

      // Reprogramar notificaciones (no esperar)
      final categoria = await _db.getCategoria(marca.categoriaId);
      if (categoria != null) {
        _notificationService.programarNotificaciones(marca, categoria);
      }
    } catch (e) {
      debugPrint('❌ Error al editar marca: $e');
      await cargarMarcas();
    }
  }

  Future<void> completarMarca(String id) async {
    // Actualizar UI inmediatamente
    final index = _marcas.indexWhere((m) => m.id == id);
    if (index != -1) {
      final marca = _marcas[index];
      _marcas[index] = marca.copyWith(completada: true);
      notifyListeners();

      // Guardar en segundo plano
      _guardarCompletadoEnBackground(marca);
    }
  }

  Future<void> _guardarCompletadoEnBackground(Marca marca) async {
    try {
      final marcaCompletada = marca.copyWith(completada: true);
      await _db.updateMarca(marcaCompletada);
      await _registrarHistorial(
        TipoHistorial.completar,
        'Marca "${marca.titulo}" completada',
        marcaId: marca.id,
      );

      // Cancelar notificaciones (no esperar)
      _notificationService.cancelarNotificaciones(marca.id);
      _notificationService.mostrarNotificacionInmediata(
        '✅ Marca completada',
        marca.titulo,
      );
    } catch (e) {
      debugPrint('❌ Error al completar marca: $e');
      await cargarMarcas();
    }
  }

  Future<void> eliminarMarca(String id) async {
    // Actualizar UI inmediatamente
    final marca = _marcas.firstWhere((m) => m.id == id);
    _marcas.removeWhere((m) => m.id == id);
    notifyListeners();

    // Eliminar en segundo plano
    _eliminarEnBackground(id, marca.titulo);
  }

  Future<void> _eliminarEnBackground(String id, String titulo) async {
    try {
      await _db.deleteMarca(id);
      await _registrarHistorial(
        TipoHistorial.eliminar,
        'Marca "$titulo" eliminada',
        marcaId: id,
      );
      await _notificationService.cancelarNotificaciones(id);
    } catch (e) {
      debugPrint('❌ Error al eliminar marca: $e');
      await cargarMarcas();
    }
  }

  Future<void> toggleSubtarea(String marcaId, String subtareaId) async {
    final marca = await _db.getMarca(marcaId);
    if (marca == null) return;

    final subtareasActualizadas = marca.subtareas.map((s) {
      if (s.id == subtareaId) {
        return s.copyWith(completada: !s.completada);
      }
      return s;
    }).toList();

    await editarMarca(marca.copyWith(subtareas: subtareasActualizadas));
  }

  Future<void> _registrarHistorial(TipoHistorial tipo, String descripcion, {String? marcaId}) async {
    final registro = RegistroHistorial(
      id: const Uuid().v4(),
      tipo: tipo,
      fecha: DateTime.now(),
      descripcion: descripcion,
      marcaId: marcaId,
    );
    await _db.insertHistorial(registro);
  }
}