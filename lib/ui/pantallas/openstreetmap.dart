import 'package:anda_tranqui/servicios/marcadores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_location_marker/flutter_map_location_marker.dart';
import 'package:latlong2/latlong.dart';
import '../widgets/boton_subir.dart';
import '../widgets/boton_filtros.dart';
import '../widgets/boton_busqueda.dart ';
import '../widgets/boton_centrar.dart';
import '../../servicios/api_service.dart';
import '../../servicios/log_etiquetas.dart';
import '../../servicios/ubicacion_service.dart';
import '../../servicios/rutas_service.dart';
import 'package:anda_tranqui/ui/widgets/seccion_sitio/seccion_dinamica.dart';

class OpenstreetmapScreen extends StatefulWidget {
  const OpenstreetmapScreen({super.key});

  @override
  State<OpenstreetmapScreen> createState() => _OpenstreetmapScreenState();
}

// Esta clase maneja el estado de la pantalla OpenstreetmapScreen
class _OpenstreetmapScreenState extends State<OpenstreetmapScreen> {
  final MapController _mapController = MapController();
  final UbicacionService _ubicacionService = UbicacionService();
  bool isLoading = true;
  LatLng? _currentLocation;
  LatLng? _destination;
  List<LatLng> _route = [];
  Map<String, dynamic>? _sitioSeleccionado;
  List<EtiquetaData>? _etiquetas;
  List<Map<String, dynamic>> _sitios = [];
  int? _tipoRutaDestino; // 1 = baño, 2 = agua potable
  late DraggableScrollableController _draggableController;
  double _sheetTopPadding = 30; // Espaciado superior inicial de los botones

  // Inicializa el estado de la pantalla
  @override
  void initState() {
    super.initState();

    _initializelocation();
    fetchSitios();

    _draggableController = DraggableScrollableController();

    _draggableController.addListener(() {
      setState(() {
        // Calcular el nuevo bottom dinámico según el tamaño del sheet
        _sheetTopPadding =
            MediaQuery.of(context).size.height * _draggableController.size + 10;
      });
    });
  }

  @override
  void dispose() {
    _draggableController.dispose();
    super.dispose();
  }

  // Obtiene los sitios mínimos(id, lon, lat y tipo) desde la API y los almacena en el estado
  Future<void> fetchSitios() async {
    final api = ApiService();
    try {
      final sitios = await api.obtenerSitiosMinimos();
      print('Sitios cargados: $_sitios');
      setState(() {
        _sitios = sitios;
        
      });
    } catch (e) {
      errorMessage('No se pudo obtener los sitios.');
    }
  }

  // Inicializa la ubicación actual del usuario y comienza a escuchar cambios en la ubicación
  Future<void> _initializelocation() async {
    final tienePermisos = await _ubicacionService.verificarPermisos();
    if (!tienePermisos) return;

    _ubicacionService.obtenerUbicacion().listen((locationData) {
      if (locationData.latitude != null && locationData.longitude != null) {
        setState(() {
          _currentLocation = LatLng(
            locationData.latitude!,
            locationData.longitude!,
          );
          isLoading = false;
        });
      }
    });
  }

  // Mueve el mapa a la ubicación actual del usuario
  Future<void> _userCurrentLocation() async {
    if (_currentLocation != null) {
      _mapController.move(_currentLocation!, 15.0);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo obtener la ubicación actual'),
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  //calcula la distancia entre las coordenadas pasadas (origen y destino)
  String calcularDistancia(LatLng origen, LatLng destino) {
      final Distance distance = const Distance();
      final metros = distance.as(LengthUnit.Meter, origen, destino);

      if (metros < 1000) {
        return '${metros.toStringAsFixed(0)} m';
      } else {
        final km = (metros / 1000).toStringAsFixed(2);
        return '$km km';
      }
    }
    
  //recupera la info de un sitio para pasarle a la sección
  Future<void> _cargarInfoSitioCompleta(
    int idSitio,
    double lat,
    double lng,
    int idTipoSitio, // Agregado para identificar el tipo de sitio
  ) async {
    final api = ApiService();
    final sitio = await api.obtenerInfoSitioPorId(idSitio);

    if (sitio != null) {
      final etiquetas = generarEtiquetas(
        gratis: sitio['gratis'] == 1,
        adaptable: sitio['adaptable'] == 1,
        limpiezaTexto: sitio['limpieza'] ?? 'Sin datos',
      );
      final distancia =
          (_currentLocation != null)
              ? calcularDistancia(_currentLocation!, LatLng(lat, lng))
              : 'Desconocida';

      setState(() {
        _sitioSeleccionado = {
          ...sitio,
          'latitud': lat,
          'longitud': lng,
          'distancia': distancia,
          'id_tipo_sitio':
              idTipoSitio, // Agregado para identificar el tipo de sitio
        };
        _etiquetas = etiquetas;
      });
    } else {
      errorMessage('No se pudo obtener la información del sitio.');
    }
  }

  

  Future<void> _fetchRoute() async {
    if (_currentLocation == null || _destination == null) return;

    try {
      final rutasService = RutasService();
      final ruta = await rutasService.obtenerRuta(
        _currentLocation!,
        _destination!,
      );
      setState(() {
        _route = ruta;
      });
    } catch (e) {
      errorMessage('Error al obtener la ruta');
    }
  }

  Color obtenerColorRuta(int? tipo) {
    switch (tipo) {
      case 1:
        return Color(0xFF187BA2); // 🚻 Baño
      case 2:
        return Color(0xFF7DAD93); // 💧 Agua
      default:
        return const Color.fromARGB(255, 243, 33, 79); // ✅ Color por defecto
    }
  }

  void errorMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          isLoading // Muestra un indicador de carga mientras se obtiene la ubicación
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
                mapController: _mapController, // Controlador del mapa
                options: MapOptions(
                  initialCenter:
                      _currentLocation ??
                      LatLng(
                        -32.8894,
                        -68.8458,
                      ), //empieza en ubicacion actual, si no encuentra en mendoza
                  initialZoom: 15.0,
                ),
                children: [
                  TileLayer(
                    //capa de tiles son como pixeles o algo
                    urlTemplate:
                        'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.anda_tranqui',
                  ),
                  CurrentLocationLayer(
                    // Capa que muestra la ubicación actual del usuario
                    style: LocationMarkerStyle(
                      marker: const DefaultLocationMarker(
                        //marcador, deberiamos ambiarlo porq es feo
                        child: Icon(
                          Icons.location_pin,
                          color: Color.fromARGB(255, 185, 214, 220),
                        ),
                      ),
                      markerSize: const Size(35, 35),
                      markerDirection:
                          MarkerDirection
                              .heading, // Orienta el marcador según la dirección del movimiento, wtf ni sabia q pasaba
                    ),
                  ),
                  MarkerLayer(
                    markers: generarMarcadores(
                      //llama a funcion que genera marcadores en nuestros sitios
                      sitios: _sitios,
                      onMarkerTap: (LatLng destino) {
                        setState(() {
                          _destination = destino;
                        });
                        _fetchRoute();
                      },
                      onTapSitio: (sitio) {
                        final int idSitio = sitio['id_sitio'];
                        final double lat = sitio['latitud'];
                        final double lng = sitio['longitud'];
                        final int idTipoSitio = sitio['id_tipo_sitio'];

                        setState(() {
                          _tipoRutaDestino = sitio['id_tipo_sitio'];
                        });

                        _cargarInfoSitioCompleta(
                          idSitio,
                          lat,
                          lng,
                          idTipoSitio,
                        );
                      },
                    ),
                  ),
                  if (_currentLocation != null &&
                      _destination != null &&
                      _route.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _route,
                          strokeWidth: 5.0,
                          color: obtenerColorRuta(_tipoRutaDestino),
                        ),
                      ],
                    ),
                ],
              ),
          Positioned(
            top: 40,
            left: 0,
            right: 0,
            child: Center(child: BotonFiltros()),
          ),
          Positioned(top: 100, right: 30, child: BotonBusqueda()),
          Positioned(
            bottom: _sheetTopPadding,
            left: 30,
            right: 30,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                BotonCentrar(onPressed: _userCurrentLocation),
                BotonSubir(ubicacion: _currentLocation),
              ],
            ),
          ),

          if (_sitioSeleccionado != null)
            DraggableScrollableSheet(
              controller: _draggableController,
              initialChildSize: 0.25,
              minChildSize: 0.1,
              maxChildSize: 0.85,
              builder: (context, scrollController) {
                return SitioSheet(
                  sitio: _sitioSeleccionado!,
                  etiquetas: _etiquetas ?? [],
                  scrollController: scrollController,
                  currentLocation: _currentLocation,
                );
              },
            ),
        ],
      ),
    );
  }
}
