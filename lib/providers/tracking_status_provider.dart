import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/native_bridge.dart';
import '../services/rust_core_service.dart';

final nativeBridgeProvider = Provider<NativeBridge>((ref) {
  return MethodChannelNativeBridge();
});

final rustCoreServiceProvider = Provider<RustCoreService>((ref) {
  return FrbRustCoreService();
});

class TrackingOverviewState {
  const TrackingOverviewState({
    this.tracking,
    this.permissions = const PermissionStatus.empty(),
    this.isLoading = false,
    this.coreReady = false,
    this.error,
  });

  final TrackingStatusDto? tracking;
  final PermissionStatus permissions;
  final bool isLoading;
  final bool coreReady;
  final String? error;

  TrackingOverviewState copyWith({
    TrackingStatusDto? tracking,
    PermissionStatus? permissions,
    bool? isLoading,
    bool? coreReady,
    String? error,
  }) {
    return TrackingOverviewState(
      tracking: tracking ?? this.tracking,
      permissions: permissions ?? this.permissions,
      isLoading: isLoading ?? this.isLoading,
      coreReady: coreReady ?? this.coreReady,
      error: error,
    );
  }
}

class TrackingStatusNotifier extends Notifier<TrackingOverviewState> {
  @override
  TrackingOverviewState build() {
    return const TrackingOverviewState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, error: null);
    final native = ref.read(nativeBridgeProvider);
    final rust = ref.read(rustCoreServiceProvider);

    try {
      final permissions = await native.getPermissionStatus();
      final ready = await rust.ensureInitialized(native);
      TrackingStatusDto? tracking = state.tracking;
      if (ready) {
        tracking = await rust.getTrackingStatus();
      }
      state = state.copyWith(
        permissions: permissions,
        tracking: tracking,
        coreReady: ready,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}

final trackingStatusProvider =
    NotifierProvider<TrackingStatusNotifier, TrackingOverviewState>(
  TrackingStatusNotifier.new,
);
