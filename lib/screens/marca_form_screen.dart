import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../providers/providers.dart';

class MarcaFormScreen extends StatefulWidget {
  final Marca? marca;

  const MarcaFormScreen({Key? key, this.marca}) : super(key: key);

  @override
  State<MarcaFormScreen> createState() => _MarcaFormScreenState();
}

class _MarcaFormScreenState extends State<MarcaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _tituloController;
  late TextEditingController _descripcionController;
  late DateTime _fechaVencimiento;
  late TimeOfDay _horaVencimiento;
  String? _categoriaId;
  Prioridad _prioridad = Prioridad.media;
  List<Subtarea> _subtareas = [];
  
  // Config personalizada
  bool _usarConfigPersonalizada = false;
  TipoRecordatorio _tipoRecordatorio = TipoRecordatorio.constantemente;
  int _intervaloMinutos = 30;
  String _horaEspecifica = '10:00';
  int _minutosAntes = 10;

  @override
  void initState() {
    super.initState();
    _tituloController = TextEditingController(text: widget.marca?.titulo ?? '');
    _descripcionController = TextEditingController(text: widget.marca?.descripcion ?? '');
    
    if (widget.marca != null) {
      _fechaVencimiento = widget.marca!.fechaVencimiento;
      _horaVencimiento = TimeOfDay.fromDateTime(_fechaVencimiento);
      _categoriaId = widget.marca!.categoriaId;
      _prioridad = widget.marca!.prioridad;
      _subtareas = List.from(widget.marca!.subtareas);
      _usarConfigPersonalizada = widget.marca!.usarConfigPersonalizada ?? false;
      
      if (_usarConfigPersonalizada) {
        _tipoRecordatorio = widget.marca!.tipoRecordatorioPersonal!;
        _intervaloMinutos = widget.marca!.intervaloMinutosPersonal!;
        _horaEspecifica = widget.marca!.horaEspecificaPersonal ?? '10:00';
        _minutosAntes = widget.marca!.minutosAntesPersonal!;
      }
    } else {
      _fechaVencimiento = DateTime.now().add(const Duration(days: 1));
      _horaVencimiento = const TimeOfDay(hour: 12, minute: 0);
    }
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.marca == null ? 'Nueva Marca' : 'Editar Marca'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _guardarMarca,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Título
            TextFormField(
              controller: _tituloController,
              decoration: const InputDecoration(
                labelText: 'Título',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'El título es requerido';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Descripción
            TextFormField(
              controller: _descripcionController,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            // Categoría
            Consumer<CategoriaProvider>(
              builder: (context, provider, _) {
                if (provider.categorias.isEmpty) {
                  return const SizedBox.shrink();
                }

                _categoriaId ??= provider.categorias.first.id;

                return DropdownButtonFormField<String>(
                  value: _categoriaId,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: provider.categorias.map((cat) {
                    return DropdownMenuItem(
                      value: cat.id,
                      child: Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: cat.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(cat.nombre),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _categoriaId = value;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 16),

            // Fecha y Hora
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    title: const Text('Fecha'),
                    subtitle: Text(DateFormat('dd/MM/yyyy').format(_fechaVencimiento)),
                    leading: const Icon(Icons.calendar_today),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    onTap: () async {
                      final fecha = await showDatePicker(
                        context: context,
                        initialDate: _fechaVencimiento,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                      );
                      if (fecha != null) {
                        setState(() {
                          _fechaVencimiento = DateTime(
                            fecha.year,
                            fecha.month,
                            fecha.day,
                            _horaVencimiento.hour,
                            _horaVencimiento.minute,
                          );
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ListTile(
                    title: const Text('Hora'),
                    subtitle: Text(_horaVencimiento.format(context)),
                    leading: const Icon(Icons.access_time),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    onTap: () async {
                      final hora = await showTimePicker(
                        context: context,
                        initialTime: _horaVencimiento,
                      );
                      if (hora != null) {
                        setState(() {
                          _horaVencimiento = hora;
                          _fechaVencimiento = DateTime(
                            _fechaVencimiento.year,
                            _fechaVencimiento.month,
                            _fechaVencimiento.day,
                            hora.hour,
                            hora.minute,
                          );
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Prioridad
            SegmentedButton<Prioridad>(
              segments: const [
                ButtonSegment(
                  value: Prioridad.baja,
                  label: Text('Baja'),
                  icon: Icon(Icons.low_priority),
                ),
                ButtonSegment(
                  value: Prioridad.media,
                  label: Text('Media'),
                  icon: Icon(Icons.remove),
                ),
                ButtonSegment(
                  value: Prioridad.alta,
                  label: Text('Alta'),
                  icon: Icon(Icons.priority_high),
                ),
              ],
              selected: {_prioridad},
              onSelectionChanged: (Set<Prioridad> newSelection) {
                setState(() {
                  _prioridad = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 24),

            // Configuración personalizada de recordatorios
            _buildConfiguracionRecordatorios(),
            const SizedBox(height: 24),

            // Subtareas
            _buildSubtareas(),
          ],
        ),
      ),
    );
  }

  Widget _buildConfiguracionRecordatorios() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active),
                const SizedBox(width: 8),
                Text(
                  'Configuración de Recordatorios',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Personalizar para esta marca'),
              subtitle: const Text('Sobreescribe la configuración de la categoría'),
              value: _usarConfigPersonalizada,
              onChanged: (value) {
                setState(() {
                  _usarConfigPersonalizada = value;
                });
              },
            ),
            if (_usarConfigPersonalizada) ...[
              const Divider(),
              SegmentedButton<TipoRecordatorio>(
                segments: const [
                  ButtonSegment(
                    value: TipoRecordatorio.constantemente,
                    label: Text('Constante'),
                  ),
                  ButtonSegment(
                    value: TipoRecordatorio.unaVez,
                    label: Text('Una vez'),
                  ),
                  ButtonSegment(
                    value: TipoRecordatorio.horaEspecifica,
                    label: Text('Hora'),
                  ),
                ],
                selected: {_tipoRecordatorio},
                onSelectionChanged: (Set<TipoRecordatorio> newSelection) {
                  setState(() {
                    _tipoRecordatorio = newSelection.first;
                  });
                },
              ),
              const SizedBox(height: 16),
              if (_tipoRecordatorio == TipoRecordatorio.constantemente)
                TextFormField(
                  initialValue: _intervaloMinutos.toString(),
                  decoration: const InputDecoration(
                    labelText: 'Intervalo (minutos)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    _intervaloMinutos = int.tryParse(value) ?? 30;
                  },
                ),
              if (_tipoRecordatorio == TipoRecordatorio.unaVez)
                TextFormField(
                  initialValue: _minutosAntes.toString(),
                  decoration: const InputDecoration(
                    labelText: 'Minutos antes del vencimiento',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    _minutosAntes = int.tryParse(value) ?? 10;
                  },
                ),
              if (_tipoRecordatorio == TipoRecordatorio.horaEspecifica)
                ListTile(
                  title: const Text('Hora de recordatorio'),
                  subtitle: Text(_horaEspecifica),
                  leading: const Icon(Icons.schedule),
                  onTap: () async {
                    final partes = _horaEspecifica.split(':');
                    final hora = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: int.parse(partes[0]),
                        minute: int.parse(partes[1]),
                      ),
                    );
                    if (hora != null) {
                      setState(() {
                        _horaEspecifica = '${hora.hour}:${hora.minute.toString().padLeft(2, '0')}';
                      });
                    }
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSubtareas() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.checklist),
                    const SizedBox(width: 8),
                    Text(
                      'Subtareas',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _agregarSubtarea,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_subtareas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No hay subtareas'),
              )
            else
              ..._subtareas.asMap().entries.map((entry) {
                final index = entry.key;
                final subtarea = entry.value;
                return ListTile(
                  leading: Checkbox(
                    value: subtarea.completada,
                    onChanged: (value) {
                      setState(() {
                        _subtareas[index] = subtarea.copyWith(completada: value);
                      });
                    },
                  ),
                  title: Text(subtarea.titulo),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      setState(() {
                        _subtareas.removeAt(index);
                      });
                    },
                  ),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }

  Future<void> _agregarSubtarea() async {
    final controller = TextEditingController();
    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nueva Subtarea'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Título de la subtarea',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Agregar'),
          ),
        ],
      ),
    );

    if (resultado == true && controller.text.isNotEmpty) {
      setState(() {
        _subtareas.add(Subtarea(
          id: const Uuid().v4(),
          titulo: controller.text,
        ));
      });
    }
  }

  Future<void> _guardarMarca() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoriaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una categoría')),
      );
      return;
    }

    final provider = context.read<MarcaProvider>();

    if (widget.marca == null) {
      // Crear nueva marca
      await provider.agregarMarca(
        titulo: _tituloController.text,
        descripcion: _descripcionController.text.isEmpty ? null : _descripcionController.text,
        fechaVencimiento: _fechaVencimiento,
        categoriaId: _categoriaId!,
        prioridad: _prioridad,
        subtareas: _subtareas,
        usarConfigPersonalizada: _usarConfigPersonalizada,
        tipoRecordatorioPersonal: _usarConfigPersonalizada ? _tipoRecordatorio : null,
        intervaloMinutosPersonal: _usarConfigPersonalizada ? _intervaloMinutos : null,
        horaEspecificaPersonal: _usarConfigPersonalizada && _tipoRecordatorio == TipoRecordatorio.horaEspecifica
            ? _horaEspecifica
            : null,
        minutosAntesPersonal: _usarConfigPersonalizada ? _minutosAntes : null,
      );
    } else {
      // Editar marca existente
      await provider.editarMarca(
        widget.marca!.copyWith(
          titulo: _tituloController.text,
          descripcion: _descripcionController.text.isEmpty ? null : _descripcionController.text,
          fechaVencimiento: _fechaVencimiento,
          categoriaId: _categoriaId,
          prioridad: _prioridad,
          subtareas: _subtareas,
          usarConfigPersonalizada: _usarConfigPersonalizada,
          tipoRecordatorioPersonal: _usarConfigPersonalizada ? _tipoRecordatorio : null,
          intervaloMinutosPersonal: _usarConfigPersonalizada ? _intervaloMinutos : null,
          horaEspecificaPersonal: _usarConfigPersonalizada && _tipoRecordatorio == TipoRecordatorio.horaEspecifica
              ? _horaEspecifica
              : null,
          minutosAntesPersonal: _usarConfigPersonalizada ? _minutosAntes : null,
        ),
      );
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }
}