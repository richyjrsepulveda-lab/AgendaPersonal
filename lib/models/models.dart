import 'package:flutter/material.dart';

// Enumeraciones
enum Prioridad { baja, media, alta }

enum TipoRecordatorio {
  constantemente, // Cada X minutos
  unaVez, // X minutos/horas antes
  horaEspecifica, // A una hora específica antes del vencimiento
}

enum TipoHistorial {
  crear,
  editar,
  eliminar,
  completar,
  crearCategoria,
  editarCategoria,
  eliminarCategoria,
}

// Modelo de Categoría
class Categoria {
  final String id;
  final String nombre;
  final Color color;
  final TipoRecordatorio tipoRecordatorio;
  final int intervaloMinutos; // Para constantemente o una vez
  final String? horaEspecifica; // Para hora específica (HH:mm)
  final int minutosAntes; // Minutos antes del vencimiento

  Categoria({
    required this.id,
    required this.nombre,
    required this.color,
    this.tipoRecordatorio = TipoRecordatorio.constantemente,
    this.intervaloMinutos = 30,
    this.horaEspecifica,
    this.minutosAntes = 10,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'color': color.value,
      'tipoRecordatorio': tipoRecordatorio.index,
      'intervaloMinutos': intervaloMinutos,
      'horaEspecifica': horaEspecifica,
      'minutosAntes': minutosAntes,
    };
  }

  factory Categoria.fromMap(Map<String, dynamic> map) {
    return Categoria(
      id: map['id'],
      nombre: map['nombre'],
      color: Color(map['color']),
      tipoRecordatorio: TipoRecordatorio.values[map['tipoRecordatorio']],
      intervaloMinutos: map['intervaloMinutos'],
      horaEspecifica: map['horaEspecifica'],
      minutosAntes: map['minutosAntes'],
    );
  }

  Categoria copyWith({
    String? id,
    String? nombre,
    Color? color,
    TipoRecordatorio? tipoRecordatorio,
    int? intervaloMinutos,
    String? horaEspecifica,
    int? minutosAntes,
  }) {
    return Categoria(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      color: color ?? this.color,
      tipoRecordatorio: tipoRecordatorio ?? this.tipoRecordatorio,
      intervaloMinutos: intervaloMinutos ?? this.intervaloMinutos,
      horaEspecifica: horaEspecifica ?? this.horaEspecifica,
      minutosAntes: minutosAntes ?? this.minutosAntes,
    );
  }
}

// Modelo de Subtarea
class Subtarea {
  final String id;
  final String titulo;
  final bool completada;

  Subtarea({
    required this.id,
    required this.titulo,
    this.completada = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titulo': titulo,
      'completada': completada ? 1 : 0,
    };
  }

  factory Subtarea.fromMap(Map<String, dynamic> map) {
    return Subtarea(
      id: map['id'],
      titulo: map['titulo'],
      completada: map['completada'] == 1,
    );
  }

  Subtarea copyWith({
    String? id,
    String? titulo,
    bool? completada,
  }) {
    return Subtarea(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      completada: completada ?? this.completada,
    );
  }
}

// Modelo de Marca
class Marca {
  final String id;
  final String titulo;
  final String? descripcion;
  final DateTime fechaVencimiento;
  final String categoriaId;
  final Prioridad prioridad;
  final bool completada;
  final DateTime fechaCreacion;
  final List<Subtarea> subtareas;
  
  // Configuración personalizada de recordatorio (override de categoría)
  final bool? usarConfigPersonalizada;
  final TipoRecordatorio? tipoRecordatorioPersonal;
  final int? intervaloMinutosPersonal;
  final String? horaEspecificaPersonal;
  final int? minutosAntesPersonal;

  Marca({
    required this.id,
    required this.titulo,
    this.descripcion,
    required this.fechaVencimiento,
    required this.categoriaId,
    this.prioridad = Prioridad.media,
    this.completada = false,
    required this.fechaCreacion,
    this.subtareas = const [],
    this.usarConfigPersonalizada,
    this.tipoRecordatorioPersonal,
    this.intervaloMinutosPersonal,
    this.horaEspecificaPersonal,
    this.minutosAntesPersonal,
  });

  // Calcular prioridad automática basada en días restantes
  Prioridad calcularPrioridadAutomatica() {
    final diasRestantes = fechaVencimiento.difference(DateTime.now()).inDays;
    if (diasRestantes <= 1) return Prioridad.alta;
    if (diasRestantes == 2) return Prioridad.media;
    return Prioridad.baja;
  }

  // Obtener color de borde según urgencia
  Color getColorUrgencia() {
    final diasRestantes = fechaVencimiento.difference(DateTime.now()).inDays;
    if (diasRestantes <= 1) return Colors.red;
    if (diasRestantes == 2) return Colors.amber;
    return Colors.green;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titulo': titulo,
      'descripcion': descripcion,
      'fechaVencimiento': fechaVencimiento.toIso8601String(),
      'categoriaId': categoriaId,
      'prioridad': prioridad.index,
      'completada': completada ? 1 : 0,
      'fechaCreacion': fechaCreacion.toIso8601String(),
      'usarConfigPersonalizada': usarConfigPersonalizada == true ? 1 : 0,
      'tipoRecordatorioPersonal': tipoRecordatorioPersonal?.index,
      'intervaloMinutosPersonal': intervaloMinutosPersonal,
      'horaEspecificaPersonal': horaEspecificaPersonal,
      'minutosAntesPersonal': minutosAntesPersonal,
    };
  }

  factory Marca.fromMap(Map<String, dynamic> map) {
    return Marca(
      id: map['id'],
      titulo: map['titulo'],
      descripcion: map['descripcion'],
      fechaVencimiento: DateTime.parse(map['fechaVencimiento']),
      categoriaId: map['categoriaId'],
      prioridad: Prioridad.values[map['prioridad']],
      completada: map['completada'] == 1,
      fechaCreacion: DateTime.parse(map['fechaCreacion']),
      usarConfigPersonalizada: map['usarConfigPersonalizada'] == 1,
      tipoRecordatorioPersonal: map['tipoRecordatorioPersonal'] != null
          ? TipoRecordatorio.values[map['tipoRecordatorioPersonal']]
          : null,
      intervaloMinutosPersonal: map['intervaloMinutosPersonal'],
      horaEspecificaPersonal: map['horaEspecificaPersonal'],
      minutosAntesPersonal: map['minutosAntesPersonal'],
    );
  }

  Marca copyWith({
    String? id,
    String? titulo,
    String? descripcion,
    DateTime? fechaVencimiento,
    String? categoriaId,
    Prioridad? prioridad,
    bool? completada,
    DateTime? fechaCreacion,
    List<Subtarea>? subtareas,
    bool? usarConfigPersonalizada,
    TipoRecordatorio? tipoRecordatorioPersonal,
    int? intervaloMinutosPersonal,
    String? horaEspecificaPersonal,
    int? minutosAntesPersonal,
  }) {
    return Marca(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      fechaVencimiento: fechaVencimiento ?? this.fechaVencimiento,
      categoriaId: categoriaId ?? this.categoriaId,
      prioridad: prioridad ?? this.prioridad,
      completada: completada ?? this.completada,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      subtareas: subtareas ?? this.subtareas,
      usarConfigPersonalizada: usarConfigPersonalizada ?? this.usarConfigPersonalizada,
      tipoRecordatorioPersonal: tipoRecordatorioPersonal ?? this.tipoRecordatorioPersonal,
      intervaloMinutosPersonal: intervaloMinutosPersonal ?? this.intervaloMinutosPersonal,
      horaEspecificaPersonal: horaEspecificaPersonal ?? this.horaEspecificaPersonal,
      minutosAntesPersonal: minutosAntesPersonal ?? this.minutosAntesPersonal,
    );
  }
}

// Modelo de Historial
class RegistroHistorial {
  final String id;
  final TipoHistorial tipo;
  final DateTime fecha;
  final String descripcion;
  final String? marcaId;
  final String? categoriaId;

  RegistroHistorial({
    required this.id,
    required this.tipo,
    required this.fecha,
    required this.descripcion,
    this.marcaId,
    this.categoriaId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tipo': tipo.index,
      'fecha': fecha.toIso8601String(),
      'descripcion': descripcion,
      'marcaId': marcaId,
      'categoriaId': categoriaId,
    };
  }

  factory RegistroHistorial.fromMap(Map<String, dynamic> map) {
    return RegistroHistorial(
      id: map['id'],
      tipo: TipoHistorial.values[map['tipo']],
      fecha: DateTime.parse(map['fecha']),
      descripcion: map['descripcion'],
      marcaId: map['marcaId'],
      categoriaId: map['categoriaId'],
    );
  }
}