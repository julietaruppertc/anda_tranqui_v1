import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:5000/anda_tranqui';
  static const String baseVistaUrl = 'http://10.0.2.2:5000/anda_tranqui/vistas';

  Future<void> getDatos() async {
    var url = Uri.parse('http://10.0.2.2:5000/anda_tranqui'); 
    var response = await http.get(url);

    if (response.statusCode == 200) {
      print('Respuesta: ${response.body}');
    } else {
      print('Error: ${response.statusCode}');
    }
  }

  Future<void> subirSitio(Map<String, dynamic> datosSitio) async {
  try {
    final urlCrearSitio = Uri.parse('$baseUrl/sitios/');
    print('POST a URL crear sitio: $urlCrearSitio');

    //crear sitio base
    final sitioRes = await http.post(
      
      Uri.parse('$baseUrl/sitios/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id_tipo_sitio': datosSitio['id_tipo_sitio'],
        'nombre': datosSitio['nombre'],
        'latitud': datosSitio['latitud'],
        'longitud': datosSitio['longitud'],
        'estado': 'A',
      }),
    );
    print('Crear sitio: status ${sitioRes.statusCode}, body: ${sitioRes.body}');
    if (sitioRes.statusCode != 201) throw Exception('Error al crear sitio');

    print('Status sitioRes: ${sitioRes.statusCode}, body: ${sitioRes.body}');
    final idSitio = jsonDecode(sitioRes.body)['id_sitio'];
    print('ID del sitio creado: $idSitio');

    final urlCrearHorario = Uri.parse('$baseUrl/horario_semanal/');
    print('POST a URL crear sitio: $urlCrearHorario');
    // horario semanal
    final horarios = datosSitio['horarios']; 
    final horarioBody = {
      'id_sitio': idSitio,
      'lunes_inicio': horarios['lunes_inicio'],
      'lunes_fin': horarios['lunes_fin'],
      'martes_inicio': horarios['martes_inicio'],
      'martes_fin': horarios['martes_fin'],
      'miercoles_inicio': horarios['miercoles_inicio'],
      'miercoles_fin': horarios['miercoles_fin'],
      'jueves_inicio': horarios['jueves_inicio'],
      'jueves_fin': horarios['jueves_fin'],
      'viernes_inicio': horarios['viernes_inicio'],
      'viernes_fin': horarios['viernes_fin'],
      'sabado_inicio': horarios['sabado_inicio'],
      'sabado_fin': horarios['sabado_fin'],
      'domingo_inicio': horarios['domingo_inicio'],
      'domingo_fin': horarios['domingo_fin'],
    };
    
    print('Datos a enviar para horario: ${jsonEncode(horarioBody)}');

    final horarioRes = await http.post(
      Uri.parse('$baseUrl/horario_semanal/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(horarioBody),
    );

    print('Respuesta al enviar horario: status ${horarioRes.statusCode}, body: ${horarioRes.body}');
    if (horarioRes.statusCode != 201) throw Exception('Error al cargar horarios');
    final idHorario = jsonDecode(horarioRes.body)['id_horario_semanal'];


    final urlCrearInfoSitio = Uri.parse('$baseUrl/info_sitios/');
    print('POST a URL crear sitio: $urlCrearInfoSitio');
    // info del sitio
    final infoRes = await http.post(
      Uri.parse('$baseUrl/info_sitios/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id_sitio': idSitio,
        'id_horario_semanal': idHorario,
        'descripcion': datosSitio['detalle'],
        'gratis': datosSitio['es_gratis'],
        'adaptable': datosSitio['es_adaptado'],
        'precio': datosSitio['precio'],
        'id_limpieza': datosSitio['limpieza'],
        'id_tipo_lugar': datosSitio['id_tipo_lugar'],
        'id_metodo': datosSitio['metodos_pago'].isNotEmpty
            ? datosSitio['metodos_pago'][0] 
            : null,
      }),
    );

    if (infoRes.statusCode != 201) throw Exception('Error al cargar info sitio');

    print('Sitio creado correctamente');

  } catch (e) {
    print('Error al subir sitio: $e');
  }
}

  Future<List<Map<String, dynamic>>> obtenerSitiosMinimos() async {
    final url = Uri.parse('$baseUrl/sitios/');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);

      // Filtramos solo sitios activos y extraemos los datos mínimos
      return data
          .where((sitio) => sitio['estado'] == 'A')
          .map<Map<String, dynamic>>((sitio) => {
                'id_sitio': sitio['id_sitio'],
                'latitud': double.tryParse(sitio['latitud'].toString()) ?? 0.0,
                'longitud': double.tryParse(sitio['longitud'].toString()) ?? 0.0,
                'id_tipo_sitio': sitio['id_tipo_sitio'],
              })
          .toList();
    } else {
      print('Error al obtener sitios: ${response.statusCode}');
      return [];
    }
  }

  Future<Map<String, dynamic>?> obtenerInfoSitioPorId(int idSitio) async {
    final url = Uri.parse('$baseVistaUrl/$idSitio');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      return data;
    } else {
      print('Error al obtener info completa del sitio $idSitio: ${response.statusCode}');
      return null;
    }
  }

  Future<void> subirCalificacionConImagenes({
    required int idSitio,
    required int estrellas,
    required List<File> imagenes,
  }) async {
    final calificacionResponse = await http.post(
      Uri.parse('$baseUrl/calificaciones/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id_sitio': idSitio,
        'estrellas': estrellas,
      }),
    );

    if (calificacionResponse.statusCode != 201) {
      throw Exception('Error al guardar calificación: ${calificacionResponse.body}');
    }

    //ahora carga las imagenes CARGA DIFERENTE POR CADA IMAGEN
    for (final imagen in imagenes) {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/imagenes/'),
      );
      request.fields['id_sitio'] = idSitio.toString();
      request.files.add(await http.MultipartFile.fromPath('imagen', imagen.path));

      final response = await request.send();
      if (response.statusCode != 201) {
        final error = await response.stream.bytesToString();
        throw Exception('Error al subir una imagen: $error');
      }
    }
  }

  Future<void> subirSugerencia(Map<String, dynamic> sugerencia) async {
    final url = Uri.parse('$baseUrl/sugerencias/'); 

    final response = await http.post(
      url,
      headers: {
        HttpHeaders.contentTypeHeader: 'application/json',
      },
      body: jsonEncode(sugerencia),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al subir sugerencia: ${response.body}');
    }
  }

}