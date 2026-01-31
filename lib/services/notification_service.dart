import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/models.dart';
import 'database_service.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  NotificationService._init();

 Future<void> initialize() async {
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);

  await _notifications.initialize(
    initSettings,
    onDidReceiveNotificationResponse: _onNotificationTap,
  );

  // Solicitar permisos para Android 13+
  final androidImplementation = _notifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  
  if (androidImplementation != null) {
    // Permiso de notificaciones
    await androidImplementation.requestNotificationsPermission();
    
    // Permiso de alarmas exactas (CRÍTICO para notificaciones programadas)
    final exactAlarmsGranted = await androidImplementation.requestExactAlarmsPermission();
    print('🔔 Permiso de alarmas exactas: $exactAlarmsGranted');
  }
  
  //print('✅ Servicio de notificaciones inicializado');
}

  void _onNotificationTap(NotificationResponse response) {
    // Manejar cuando el usuario toca la notificación
    // Aquí podrías navegar a la marca específica
  }

  // Programar notificaciones para una marca
 Future<void> programarNotificaciones(Marca marca, Categoria categoria) async {
  await cancelarNotificaciones(marca.id);

  if (marca.completada) {
    //print('⏭️ Marca ya completada, no se programan notificaciones');
    return;
  }

  final ahora = DateTime.now();
  final tiempoRestante = marca.fechaVencimiento.difference(ahora);

  //print('⏰ Tiempo restante: ${tiempoRestante.inMinutes} minutos');

  if (tiempoRestante.isNegative) {
    //print('❗ Marca vencida - programando recordatorios cada 30 min');
    await _programarRecordatorioVencido(marca, categoria);
    return;
  }

  // Usar configuración personalizada o de categoría
  final tipoRecordatorio = marca.usarConfigPersonalizada == true
      ? marca.tipoRecordatorioPersonal!
      : categoria.tipoRecordatorio;

  final intervaloMin = marca.usarConfigPersonalizada == true
      ? marca.intervaloMinutosPersonal!
      : categoria.intervaloMinutos;

  final minutosAntes = marca.usarConfigPersonalizada == true
      ? marca.minutosAntesPersonal!
      : categoria.minutosAntes;

  //print('📋 Tipo: $tipoRecordatorio, Intervalo: $intervaloMin min');

  switch (tipoRecordatorio) {
    case TipoRecordatorio.constantemente:
      //print('🔁 Programando recordatorios constantes cada $intervaloMin min');
      await _programarConstantemente(marca, categoria, intervaloMin);
      break;

    case TipoRecordatorio.unaVez:
      //print('1️⃣ Programando recordatorio único $minutosAntes min antes');
      await _programarUnaVez(marca, categoria, minutosAntes);
      break;

    case TipoRecordatorio.horaEspecifica:
      //print('🕐 Programando a hora específica');
      final horaEsp = marca.usarConfigPersonalizada == true
          ? marca.horaEspecificaPersonal
          : categoria.horaEspecifica;
      if (horaEsp != null) {
        await _programarHoraEspecifica(marca, categoria, horaEsp);
      }
      break;
  }

  // Siempre programar notificación en el momento exacto del vencimiento
  //print('⏰ Programando notificación de vencimiento');
  await _programarEnVencimiento(marca, categoria);
}

  // Recordatorios constantes (cada X minutos)
 Future<void> _programarConstantemente(Marca marca, Categoria categoria, int intervaloMin) async {
  final ahora = DateTime.now();
  int notificationId = marca.id.hashCode;

  DateTime siguienteRecordatorio = ahora.add(Duration(minutes: intervaloMin));

  int contador = 0;
  const limiteNotificaciones = 50; // Máximo 50 notificaciones por marca

  while (siguienteRecordatorio.isBefore(marca.fechaVencimiento) && contador < limiteNotificaciones) {
    await _mostrarNotificacion(
      notificationId++,
      'Recordatorio: ${marca.titulo}',
      _construirMensajeNotificacion(marca),
      siguienteRecordatorio,
    );

    siguienteRecordatorio = siguienteRecordatorio.add(Duration(minutes: intervaloMin));
    contador++;
  }
  
  //debugPrint('📊 Programadas $contador notificaciones para: ${marca.titulo}');
}

  // Recordatorio una sola vez (X minutos antes)
  Future<void> _programarUnaVez(Marca marca, Categoria categoria, int minutosAntes) async {
    final momentoNotificacion = marca.fechaVencimiento.subtract(Duration(minutes: minutosAntes));

    if (momentoNotificacion.isAfter(DateTime.now())) {
      await _mostrarNotificacion(
        marca.id.hashCode,
        'Recordatorio: ${marca.titulo}',
        _construirMensajeNotificacion(marca),
        momentoNotificacion,
      );
    }
  }

  // Recordatorio a hora específica
  Future<void> _programarHoraEspecifica(Marca marca, Categoria categoria, String horaEsp) async {
    try {
      final partes = horaEsp.split(':');
      final hora = int.parse(partes[0]);
      final minuto = int.parse(partes[1]);

      final fechaVenc = marca.fechaVencimiento;
      final momentoNotificacion = DateTime(
        fechaVenc.year,
        fechaVenc.month,
        fechaVenc.day,
        hora,
        minuto,
      );

      if (momentoNotificacion.isAfter(DateTime.now()) && 
          momentoNotificacion.isBefore(marca.fechaVencimiento)) {
        await _mostrarNotificacion(
          marca.id.hashCode,
          'Recordatorio: ${marca.titulo}',
          _construirMensajeNotificacion(marca),
          momentoNotificacion,
        );
      }
    } catch (e) {
      //print('Error al programar hora específica: $e');
    }
  }

  // Notificación en el momento exacto del vencimiento
  Future<void> _programarEnVencimiento(Marca marca, Categoria categoria) async {
    if (marca.fechaVencimiento.isAfter(DateTime.now())) {
      await _mostrarNotificacion(
        marca.id.hashCode + 999999,
        '⏰ Vencimiento: ${marca.titulo}',
        'Esta marca ha llegado a su fecha límite',
        marca.fechaVencimiento,
      );
    }
  }

  // Recordatorios para marcas vencidas (cada 30 min)
  Future<void> _programarRecordatorioVencido(Marca marca, Categoria categoria) async {
    final ahora = DateTime.now();
    int notificationId = marca.id.hashCode + 100000;

    // Programar los próximos 10 recordatorios (5 horas)
    for (int i = 1; i <= 10; i++) {
      final siguienteRecordatorio = ahora.add(Duration(minutes: 30 * i));
      
      await _mostrarNotificacion(
        notificationId++,
        '❗ Marca vencida: ${marca.titulo}',
        'Esta marca venció el ${_formatearFecha(marca.fechaVencimiento)}',
        siguienteRecordatorio,
      );
    }
  }Future<void> _mostrarNotificacion(
  int id,
  String titulo,
  String cuerpo,
  DateTime cuando,
) async {
  const androidDetails = AndroidNotificationDetails(
    'agenda_recordatorios',
    'Recordatorios',
    channelDescription: 'Notificaciones de recordatorios de marcas',
    importance: Importance.high,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
  );

  const detalles = NotificationDetails(android: androidDetails);

  try {
    final tzCuando = tz.TZDateTime.from(cuando, tz.local);
    
    //print('📅 Programando notificación #$id para: $tzCuando');
    
    await _notifications.zonedSchedule(
      id,
      titulo,
      cuerpo,
      tzCuando,
      detalles,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
    
    //print('✅ Notificación #$id programada exitosamente');
  } catch (e) {
    //print('❌ Error al programar notificación #$id: $e');
  }
}
  // Mostrar notificación inmediata
  Future<void> mostrarNotificacionInmediata(String titulo, String cuerpo) async {
    const androidDetails = AndroidNotificationDetails(
      'agenda_inmediatas',
      'Notificaciones inmediatas',
      channelDescription: 'Notificaciones inmediatas de la agenda',
      importance: Importance.high,
      priority: Priority.high,
    );

    const detalles = NotificationDetails(android: androidDetails);

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      titulo,
      cuerpo,
      detalles,
    );
  }

  // Cancelar todas las notificaciones de una marca
  Future<void> cancelarNotificaciones(String marcaId) async {
    final baseId = marcaId.hashCode;
    
    // Cancelar notificaciones regulares
    for (int i = 0; i < 100; i++) {
      await _notifications.cancel(baseId + i);
    }
    
    // Cancelar notificaciones de vencimiento
    await _notifications.cancel(baseId + 999999);
    
    // Cancelar notificaciones de vencido
    for (int i = 0; i < 10; i++) {
      await _notifications.cancel(baseId + 100000 + i);
    }
  }

  Future<void> reprogramarTodasLasNotificaciones() async {
  final db = DatabaseService.instance;
  final marcas = await db.getMarcas(soloActivas: true);
  
  final ahora = DateTime.now();
  int reprogramadas = 0;
  
  for (var marca in marcas) {
    // Solo reprogramar marcas que vencen en los próximos 7 días
    final diasRestantes = marca.fechaVencimiento.difference(ahora).inDays;
    
    if (diasRestantes <= 7 && diasRestantes >= -1) {
      final categoria = await db.getCategoria(marca.categoriaId);
      if (categoria != null) {
        await programarNotificaciones(marca, categoria);
        reprogramadas++;
      }
    }
  }
  
  //debugPrint('✅ Reprogramadas $reprogramadas notificaciones');
}
  String _construirMensajeNotificacion(Marca marca) {
    final tiempoRestante = marca.fechaVencimiento.difference(DateTime.now());
    String mensaje = '';

    if (tiempoRestante.inDays > 0) {
      mensaje = 'Vence en ${tiempoRestante.inDays} día(s)';
    } else if (tiempoRestante.inHours > 0) {
      mensaje = 'Vence en ${tiempoRestante.inHours} hora(s)';
    } else if (tiempoRestante.inMinutes > 0) {
      mensaje = 'Vence en ${tiempoRestante.inMinutes} minuto(s)';
    }

    if (marca.subtareas.isNotEmpty) {
      final pendientes = marca.subtareas.where((s) => !s.completada).length;
      if (pendientes > 0) {
        mensaje += ' • $pendientes subtarea(s) pendiente(s)';
      }
    }

    return mensaje;
  }

  String _formatearFecha(DateTime fecha) {
    return '${fecha.day}/${fecha.month}/${fecha.year} ${fecha.hour}:${fecha.minute.toString().padLeft(2, '0')}';
  }
  // Función de prueba para notificaciones programadas
Future<void> testNotificacionProgramada() async {
  final ahora = DateTime.now();
  final en10Seg = ahora.add(const Duration(seconds: 10));
  
  //print('🧪 Programando notificación de prueba para: $en10Seg');
  
  await _mostrarNotificacion(
    99999,
    'Test Programado',
    'Esta notificación debería aparecer en 10 segundos',
    en10Seg,
  );
}
}