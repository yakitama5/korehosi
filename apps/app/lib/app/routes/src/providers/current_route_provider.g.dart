// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'current_route_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CurrentRoute)
final currentRouteProvider = CurrentRouteProvider._();

final class CurrentRouteProvider
    extends $NotifierProvider<CurrentRoute, RouteSnapshot> {
  CurrentRouteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentRouteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentRouteHash();

  @$internal
  @override
  CurrentRoute create() => CurrentRoute();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RouteSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RouteSnapshot>(value),
    );
  }
}

String _$currentRouteHash() => r'b2623edd21f71e98f8a06e1a84c255d7734b3034';

abstract class _$CurrentRoute extends $Notifier<RouteSnapshot> {
  RouteSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RouteSnapshot, RouteSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RouteSnapshot, RouteSnapshot>,
              RouteSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
