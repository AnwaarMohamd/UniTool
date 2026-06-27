import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:remixicon/remixicon.dart';

import '../cubit/add_item_cubit.dart';

class Step3LocationScreen extends StatefulWidget {
  const Step3LocationScreen({super.key, required this.cubit});

  final AddItemCubit cubit;

  @override
  State<Step3LocationScreen> createState() => _Step3LocationScreenState();
}

class _Step3LocationScreenState extends State<Step3LocationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _locationController;
  DateTime? selectedDate;
  LatLng? _selectedLatLng;
  final MapController _mapController = MapController();
  final Set<Marker> _markers = {};
  Timer? _searchTimer;
  List<_PlaceSuggestion> _suggestions = [];
  bool _isSearching = false;
  bool _hasSearchError = false;
  String? _searchErrorMessage;

  @override
  void initState() {
    super.initState();
    _locationController = TextEditingController(
      text: widget.cubit.itemData.location,
    );
    selectedDate = widget.cubit.itemData.availabilityDate;
    final lat = widget.cubit.itemData.latitude;
    final lng = widget.cubit.itemData.longitude;
    if (lat != null && lng != null) {
      _selectedLatLng = LatLng(lat, lng);
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _locationController.removeListener(_onLocationTextChanged);
    _locationController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _saveStep() {
    final date = selectedDate;
    if (date == null) return;
    widget.cubit.updateStep3(
      availabilityDate: date,
      location: _locationController.text,
      latitude: _selectedLatLng?.latitude,
      longitude: _selectedLatLng?.longitude,
    );
  }

  void _onLocationTextChanged() {
    final query = _locationController.text.trim();
    if (query.isEmpty) {
      _searchTimer?.cancel();
      setState(() {
        _suggestions = [];
        _isSearching = false;
        _hasSearchError = false;
        _searchErrorMessage = null;
      });
      return;
    }

    _searchTimer?.cancel();
    setState(() => _isSearching = true);
    _searchTimer = Timer(const Duration(milliseconds: 400), () async {
      await _fetchSuggestions(query);
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    setState(() {
      _isSearching = true;
      _hasSearchError = false;
      _searchErrorMessage = null;
    });

    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        {
          'q': query,
          'format': 'json',
          'addressdetails': '1',
          'limit': '5',
        },
      );

      final response = await http.get(
        uri,
        headers: const {
          'Accept': 'application/json',
          'User-Agent': 'UniTool/1.0 (contact@unitool.app)',
        },
      );

      final data = json.decode(response.body) as List<dynamic>;
      final suggestions = <_PlaceSuggestion>[];

      for (final item in data) {
        final map = item as Map<String, dynamic>;
        final name = map['display_name'] as String? ?? '';
        if (name.isEmpty) continue;
        final lat = double.tryParse(map['lat']?.toString() ?? '');
        final lon = double.tryParse(map['lon']?.toString() ?? '');
        if (lat == null || lon == null) continue;

        suggestions.add(_PlaceSuggestion(
          name: name,
          lat: lat,
          lon: lon,
        ));
      }

      if (!mounted) return;
      setState(() {
        _suggestions = suggestions;
        _isSearching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _hasSearchError = true;
        _searchErrorMessage =
            'Search failed. Please check your connection and try again.';
      });
    }
  }

  Future<void> _applySuggestion(_PlaceSuggestion suggestion) async {
    _searchTimer?.cancel();
    setState(() {
      _selectedLatLng = LatLng(suggestion.lat, suggestion.lon);
      _suggestions = [];
      _hasSearchError = false;
      _searchErrorMessage = null;
      _isSearching = false;
      _markers.clear();
      _markers.add(
        Marker(
          point: _selectedLatLng!,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.location_on,
            color: Colors.red,
            size: 40,
          ),
        ),
      );
    });

    _locationController.value = TextEditingValue(
      text: suggestion.name,
      selection: TextSelection.fromPosition(
        TextPosition(offset: suggestion.name.length),
      ),
    );

    await _mapController.move(_selectedLatLng!, 15);
    widget.cubit.setLocation(
      locationName: suggestion.name,
      latitude: suggestion.lat,
      longitude: suggestion.lon,
    );
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) async {
    setState(() {
      _selectedLatLng = point;
      _suggestions = [];
      _hasSearchError = false;
      _searchErrorMessage = null;
      _markers.clear();
      _markers.add(
        Marker(
          point: point,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.location_on,
            color: Colors.red,
            size: 40,
          ),
        ),
      );
    });

    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/reverse',
        {
          'lat': point.latitude.toString(),
          'lon': point.longitude.toString(),
          'format': 'json',
        },
      );

      final response = await http.get(
        uri,
        headers: const {
          'Accept': 'application/json',
          'User-Agent': 'UniTool/1.0 (contact@unitool.app)',
        },
      );

      final data = json.decode(response.body) as Map<String, dynamic>?;
      final displayName = data?['display_name'] as String?;

      if (!mounted) return;

      if (displayName != null && displayName.isNotEmpty) {
        _locationController.value = TextEditingValue(
          text: displayName,
          selection: TextSelection.fromPosition(
            TextPosition(offset: displayName.length),
          ),
        );
      }

      widget.cubit.setLocation(
        locationName: _locationController.text,
        latitude: point.latitude,
        longitude: point.longitude,
      );
    } catch (e) {
      widget.cubit.setLocation(
        locationName: _locationController.text,
        latitude: point.latitude,
        longitude: point.longitude,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AddItemCubit>().state is AddItemLoading;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F6F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Remix.shield_check_line, color: Color(0xFF1DA5A6)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Fill in availability and pickup location to list your tool.',
                      style: TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Remix.map_pin_line, color: Color(0xFF1DA5A6)),
                        SizedBox(width: 8),
                        Text(
                          'Availability & Location',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Available From *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      key: ValueKey(selectedDate?.toIso8601String() ?? 'empty'),
                      readOnly: true,
                      enabled: !isLoading,
                      initialValue: selectedDate == null
                          ? ''
                          : _formatDate(selectedDate!),
                      decoration: _inputDecoration(
                        hintText: 'Choose availability date',
                        suffixIcon: const Icon(
                          Remix.calendar_event_line,
                          size: 18,
                        ),
                      ),
                      validator: (_) {
                        final date = selectedDate;
                        if (date == null) {
                          return 'Availability date is required.';
                        }
                        final today = DateTime.now();
                        final todayOnly = DateTime(
                          today.year,
                          today.month,
                          today.day,
                        );
                        final selectedOnly = DateTime(
                          date.year,
                          date.month,
                          date.day,
                        );
                        if (selectedOnly.isBefore(todayOnly)) {
                          return 'Availability date cannot be before today.';
                        }
                        return null;
                      },
                      onTap: () async {
                        final now = DateTime.now();
                        final today = DateTime(now.year, now.month, now.day);
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? today,
                          firstDate: today,
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                          _formKey.currentState?.validate();
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pickup Location *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _locationController,
                      enabled: !isLoading,
                      textInputAction: TextInputAction.done,
                      decoration: _inputDecoration(
                        hintText: 'e.g., Main Campus, Building 5',
                        prefixIcon: const Icon(
                          Remix.map_pin_line,
                          size: 18,
                          color: Colors.grey,
                        ),
                        suffixIcon: _isSearching
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      onChanged: (_) => _onLocationTextChanged(),
                      validator: (value) {
                        final location = value?.trim() ?? '';
                        if (location.isEmpty) return 'Location is required.';
                        if (location.length < 3) {
                          return 'Location must be at least 3 characters.';
                        }
                        return null;
                      },
                    ),
                    if (_suggestions.isNotEmpty)
                      Container(
                        constraints: const BoxConstraints(maxHeight: 180),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ListView.builder(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: _suggestions.length,
                          itemBuilder: (context, index) {
                            final item = _suggestions[index];
                            return InkWell(
                              onTap: () => _applySuggestion(item),
                              child: Container(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 16, 12),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: Colors.black12),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Remix.map_pin_line,
                                      size: 18,
                                      color: Color(0xFF135A5B),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    if (_hasSearchError && _searchErrorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Remix.error_warning_line,
                              size: 16,
                              color: Colors.redAccent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _searchErrorMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: 16 / 7,
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _selectedLatLng ??
                                const LatLng(30.0444, 31.2357),
                            initialZoom: 13,
                            onTap: _onMapTap,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.unitool.app',
                            ),
                            if (_selectedLatLng != null)
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    width: 40,
                                    height: 40,
                                    point: _selectedLatLng!,
                                    child: const Icon(
                                      Icons.location_on,
                                      color: Colors.red,
                                      size: 40,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          _selectedLatLng != null
                              ? Remix.map_pin_fill
                              : Remix.information_line,
                          color: _selectedLatLng != null
                              ? Colors.red
                              : Colors.grey,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _selectedLatLng != null
                                ? 'Location selected. You can tap the map to change it.'
                                : 'Tap the map to set the pickup location.',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            if (_formKey.currentState?.validate() ?? false) {
                              _saveStep();
                            }
                            widget.cubit.changePage(1);
                          },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xFF1DA5A6)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Back',
                      style: TextStyle(color: Color(0xFF1DA5A6)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            final isValid =
                                _formKey.currentState?.validate() ?? false;
                            if (!isValid) return;

                            _saveStep();
                            widget.cubit.submitListing();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1DA5A6),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'List This Item',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      fillColor: const Color(0xFFF4F8F8),
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      errorMaxLines: 2,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }
}

class _PlaceSuggestion {
  _PlaceSuggestion({
    required this.name,
    required this.lat,
    required this.lon,
  });

  final String name;
  final double lat;
  final double lon;
}
