import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';

class TemperaturePage extends StatefulWidget {
  const TemperaturePage({super.key});
  @override
  State<StatefulWidget> createState() => _TemperaturePageState();
}

class _TemperaturePageState extends State<TemperaturePage> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController latCtrl = TextEditingController();
  final TextEditingController lonCtrl = TextEditingController();

  double? temperatura;
  String status = '';
  static const double defaultTemp = 17.0;

  @override
  void dispose() {
    latCtrl.dispose();
    lonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Consultar Temperatura')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(children: [
            obtenerCampoLatitud(),
            obtenerCampoLongitud(),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: obtenerBotonGPS()),
              const SizedBox(width: 8),
              Expanded(child: obtenerBotonConsultar())
            ]),
            const SizedBox(height: 12),
            if (status.isNotEmpty) Text(status, style: const TextStyle(fontStyle: FontStyle.italic)),
            const SizedBox(height: 12),
            Text(
              temperatura == null ? 'Temperatura: -' : 'Temperatura: ${temperatura!.toStringAsFixed(1)} °C',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            )
          ]),
        ),
      ),
    );
  }

  obtenerCampoLatitud() {
    return TextFormField(
      controller: latCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
      decoration: const InputDecoration(labelText: 'Latitud'),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Ingrese latitud';
        if (double.tryParse(v.replaceAll(',', '.')) == null) return 'Latitud inválida';
        return null;
      },
    );
  }

  obtenerCampoLongitud() {
    return TextFormField(
      controller: lonCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
      decoration: const InputDecoration(labelText: 'Longitud'),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Ingrese longitud';
        if (double.tryParse(v.replaceAll(',', '.')) == null) return 'Longitud inválida';
        return null;
      },
    );
  }

  obtenerBotonGPS() {
    return ElevatedButton.icon(
      icon: const Icon(Icons.my_location),
      label: const Text('Obtener GPS'),
      onPressed: _obtenerGPS,
    );
  }

  obtenerBotonConsultar() {
    return ElevatedButton.icon(
      icon: const Icon(Icons.cloud),
      label: const Text('Consultar'),
      onPressed: _consultar,
    );
  }

  Future<void> _obtenerGPS() async {
    setState(() => status = 'Solicitando GPS...');
    try {
      LocationPermission p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        setState(() => status = 'Permiso denegado. Ingrese coordenadas manualmente.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.best);
      latCtrl.text = pos.latitude.toString();
      lonCtrl.text = pos.longitude.toString();
      setState(() => status = 'GPS obtenido.');
    } catch (e) {
      setState(() => status = 'Error GPS: $e');
    }
  }

  Future<bool> _tieneRed() async {
    try {
      final c = await Connectivity().checkConnectivity();
      if (c == ConnectivityResult.none) return false;
      final res = await InternetAddress.lookup('example.com');
      return res.isNotEmpty && res.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _consultar() async {
    if (!formKey.currentState!.validate()) return;
    setState(() { status = 'Verificando conectividad...'; temperatura = null; });

    if (!await _tieneRed()) {
      setState(() { temperatura = defaultTemp; status = 'Sin conexión: usando $defaultTemp °C'; });
      return;
    }

    setState(() => status = 'Consultando API...');
    final lat = latCtrl.text.trim().replaceAll(',', '.');
    final lon = lonCtrl.text.trim().replaceAll(',', '.');
    final uri = Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature');

    try {
      final resp = await http.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) throw Exception('status ${resp.statusCode}');
      final Map<String, dynamic> data = json.decode(resp.body);
      double? t;
      if (data.containsKey('current') && data['current'] is Map && data['current']['temperature'] != null) {
        final val = data['current']['temperature'];
        if (val is num) t = val.toDouble();
      }
      if (t == null) { setState(() { temperatura = defaultTemp; status = 'Respuesta inesperada: usando $defaultTemp °C'; }); return; }
      setState(() { temperatura = t; status = 'Temperatura obtenida.'; });
    } on SocketException {
      setState(() { temperatura = defaultTemp; status = 'Sin conexión (Socket): usando $defaultTemp °C'; });
    } catch (e) {
      setState(() { temperatura = defaultTemp; status = 'Error API: $e — usando $defaultTemp °C'; });
    }
  }
}
