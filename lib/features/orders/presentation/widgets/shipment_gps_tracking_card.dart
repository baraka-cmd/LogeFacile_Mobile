import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/shipment_gps_tracking.dart';
import '../providers/order_provider.dart';

class ShipmentGpsTrackingCard extends StatefulWidget {
  final int orderId;
  final int shipmentId;
  final String shipmentStatus;

  const ShipmentGpsTrackingCard({
    super.key,
    required this.orderId,
    required this.shipmentId,
    required this.shipmentStatus,
  });

  @override
  State<ShipmentGpsTrackingCard> createState() =>
      _ShipmentGpsTrackingCardState();
}

class _ShipmentGpsTrackingCardState extends State<ShipmentGpsTrackingCard>
    with WidgetsBindingObserver {
  static const _fallbackRefreshIntervalSeconds = 30;

  ShipmentGpsTracking? _tracking;
  Timer? _timer;
  bool _loading = true;
  bool _requestInProgress = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_isLastMile) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    } else {
      _loading = false;
    }
  }

  @override
  void didUpdateWidget(covariant ShipmentGpsTrackingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shipmentStatus != widget.shipmentStatus) {
      _timer?.cancel();
      _timer = null;
      if (_isLastMile) {
        _load();
      } else {
        setState(() {
          _tracking = null;
          _error = null;
          _loading = false;
        });
      }
    }
  }

  bool get _isLastMile => widget.shipmentStatus == 'out_for_delivery';

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _load() async {
    if (!mounted ||
        !_isLastMile ||
        _requestInProgress ||
        _tracking?.gpsState == 'terminal') {
      return;
    }
    _requestInProgress = true;
    setState(() {
      _loading = _tracking == null;
      _error = null;
    });

    try {
      final tracking = await context
          .read<OrderProvider>()
          .getShipmentGpsTracking(
            orderId: widget.orderId,
            shipmentId: widget.shipmentId,
          );
      if (!mounted) return;
      setState(() {
        _tracking = tracking;
        _loading = false;
      });
      if (tracking.shouldRefresh) {
        _scheduleRefresh(tracking.refreshIntervalSeconds);
      } else {
        _cancelRefresh();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Suivi GPS temporairement indisponible';
        _loading = false;
      });
      if (_tracking?.gpsState != 'terminal') {
        _scheduleRefresh(
          _tracking?.refreshIntervalSeconds ?? _fallbackRefreshIntervalSeconds,
        );
      } else {
        _cancelRefresh();
      }
    } finally {
      _requestInProgress = false;
    }
  }

  void _scheduleRefresh(int seconds) {
    _cancelRefresh();
    if (!mounted ||
        !_isLastMile ||
        seconds <= 0 ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _timer = Timer(Duration(seconds: seconds), _load);
  }

  void _cancelRefresh() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLastMile) {
      final terminal = const {
        'delivered',
        'cancelled',
        'failed',
        'returned',
      }.contains(widget.shipmentStatus);
      return _message(
        icon: terminal ? Icons.location_off_outlined : Icons.local_shipping,
        title: terminal
            ? 'Suivi GPS terminé'
            : 'Carte disponible pendant la tournée',
        subtitle: terminal
            ? 'Ce colis ne partage plus sa position.'
            : 'La position du livreur sera affichée lorsque ce colis sera en cours de livraison.',
      );
    }

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_error != null) {
      return _message(
        icon: Icons.location_off_outlined,
        title: _error!,
        subtitle: 'Le suivi par événement reste disponible.',
      );
    }

    final tracking = _tracking;
    if (tracking == null) return const SizedBox.shrink();

    if (!tracking.isLive) {
      final message = switch (tracking.gpsState) {
        'terminal' => (
          'Suivi GPS terminé',
          'Ce colis ne partage plus sa position.',
        ),
        'stale' => (
          'Position en attente',
          'La dernière position disponible est trop ancienne pour être affichée en direct.',
        ),
        'unavailable' when tracking.status == 'out_for_delivery' => (
          'Position du livreur en attente',
          'Le colis est en cours de livraison, mais aucune position récente n’est encore disponible.',
        ),
        _ => (
          'Carte non disponible',
          'La position en direct sera affichée uniquement pendant le dernier kilomètre.',
        ),
      };
      return _message(
        icon: Icons.location_off_outlined,
        title: message.$1,
        subtitle: message.$2,
      );
    }

    final location = tracking.location!;
    final destination = tracking.destination;
    final livePoint = LatLng(location.latitude, location.longitude);
    final destinationPoint = destination == null
        ? null
        : LatLng(destination.latitude, destination.longitude);
    final hasDistinctDestination =
        destinationPoint != null && destinationPoint != livePoint;
    final points = <LatLng>[
      livePoint,
      if (hasDistinctDestination) destinationPoint,
    ];

    final bounds = LatLngBounds.fromPoints(points);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 230,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: FlutterMap(
              options: MapOptions(
                initialCameraFit: !hasDistinctDestination
                    ? null
                    : CameraFit.bounds(
                        bounds: bounds,
                        padding: const EdgeInsets.all(42),
                      ),
                initialCenter: livePoint,
                initialZoom: 13,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.logefacile.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: livePoint,
                      width: 38,
                      height: 38,
                      child: const Icon(
                        Icons.delivery_dining,
                        color: AppColors.primary,
                        size: 32,
                      ),
                    ),
                    if (destinationPoint case final destination?)
                      Marker(
                        point: destination,
                        width: 38,
                        height: 38,
                        child: const Icon(
                          Icons.home,
                          color: AppColors.success,
                          size: 30,
                        ),
                      ),
                  ],
                ),
                const RichAttributionWidget(
                  attributions: [TextSourceAttribution('OpenStreetMap')],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (location.source == 'shoppro_demo')
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              'Position de démonstration — le livreur doit démarrer le partage pour afficher son GPS réel.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.warning,
              ),
            ),
          ),
        if (destination?.label?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Destination : ${destination!.label}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        Row(
          children: [
            const Icon(Icons.near_me, size: 13, color: AppColors.primary),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                tracking.capturedAt == null
                    ? 'Position mise à jour récemment'
                    : 'Position mise à jour à ${_formatTime(tracking.capturedAt!)}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh, size: 16),
              tooltip: 'Actualiser',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        if (location.accuracyMeters != null)
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Text(
              'Précision GPS : environ ${location.accuracyMeters!.round()} m',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        if (tracking.estimatedDeliveryAt != null)
          Padding(
            padding: const EdgeInsets.only(left: 18, top: 3),
            child: Text(
              'Arrivée estimée : ${_formatDateTime(tracking.estimatedDeliveryAt!)}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _message({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  String _formatDateTime(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')} à ${_formatTime(value)}';
}
