import 'package:flutter/material.dart';
import 'services/notification_service.dart';

class TestNotifications extends StatelessWidget {
  const TestNotifications({Key? key}) : super(key: key);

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
              child: const Text('Test Notificación Inmediata'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await NotificationService.instance.testNotificacionProgramada();
                
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Notificación programada para 10 segundos. Revisa la consola.'),
                      duration: Duration(seconds: 3),
                    ),
                  );
                }
              },
              child: const Text('Test en 10 segundos'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Sal de la app después de presionar el botón\ny espera 10 segundos',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}