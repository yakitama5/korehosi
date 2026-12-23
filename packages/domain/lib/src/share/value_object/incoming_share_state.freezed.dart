// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'incoming_share_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$IncomingShareState {

/// まだ作成フォームへ引き渡していない受信
 IncomingShare? get pending;/// 作成フォームへ引き渡した下書き
 IncomingShare? get draft;/// 判定済みの受信IDと受信時刻
 Map<IncomingShareId, DateTime> get handled;
/// Create a copy of IncomingShareState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IncomingShareStateCopyWith<IncomingShareState> get copyWith => _$IncomingShareStateCopyWithImpl<IncomingShareState>(this as IncomingShareState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as IncomingShareState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IncomingShareState&&(identical(other.pending, _this.pending) || other.pending == _this.pending)&&(identical(other.draft, _this.draft) || other.draft == _this.draft)&&const DeepCollectionEquality().equals(other.handled, _this.handled));
}


@override
int get hashCode {
  final _this = this as IncomingShareState;
  return Object.hash(runtimeType,_this.pending,_this.draft,const DeepCollectionEquality().hash(_this.handled));
}

@override
String toString() {
  final _this = this as IncomingShareState;
  return 'IncomingShareState(pending: ${_this.pending}, draft: ${_this.draft}, handled: ${_this.handled})';
}


}

/// @nodoc
abstract mixin class $IncomingShareStateCopyWith<$Res>  {
  factory $IncomingShareStateCopyWith(IncomingShareState value, $Res Function(IncomingShareState) _then) = _$IncomingShareStateCopyWithImpl;
@useResult
$Res call({
 IncomingShare? pending, IncomingShare? draft, Map<IncomingShareId, DateTime> handled
});


$IncomingShareCopyWith<$Res>? get pending;$IncomingShareCopyWith<$Res>? get draft;

}
/// @nodoc
class _$IncomingShareStateCopyWithImpl<$Res>
    implements $IncomingShareStateCopyWith<$Res> {
  _$IncomingShareStateCopyWithImpl(this._self, this._then);

  final IncomingShareState _self;
  final $Res Function(IncomingShareState) _then;

/// Create a copy of IncomingShareState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pending = freezed,Object? draft = freezed,Object? handled = null,}) {
  return _then(IncomingShareState(
pending: freezed == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as IncomingShare?,draft: freezed == draft ? _self.draft : draft // ignore: cast_nullable_to_non_nullable
as IncomingShare?,handled: null == handled ? _self.handled : handled // ignore: cast_nullable_to_non_nullable
as Map<IncomingShareId, DateTime>,
  ));
}
/// Create a copy of IncomingShareState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IncomingShareCopyWith<$Res>? get pending {
    if (_self.pending == null) {
    return null;
  }

  return $IncomingShareCopyWith<$Res>(_self.pending!, (value) {
    return _then(_self.copyWith(pending: value));
  });
}/// Create a copy of IncomingShareState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IncomingShareCopyWith<$Res>? get draft {
    if (_self.draft == null) {
    return null;
  }

  return $IncomingShareCopyWith<$Res>(_self.draft!, (value) {
    return _then(_self.copyWith(draft: value));
  });
}
}


/// Adds pattern-matching-related methods to [IncomingShareState].
extension IncomingShareStatePatterns on IncomingShareState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IncomingShareState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IncomingShareState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IncomingShareState value)  $default,){
final _that = this;
switch (_that) {
case _IncomingShareState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IncomingShareState value)?  $default,){
final _that = this;
switch (_that) {
case _IncomingShareState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( IncomingShare? pending,  IncomingShare? draft,  Map<IncomingShareId, DateTime> handled)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IncomingShareState() when $default != null:
return $default(_that.pending,_that.draft,_that.handled);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( IncomingShare? pending,  IncomingShare? draft,  Map<IncomingShareId, DateTime> handled)  $default,) {final _that = this;
switch (_that) {
case _IncomingShareState():
return $default(_that.pending,_that.draft,_that.handled);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( IncomingShare? pending,  IncomingShare? draft,  Map<IncomingShareId, DateTime> handled)?  $default,) {final _that = this;
switch (_that) {
case _IncomingShareState() when $default != null:
return $default(_that.pending,_that.draft,_that.handled);case _:
  return null;

}
}

}

/// @nodoc


class _IncomingShareState implements IncomingShareState {
  const _IncomingShareState({this.pending, this.draft,  Map<IncomingShareId, DateTime> handled = const <IncomingShareId, DateTime>{}}): _handled = handled;
  

/// まだ作成フォームへ引き渡していない受信
@override final  IncomingShare? pending;
/// 作成フォームへ引き渡した下書き
@override final  IncomingShare? draft;
/// 判定済みの受信IDと受信時刻
 final  Map<IncomingShareId, DateTime> _handled;
/// 判定済みの受信IDと受信時刻
@override@JsonKey() Map<IncomingShareId, DateTime> get handled {
  if (_handled is EqualUnmodifiableMapView) return _handled;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_handled);
}


/// Create a copy of IncomingShareState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IncomingShareStateCopyWith<_IncomingShareState> get copyWith => __$IncomingShareStateCopyWithImpl<_IncomingShareState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IncomingShareState&&(identical(other.pending, pending) || other.pending == pending)&&(identical(other.draft, draft) || other.draft == draft)&&const DeepCollectionEquality().equals(other.handled, _handled));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pending,draft,const DeepCollectionEquality().hash(_handled));
}

@override
String toString() {
    return 'IncomingShareState(pending: $pending, draft: $draft, handled: $handled)';
}


}

/// @nodoc
abstract mixin class _$IncomingShareStateCopyWith<$Res> implements $IncomingShareStateCopyWith<$Res> {
  factory _$IncomingShareStateCopyWith(_IncomingShareState value, $Res Function(_IncomingShareState) _then) = __$IncomingShareStateCopyWithImpl;
@override @useResult
$Res call({
 IncomingShare? pending, IncomingShare? draft, Map<IncomingShareId, DateTime> handled
});


@override $IncomingShareCopyWith<$Res>? get pending;@override $IncomingShareCopyWith<$Res>? get draft;

}
/// @nodoc
class __$IncomingShareStateCopyWithImpl<$Res>
    implements _$IncomingShareStateCopyWith<$Res> {
  __$IncomingShareStateCopyWithImpl(this._self, this._then);

  final _IncomingShareState _self;
  final $Res Function(_IncomingShareState) _then;

/// Create a copy of IncomingShareState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pending = freezed,Object? draft = freezed,Object? handled = null,}) {
  return _then(_IncomingShareState(
pending: freezed == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as IncomingShare?,draft: freezed == draft ? _self.draft : draft // ignore: cast_nullable_to_non_nullable
as IncomingShare?,handled: null == handled ? _self._handled : handled // ignore: cast_nullable_to_non_nullable
as Map<IncomingShareId, DateTime>,
  ));
}

/// Create a copy of IncomingShareState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IncomingShareCopyWith<$Res>? get pending {
    if (_self.pending == null) {
    return null;
  }

  return $IncomingShareCopyWith<$Res>(_self.pending!, (value) {
    return _then(_self.copyWith(pending: value));
  });
}/// Create a copy of IncomingShareState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IncomingShareCopyWith<$Res>? get draft {
    if (_self.draft == null) {
    return null;
  }

  return $IncomingShareCopyWith<$Res>(_self.draft!, (value) {
    return _then(_self.copyWith(draft: value));
  });
}
}

// dart format on
