// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'review_prompt_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReviewPromptState {

 DateTime get firstRecordedAt;/// 前回の依頼以降の、価値のある操作の回数
 int get successCount; DateTime? get lastRequestedAt;/// 前回依頼した版(major.minor)
 String? get lastRequestedVersion; int get requestCount;
/// Create a copy of ReviewPromptState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReviewPromptStateCopyWith<ReviewPromptState> get copyWith => _$ReviewPromptStateCopyWithImpl<ReviewPromptState>(this as ReviewPromptState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReviewPromptState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReviewPromptState&&(identical(other.firstRecordedAt, _this.firstRecordedAt) || other.firstRecordedAt == _this.firstRecordedAt)&&(identical(other.successCount, _this.successCount) || other.successCount == _this.successCount)&&(identical(other.lastRequestedAt, _this.lastRequestedAt) || other.lastRequestedAt == _this.lastRequestedAt)&&(identical(other.lastRequestedVersion, _this.lastRequestedVersion) || other.lastRequestedVersion == _this.lastRequestedVersion)&&(identical(other.requestCount, _this.requestCount) || other.requestCount == _this.requestCount));
}


@override
int get hashCode {
  final _this = this as ReviewPromptState;
  return Object.hash(runtimeType,_this.firstRecordedAt,_this.successCount,_this.lastRequestedAt,_this.lastRequestedVersion,_this.requestCount);
}

@override
String toString() {
  final _this = this as ReviewPromptState;
  return 'ReviewPromptState(firstRecordedAt: ${_this.firstRecordedAt}, successCount: ${_this.successCount}, lastRequestedAt: ${_this.lastRequestedAt}, lastRequestedVersion: ${_this.lastRequestedVersion}, requestCount: ${_this.requestCount})';
}


}

/// @nodoc
abstract mixin class $ReviewPromptStateCopyWith<$Res>  {
  factory $ReviewPromptStateCopyWith(ReviewPromptState value, $Res Function(ReviewPromptState) _then) = _$ReviewPromptStateCopyWithImpl;
@useResult
$Res call({
 DateTime firstRecordedAt, int successCount, DateTime? lastRequestedAt, String? lastRequestedVersion, int requestCount
});




}
/// @nodoc
class _$ReviewPromptStateCopyWithImpl<$Res>
    implements $ReviewPromptStateCopyWith<$Res> {
  _$ReviewPromptStateCopyWithImpl(this._self, this._then);

  final ReviewPromptState _self;
  final $Res Function(ReviewPromptState) _then;

/// Create a copy of ReviewPromptState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? firstRecordedAt = null,Object? successCount = null,Object? lastRequestedAt = freezed,Object? lastRequestedVersion = freezed,Object? requestCount = null,}) {
  return _then(ReviewPromptState(
firstRecordedAt: null == firstRecordedAt ? _self.firstRecordedAt : firstRecordedAt // ignore: cast_nullable_to_non_nullable
as DateTime,successCount: null == successCount ? _self.successCount : successCount // ignore: cast_nullable_to_non_nullable
as int,lastRequestedAt: freezed == lastRequestedAt ? _self.lastRequestedAt : lastRequestedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastRequestedVersion: freezed == lastRequestedVersion ? _self.lastRequestedVersion : lastRequestedVersion // ignore: cast_nullable_to_non_nullable
as String?,requestCount: null == requestCount ? _self.requestCount : requestCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ReviewPromptState].
extension ReviewPromptStatePatterns on ReviewPromptState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReviewPromptState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReviewPromptState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReviewPromptState value)  $default,){
final _that = this;
switch (_that) {
case _ReviewPromptState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReviewPromptState value)?  $default,){
final _that = this;
switch (_that) {
case _ReviewPromptState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime firstRecordedAt,  int successCount,  DateTime? lastRequestedAt,  String? lastRequestedVersion,  int requestCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReviewPromptState() when $default != null:
return $default(_that.firstRecordedAt,_that.successCount,_that.lastRequestedAt,_that.lastRequestedVersion,_that.requestCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime firstRecordedAt,  int successCount,  DateTime? lastRequestedAt,  String? lastRequestedVersion,  int requestCount)  $default,) {final _that = this;
switch (_that) {
case _ReviewPromptState():
return $default(_that.firstRecordedAt,_that.successCount,_that.lastRequestedAt,_that.lastRequestedVersion,_that.requestCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime firstRecordedAt,  int successCount,  DateTime? lastRequestedAt,  String? lastRequestedVersion,  int requestCount)?  $default,) {final _that = this;
switch (_that) {
case _ReviewPromptState() when $default != null:
return $default(_that.firstRecordedAt,_that.successCount,_that.lastRequestedAt,_that.lastRequestedVersion,_that.requestCount);case _:
  return null;

}
}

}

/// @nodoc


class _ReviewPromptState implements ReviewPromptState {
  const _ReviewPromptState({required this.firstRecordedAt, this.successCount = 0, this.lastRequestedAt, this.lastRequestedVersion, this.requestCount = 0});
  

@override final  DateTime firstRecordedAt;
/// 前回の依頼以降の、価値のある操作の回数
@override@JsonKey() final  int successCount;
@override final  DateTime? lastRequestedAt;
/// 前回依頼した版(major.minor)
@override final  String? lastRequestedVersion;
@override@JsonKey() final  int requestCount;

/// Create a copy of ReviewPromptState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReviewPromptStateCopyWith<_ReviewPromptState> get copyWith => __$ReviewPromptStateCopyWithImpl<_ReviewPromptState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReviewPromptState&&(identical(other.firstRecordedAt, firstRecordedAt) || other.firstRecordedAt == firstRecordedAt)&&(identical(other.successCount, successCount) || other.successCount == successCount)&&(identical(other.lastRequestedAt, lastRequestedAt) || other.lastRequestedAt == lastRequestedAt)&&(identical(other.lastRequestedVersion, lastRequestedVersion) || other.lastRequestedVersion == lastRequestedVersion)&&(identical(other.requestCount, requestCount) || other.requestCount == requestCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,firstRecordedAt,successCount,lastRequestedAt,lastRequestedVersion,requestCount);
}

@override
String toString() {
    return 'ReviewPromptState(firstRecordedAt: $firstRecordedAt, successCount: $successCount, lastRequestedAt: $lastRequestedAt, lastRequestedVersion: $lastRequestedVersion, requestCount: $requestCount)';
}


}

/// @nodoc
abstract mixin class _$ReviewPromptStateCopyWith<$Res> implements $ReviewPromptStateCopyWith<$Res> {
  factory _$ReviewPromptStateCopyWith(_ReviewPromptState value, $Res Function(_ReviewPromptState) _then) = __$ReviewPromptStateCopyWithImpl;
@override @useResult
$Res call({
 DateTime firstRecordedAt, int successCount, DateTime? lastRequestedAt, String? lastRequestedVersion, int requestCount
});




}
/// @nodoc
class __$ReviewPromptStateCopyWithImpl<$Res>
    implements _$ReviewPromptStateCopyWith<$Res> {
  __$ReviewPromptStateCopyWithImpl(this._self, this._then);

  final _ReviewPromptState _self;
  final $Res Function(_ReviewPromptState) _then;

/// Create a copy of ReviewPromptState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? firstRecordedAt = null,Object? successCount = null,Object? lastRequestedAt = freezed,Object? lastRequestedVersion = freezed,Object? requestCount = null,}) {
  return _then(_ReviewPromptState(
firstRecordedAt: null == firstRecordedAt ? _self.firstRecordedAt : firstRecordedAt // ignore: cast_nullable_to_non_nullable
as DateTime,successCount: null == successCount ? _self.successCount : successCount // ignore: cast_nullable_to_non_nullable
as int,lastRequestedAt: freezed == lastRequestedAt ? _self.lastRequestedAt : lastRequestedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastRequestedVersion: freezed == lastRequestedVersion ? _self.lastRequestedVersion : lastRequestedVersion // ignore: cast_nullable_to_non_nullable
as String?,requestCount: null == requestCount ? _self.requestCount : requestCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
